/**
 * 智能体（Agent）数据模型 —— 类 Claude Code / Codex / DSH 的 harness 在鸿蒙端的表现层类型。
 *
 * 定位：这是「宥枢」里新增的一个能力模块：像 Claude Code 那样，给它一个目标，
 * 它自己拆步骤、调用工具（读/写工作区文件、列目录、抓网页、管理待办…），
 * 危险操作在界面上一键批准后才执行。模型端可以是任意 OpenAI 兼容的
 * 函数调用端点（DeepSeek / 通义 / Kimi / Ollama…），由「配置」对话框决定。
 *
 * 表现层只认这里的类型，不认各家 API 的原始字段，保持低耦合。
 */

/** 模型发起的一次工具调用 */
export class AgentToolCall {
  id: string = ''
  name: string = ''
  /** arguments 是 JSON 字符串（各家兼容端点都这么传），执行时再解析 */
  argumentsJson: string = ''
}

/** Agent 会话来去的一条消息（UI 列表 + 轨迹展示） */
export class AgentMessage {
  id: string = ''
  /** user / assistant / tool */
  role: string = ''
  content: string = ''
  time: number = 0
  isError: boolean = false
  /** assistant 发起的工具调用（有值 = 这一行是「她决定用某个工具」） */
  toolCall: AgentToolCall | null = null
  /** tool 回合的执行结果（截断展示用） */
  toolResult: string = ''
  /** 这个工具调用是否正在等用户确认（审批） */
  waitingApproval: boolean = false
  /** 用户是否已批准（true = 不需要审批或已批准） */
  approved: boolean = true

  constructor(id: string, role: string, content: string, isError: boolean = false) {
    this.id = id
    this.role = role
    this.content = content
    this.time = Date.now()
    this.isError = isError
  }
}

/** 暴露给模型看的工具定义（parameters 以 JSON 字符串携带，避免循环引用） */
export class AgentToolDef {
  name: string = ''
  description: string = ''
  parametersJson: string = ''
}

/** 一次运行的实时状态（页面据此禁用输入、显示步数） */
export class AgentRunState {
  running: boolean = false
  steps: number = 0
  maxSteps: number = 12
  /** 模型配置是否可用（baseUrl + apiKey + model 齐了才算） */
  configured: boolean = false
  baseUrl: string = ''
  model: string = ''
  /** 未配置时的引导文案 */
  hint: string = ''
}

/** 一次模型调用的真实运行指标（供 ops-live 大屏 / App 内运行面板消费）。
 * 字段与 DeepSeek / OpenAI 兼容端点的 usage 完全同构。 */
export class AgentMetric {
  /** 第几步（1 起） */
  step: number = 0
  /** 调的模型名 */
  model: string = ''
  /** 这一步让模型发起/准备调用的工具名（'final' = 直接给出回复，无工具） */
  toolName: string = ''
  /** 本轮模型调用耗时（毫秒） */
  elapsedMs: number = 0
  /** prompt 总 token（含缓存命中部分） */
  promptTokens: number = 0
  /** 生成 token */
  completionTokens: number = 0
  /** 缓存命中的 prompt token */
  cacheHitTokens: number = 0
  /** 未命中（新算）的 prompt token */
  cacheMissTokens: number = 0
  /** 记录时间戳 */
  at: number = 0

  /** Token 消耗速率（tok/s） */
  ratePerSec(): number {
    if (this.elapsedMs <= 0) {
      return 0
    }
    return (this.promptTokens + this.completionTokens) / (this.elapsedMs / 1000)
  }

  /** 缓存命中率 0~1；没数据返回 -1 表示未知 */
  cacheHitRate(): number {
    const total = this.cacheHitTokens + this.cacheMissTokens
    if (total <= 0) {
      return -1
    }
    return this.cacheHitTokens / total
  }
}

/** 一轮任务结束的汇总指标 */
export class AgentRunSummary {
  /** 模型调用次数 */
  calls: number = 0
  /** 总耗时（毫秒） */
  totalMs: number = 0
  /** 总 token */
  totalTokens: number = 0
  /** 整体缓存命中率 0~1；-1 表示未知 */
  cacheHitRate: number = -1
  /** 平均速率 tok/s */
  avgRate: number = 0
}