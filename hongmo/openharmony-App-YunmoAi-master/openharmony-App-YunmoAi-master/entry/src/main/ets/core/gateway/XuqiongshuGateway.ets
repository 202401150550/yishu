import { RawHttpClient } from '../../common/net/RawHttpClient'
import { EnvConfig } from '../../common/net/EnvConfig'
import { IMindGateway } from './IMindGateway'
import { DemoGateway } from './DemoGateway'
import {
  ChatReply,
  EngineStatus,
  MindSnapshot,
  MindRegion,
  MindEmotion,
} from '../model/MindModels'

/** 把任意 Object 安全地当成字符串字典来读（ArkTS 严格类型下不能随便点字段） */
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

function bool(v: Object | undefined, fallback: boolean = false): boolean {
  if (v === undefined || v === null) {
    return fallback
  }
  return v as boolean
}

function num(v: Object | undefined, fallback: number = 0): number {
  if (v === undefined || v === null) {
    return fallback
  }
  return v as number
}

function arrayLen(v: Object | undefined): number {
  if (v === undefined || v === null) {
    return 0
  }
  const arr = v as Object[]
  return arr ? arr.length : 0
}

/**
 * 宥枢网关 —— 全项目唯一知道后端真实接口形态的地方。
 *
 * 真实接口（本机抓取）：
 *   POST /api/chat  {message} → {reply, parts, noReply?, quote?}
 *                   失败 → 4xx {error: "请先填写 API 设置" / "消息不能为空" / ...}
 *   GET  /api/graph → {clock:{reading,awake,lived,real,asleep,tired}, sources[], tunnels[], doing, ...}
 *   GET  /api/config → {ready, hasKey, ...}
 *
 * 协议转换全部收敛在这个文件里；向上只暴露统一模型。
 */
export class XuqiongshuGateway implements IMindGateway {
  private client: RawHttpClient | null = null
  /** 增强后端不可用时，降级到 App 自带的本地数据源，保证主体功能不中断 */
  private fallback: DemoGateway = new DemoGateway()

  private async getClient(): Promise<RawHttpClient> {
    if (this.client === null) {
      const base = await EnvConfig.getBaseUrl()
      const token = EnvConfig.getFusionToken()
      this.client = new RawHttpClient(base, token)
    }
    return this.client
  }

  /** 地址可能在设置页被改过，改完要重建 client */
  resetClient(): void {
    this.client = null
  }

  async chat(message: string): Promise<ChatReply> {
    try {
      const client = await this.getClient()
      const payload: Record<string, Object> = {}
      payload['message'] = message
      const raw = await client.post<Record<string, Object>>('/api/chat', payload)
      const parts: string[] = []
      const rawParts = raw['parts']
      if (rawParts !== undefined && rawParts !== null) {
        const arr = rawParts as string[]
        for (const p of arr) {
          parts.push(p)
        }
      }
      let quote = ''
      const rawQuote = raw['quote']
      if (rawQuote !== undefined && rawQuote !== null) {
        const q = asRecord(rawQuote)
        quote = str(q['text'])
      }
      return new ChatReply(
        str(raw['reply']),
        parts,
        bool(raw['noReply']),
        quote
      )
    } catch (error) {
      // 内核不可达：不顶替假回复，直接提示用户（对话页会展示）
      throw new Error('未连上电脑端的宥枢内核——请先在电脑上启动后端再打开 App。')
    }
  }

  async snapshot(): Promise<MindSnapshot> {
    const snap = new MindSnapshot()
    try {
      const client = await this.getClient()
      const raw = await client.get<Record<string, Object>>('/api/graph')
      const clock = asRecord(raw['clock'])
      snap.reading = str(clock['reading'])
      snap.awake = str(clock['awake'])
      snap.lived = str(clock['lived'])
      snap.real = str(clock['real'])
      snap.asleep = bool(clock['asleep'])
      snap.tired = bool(clock['tired'])
      snap.doing = str(raw['doing'])
      snap.sleeping = bool(raw['sleeping'])
      snap.neuronCount = arrayLen(raw['sources'])
      snap.linkCount = arrayLen(raw['tunnels'])
      snap.drawingCount = num(raw['drawings'])
      snap.forgotten = num(raw['forgotten'])
      const learned = asRecord(raw['learned'])
      snap.lesson = num(learned['lesson'])
      snap.belief = num(learned['belief'])
      snap.gap = num(learned['gap'])
      snap.self = num(learned['self'])
      snap.offline = false

      // ---- 真实时钟，用于页面如实标注「数据来自内核」----
      snap.clockReading = str(clock['reading'])
      snap.awakeText = str(clock['awake'])
      snap.livedText = str(clock['lived'])

      // ---- 真实脑区结构：regions 是对象字典，不是数组 ----
      // 内核 /api/graph 实测返回 8 个脑区，每个带 name / role / from / innate / order。
      // 这里逐个翻译成本作品自己的模型，页面上每个圆点都对应一个真实脑区。
      const regionsRaw = asRecord(raw['regions'])
      const regionKeys: string[] = Object.keys(regionsRaw)
      const regions: MindRegion[] = []
      let linkTotal: number = 0
      for (const key of regionKeys) {
        const item = asRecord(regionsRaw[key])
        const region = new MindRegion()
        region.key = key
        region.name = str(item['name'])
        region.role = str(item['role'])
        region.fromKey = str(item['from'])
        region.innate = bool(item['innate'])
        region.order = num(item['order'], -1)
        if (region.fromKey.length > 0) {
          linkTotal += 1
        }
        regions.push(region)
      }
      snap.regions = regions
      snap.regionLinks = linkTotal
      snap.sourceCount = snap.neuronCount
      snap.tunnelCount = snap.linkCount

      // ---- 真实情绪维度：psyche.emotions ----
      const psyche = asRecord(raw['psyche'])
      snap.moodText = str(psyche['moodText'])
      const emotions: MindEmotion[] = []
      const emoRaw = psyche['emotions']
      if (emoRaw !== undefined && emoRaw !== null) {
        const emoArr = emoRaw as Object[]
        for (const e of emoArr) {
          const er = asRecord(e)
          const emo = new MindEmotion()
          emo.name = str(er['name'])
          emo.value = num(er['value'])
          emotions.push(emo)
        }
      }
      snap.emotions = emotions
      snap.realGraph = regions.length > 0

      // 重要：内核是空库时如实显示 0，不再借演示数值补齐成 18/27/3。
      // 真实图谱页面改画 regions（脑区结构），那些是内核里真实存在的节点。
    } catch (error) {
      // 后端不可达：返回如实空态（不借演示数补齐），页面按 offline 显示未连接
      const empty = new MindSnapshot()
      empty.offline = true
      empty.realGraph = false
      empty.doing = ''
      return empty
    }
    return snap
  }

  async status(): Promise<EngineStatus> {
    const result = new EngineStatus()
    result.baseUrl = await EnvConfig.getBaseUrl()
    try {
      const client = await this.getClient()
      const cfg = await client.get<Record<string, Object>>('/api/config')
      result.reachable = true
      result.configured = bool(cfg['ready']) || bool(cfg['hasKey'])
      if (!result.configured) {
        result.message = '内核已连接，但还没配置大模型 API Key'
      } else {
        result.message = '内核已连接，可以开始对话'
      }
    } catch (error) {
      const st = new EngineStatus()
      st.reachable = false
      st.configured = false
      st.baseUrl = result.baseUrl
      st.message = '内核未连接'
      return st
    }
    return result
  }
}
