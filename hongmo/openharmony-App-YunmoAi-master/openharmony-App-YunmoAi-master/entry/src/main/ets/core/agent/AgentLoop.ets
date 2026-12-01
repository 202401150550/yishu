/**
 * 智能体运行回路（Agent Loop）—— 对应 DSH 的 dsh-agent-loop。
 *
 * 标准循环：用户一句话 → 调模型（OpenAI 兼容的 chat/completions + tools）→
 * 模型要么给最终回复、要么发起工具调用 → 逐条执行（危险的在界面等批准）
 * → 结果回填给模型 → 再来一轮，直到模型不再调用工具或达到最大步数。
 *
 * 模型端点可配置（DeepSeek / 通义 / Kimi / Ollama 等 OpenAI 兼容实现），
 * 本模块不绑定任何一家。
 */
import { http } from '@kit.NetworkKit';
import { AgentStore } from '../../store/AgentStore';
import { FusionClient } from '../fusion/FusionClient';
import { GatewayFactory } from '../gateway/GatewayFactory';
import {
  AgentMessage,
  AgentMetric,
  AgentToolCall,
  AgentToolDef,
} from '../model/AgentModels';
import { ToolRegistry } from './ToolRegistry';

/** OpenAI 兼容请求体结构（全具名 interface，ArkTS 不允许裸字面量） */
interface IOaiParam {
  type: string;
  description: string;
}

interface IOaiParams {
  type: string;
  properties: Record<string, IOaiParam>;
  required: string[];
}

interface IOaiFun {
  name: string;
  description: string;
  parameters: IOaiParams;
}

interface IOaiTool {
  type: string;
  function: IOaiFun;
}

interface IOaiCallFn {
  name: string;
  arguments: string;
}

interface IOaiCall {
  id: string;
  type: string;
  function: IOaiCallFn;
}

interface IOaiMsg {
  role: string;
  content: string;
  tool_calls?: IOaiCall[];
  tool_call_id?: string;
}

interface IOaiReq {
  model: string;
  messages: IOaiMsg[];
  tools: IOaiTool[];
  tool_choice: string;
  stream: boolean;
}

interface IOaiRespCall {
  id?: string;
  function?: Object;
}

interface IOaiRespMsg {
  content?: string;
  tool_calls?: Object[];
}

interface IOaiErr {
  error?: Object;
}

function asRecord(v: Object | undefined): Record<string, Object> {
  if (v === undefined || v === null) {
    return {} as Record<string, Object>
  }
  return v as Record<string, Object>
}

function str(v: Object | undefined, fallback: string = ''): string {
  if (v === undefined || v === null) {
    return fallback
  }
  return v as string
}

function num(v: Object | undefined, fallback: number = 0): number {
  if (v === undefined || v === null) {
    return fallback
  }
  const n = Number(v)
  return Number.isFinite(n) ? n : fallback
}

export class AgentLoop {
  private store: AgentStore | null = null

  attach(store: AgentStore): void {
    this.store = store
  }

  private s(): AgentStore {
    if (this.store === null) {
      throw new Error('AgentLoop 未绑定 Store')
    }
    return this.store
  }

  private static buildTools(): IOaiTool[] {
    const defs: AgentToolDef[] = ToolRegistry.defs()
    const tools: IOaiTool[] = []
    for (const d of defs) {
      let params: IOaiParams = { type: 'object', properties: {}, required: [] }
      try {
        const parsed = JSON.parse(d.parametersJson) as Record<string, Object>
        const p = asRecord(parsed['properties'])
        const properties: Record<string, IOaiParam> = {}
        const keys: string[] = Object.keys(p)
        for (const k of keys) {
          const field = asRecord(p[k])
          const param: IOaiParam = {
            type: str(field['type'], 'string'),
            description: str(field['description'], ''),
          }
          properties[k] = param
        }
        const reqArr = parsed['required'] as string[]
        params = {
          type: 'object',
          properties: properties,
          required: reqArr && reqArr.length > 0 ? reqArr : [],
        }
      } catch (e) {
        // schema 解析失败就用空参数
      }
      const fn: IOaiFun = {
        name: d.name,
        description: d.description,
        parameters: params,
      }
      const tool: IOaiTool = { type: 'function', function: fn }
      tools.push(tool)
    }
    return tools
  }

  /** 调一次模型；返回它给的正文 + 想调的工具。同时采集真实运行指标（token/耗时/缓存命中） */
  private async callModel(messages: IOaiMsg[], tools: IOaiTool[]): Promise<OaiResult> {
    const store = this.s()
    const t0 = Date.now()
    let base = store.getBaseUrl().trim()
    while (base.endsWith('/')) {
      base = base.slice(0, -1)
    }
    const url = base + '/chat/completions'
    const body: IOaiReq = {
      model: store.getModel(),
      messages: messages,
      tools: tools,
      tool_choice: 'auto',
      stream: false,
    }

    const req = http.createHttp()
    try {
      const res = await req.request(url, {
        method: http.RequestMethod.POST,
        readTimeout: 120000,
        connectTimeout: 15000,
        header: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ' + store.getApiKey(),
        },
        extraData: JSON.stringify(body),
      })
      const code = res.responseCode
      const elapsedMs = Date.now() - t0
      let parsed: Record<string, Object> = {}
      try {
        parsed = JSON.parse(res.result as string) as Record<string, Object>
      } catch (e) {
        parsed = {}
      }
      if (code < 200 || code >= 300) {
        const errBody = asRecord(parsed['error'])
        const serverMsg = str(errBody['message'])
        // 失败的调用也记一条指标（token 为 0，耗时照记），便于复盘失败率
        this.recordMetric(store, elapsedMs, 0, 0, 0, 0)
        if (code === 401 || code === 403) {
          throw new Error('API Key 无效或未授权（HTTP ' + code.toString() + '），请到「配置」里检查')
        } else if (code === 404) {
          throw new Error('地址不对（HTTP 404）：' + base + ' 不是有效的 chat/completions 端点，确认 base URL 填对，例如 https://api.deepseek.com 或 http://<内网>/v1')
        } else if (serverMsg.length > 0) {
          throw new Error('模型返回错误：' + serverMsg)
        }
        throw new Error('模型请求失败（HTTP ' + code.toString() + '）')
      }

      // 解析 usage（DeepSeek / OpenAI 兼容：prompt/completion + 缓存命中拆分）
      const usage = asRecord(parsed['usage'])
      const promptTokens = num(usage['prompt_tokens'])
      const completionTokens = num(usage['completion_tokens'])
      const cacheHit = num(usage['prompt_cache_hit_tokens'])
      const cacheMiss = num(usage['prompt_cache_miss_tokens'])

      const result: OaiResult = { content: '', calls: [] }
      const choices = parsed['choices'] as Object[]
      if (choices && choices.length > 0) {
        const choice = asRecord(choices[0])
        const message = asRecord(choice['message'])
        result.content = str(message['content'])

        const callArr = message['tool_calls'] as Object[]
        if (callArr && callArr.length > 0) {
          for (const c of callArr) {
            const rc = asRecord(c)
            const fn = asRecord(rc['function'])
            const call = new AgentToolCall()
            call.id = str(rc['id'], 'call_' + callArr.length.toString())
            call.name = str(fn['name'])
            call.argumentsJson = str(fn['arguments'])
            result.calls.push(call)
          }
        }
      }
      // 记录指标并带上这一步的工具名（final = 直接回复，无工具）
      const toolName: string = result.calls.length > 0 ? result.calls[0].name : 'final'
      this.recordMetric(store, elapsedMs, promptTokens, completionTokens, cacheHit, cacheMiss, toolName)
      return result
    } catch (e) {
      if (e instanceof Error) {
        throw e
      }
      throw new Error('模型请求失败：' + (e as Error).message)
    } finally {
      req.destroy()
    }
  }

  /** 记一条真实运行指标（step = 当前步号 + 1，toolName = 这步的工具或 final） */
  private recordMetric(store: AgentStore, elapsedMs: number, prompt: number, completion: number,
    cacheHit: number, cacheMiss: number, toolName: string = ''): void {
    const m = new AgentMetric()
    m.step = store.runState.steps + 1
    m.model = store.getModel()
    m.elapsedMs = elapsedMs
    m.promptTokens = prompt
    m.completionTokens = completion
    m.cacheHitTokens = cacheHit
    m.cacheMissTokens = cacheMiss
    m.toolName = toolName
    m.at = Date.now()
    store.addMetric(m)
  }

  /**
   * 跑一轮：用户给一句话，智能体自己拆步骤、调工具，直到给出最终回复。
   */
  async run(prompt: string): Promise<void> {
    const store = this.s()
    if (store.runState.running) {
      return
    }
    const text = prompt.trim()
    if (text.length === 0) {
      return
    }
    store.refreshRunState()
    if (!store.runState.configured) {
      store.addMessage(new AgentMessage(
        store.nextId(), 'assistant', store.runState.hint, true
      ))
      return
    }

    const tools: IOaiTool[] = AgentLoop.buildTools()
    const transcript: IOaiMsg[] = []
    // 新一轮：清空上一轮真实运行指标（token/耗时/缓存命中）
    store.clearMetrics()
    store.runState.running = true
    store.runState.steps = 0
    store.touch()

    // 系统提示词：身份定义 + 功能说明 + 行为规范 + 业务词汇引用（不暴露实现细节）
    let system = '你是「宥枢」里的智能体助手。宥枢是一个会自己长记忆的 AI 伙伴，'
      + '底层有仿生记忆神经网络（宥枢内核），你负责帮她「动手做事」。'
      + '\n'
      + '你能做的事：设定与查看目标、管理待办、读写沙箱工作区里的文件、抓取网页、'
      + '查看操作技能、查询本地业务词库；涉及公司/产品术语、脑区、心境、记忆机制时，'
      + '先查词库再用词。'
      + '\n'
      + '你的边界：只能读写自己的工作区，不能碰其它目录；写文件、抓网页、拿不准问用户时，'
      + '会在界面上等待用户确认，被拒绝就换一种方式，绝不硬来。'
      + '\n'
      + '做事准则：先想清楚步骤再动手；真实数据优先，不编造、不假装；'
      + '一步做完就汇报结果，不要说空话。'
    const goal = store.getGoal()
    if (goal.length > 0) {
      system += '\n当前目标：' + goal
    }
    const todos = store.getTodos()
    if (todos.length > 0) {
      system += '\n当前待办：' + todos.join('；')
    }
    system += '\n可用技能：' + ToolRegistry.skillNames()
    system += '\n' + store.lexiconBrief()
    transcript.push({ role: 'system', content: system })
    transcript.push({ role: 'user', content: text })
    store.addMessage(new AgentMessage(store.nextId(), 'user', text))

    try {
      let steps = 0
      const maxSteps: number = store.runState.maxSteps
      while (steps < maxSteps && store.runState.running) {
        const resp: OaiResult = await this.callModel(transcript, tools)
        steps += 1
        store.runState.steps = steps
        store.touch()

        if (resp.calls.length === 0) {
          // 最终回复
          const finalText = resp.content.length > 0 ? resp.content : '（她这次没有给出文字回复）'
          transcript.push({ role: 'assistant', content: finalText })
          store.addMessage(new AgentMessage(store.nextId(), 'assistant', finalText))
          break
        }

        // 模型决定用工具：先记录一条「决定」，再逐条执行
        const callObjs: IOaiCall[] = []
        for (const c of resp.calls) {
          const fn: IOaiCallFn = { name: c.name, arguments: c.argumentsJson }
          callObjs.push({ id: c.id, type: 'function', function: fn })
        }
        transcript.push({ role: 'assistant', content: resp.content, tool_calls: callObjs })

        for (const c of resp.calls) {
          const uiMsg = store.addToolMessage(c)
          let args: Record<string, Object> = {}
          try {
            args = JSON.parse(c.argumentsJson) as Record<string, Object>
          } catch (e) {
            args = {}
          }
          let result = ''
          const needApproval: boolean = ToolRegistry.needsApproval(c.name)
          if (needApproval) {
            const ok: boolean = await store.requestApproval(uiMsg)
            if (ok) {
              try {
                result = await ToolRegistry.execute(c.name, args, store)
              } catch (e) {
                result = '工具执行失败：' + (e instanceof Error ? e.message : '未知错误')
              }
            } else {
              result = '用户未批准，已跳过该操作'
            }
          } else {
            try {
              result = await ToolRegistry.execute(c.name, args, store)
            } catch (e) {
              result = '工具执行失败：' + (e instanceof Error ? e.message : '未知错误')
            }
          }
          store.finishTool(uiMsg, result)
          transcript.push({ role: 'tool', tool_call_id: c.id, content: result })
        }
      }

      if (steps >= maxSteps && store.runState.running) {
        store.addMessage(new AgentMessage(
          store.nextId(), 'assistant',
          '（这一轮达到了最大步数。继续说「继续」或换个说法，我会接着做）'
        ))
      }
    } catch (e) {
      const msg = e instanceof Error ? e.message : '出了点问题，请重试'
      store.addMessage(new AgentMessage(store.nextId(), 'assistant', msg, true))
    } finally {
      // 本轮结束：把真实指标落盘（metrics.jsonl），供复盘与大屏读取
      store.persistMetricsRun()
      // 真实指标上报融合链路（零侵入内核，走既有 /api/fusion/note）：ECHO / 网页端 / ops-live 大屏可读
      if (store.metrics.length > 0 && GatewayFactory.isFusionEnabled()) {
        FusionClient.writeNote(store.metricsSummaryText())
      }
      store.runState.running = false
      store.touch()
    }
  }
}

/** 一次模型响应的解析结果 */
class OaiResult {
  content: string = ''
  calls: AgentToolCall[] = []
}