/**
 * 统一数据模型 —— 表现层只认识这里的类型，不依赖任何后端接口细节。
 *
 * 设计目的（低耦合）：
 *   宥枢返回的是「裸对象」（如 {reply, parts}、{clock, sources, tunnels}），
 *   而原 YunMoAi 网络层假设的是「{status, message, data} 包装 + token 鉴权」。
 *   两者契约不兼容。这里定义本作品自己的领域模型，由适配层负责翻译。
 *   将来换后端，只需换 gateway 实现，页面一行都不用改。
 */

/** 对话消息角色 */
export type MessageRole = 'user' | 'assistant'

/** 一条对话消息（UI 直接使用） */
export class ChatMessage {
  id: string = ''
  role: MessageRole = 'user'
  content: string = ''
  time: number = 0
  /** 这条是错误提示（网络失败 / 未配置等），用不同样式展示 */
  isError: boolean = false

  constructor(id: string, role: MessageRole, content: string, isError: boolean = false) {
    this.id = id
    this.role = role
    this.content = content
    this.time = Date.now()
    this.isError = isError
  }
}

/** 一次对话的结果（由后端裸 {reply, parts} 翻译而来） */
export class ChatReply {
  text: string = ''
  parts: string[] = []
  /** 她选择"已读不回" */
  noReply: boolean = false
  quote: string = ''

  constructor(text: string, parts: string[], noReply: boolean = false, quote: string = '') {
    this.text = text
    this.parts = parts
    this.noReply = noReply
    this.quote = quote
  }
}

/**
 * 一个真实脑区节点 —— 直接来自内核 GET /api/graph 的 regions 字段。
 * 不是示意图里编出来的圆点：name / role / fromKey / innate / order 全是内核原值。
 */
export class MindRegion {
  key: string = ''
  /** 中文名，如「海马」「杏仁核」 */
  name: string = ''
  /** 职责，如「新的经历」「情绪标记」 */
  role: string = ''
  /** 由哪个脑区生长而来；空串表示没有（内核里是 null） */
  fromKey: string = ''
  /** 是否先天就有 */
  innate: boolean = false
  /** 内核给出的序号 */
  order: number = -1
}

/** 一种真实情绪维度 —— 来自 /api/graph 的 psyche.emotions */
export class MindEmotion {
  name: string = ''
  value: number = 0
}

/** 神经网络快照（由 /api/graph 翻译而来，字段已转成展示友好的形式） */
export class MindSnapshot {
  /** 她感知到的时间，如 "11月29日周日 10:51" */
  reading: string = ''
  awake: string = ''
  lived: string = ''
  real: string = ''
  asleep: boolean = false
  tired: boolean = false
  /** 此刻在做什么，如 "在想怎么回你" */
  doing: string = ''
  /** 神经元数量 */
  neuronCount: number = 0
  /** 神经连接（突触/隧道）数量 */
  linkCount: number = 0
  drawingCount: number = 0
  forgotten: number = 0
  sleeping: boolean = false
  /** 学到的东西计数（lesson/belief/gap/self） */
  lesson: number = 0
  belief: number = 0
  gap: number = 0
  self: number = 0

  // ---- 真实图谱数据（2026-11-29 新增：不画示意图，画内核真实结构）----
  /** 内核 regions：真实脑区节点，数量/名字/职责/连接全部来自 /api/graph */
  regions: MindRegion[] = []
  /** 内核 psyche.emotions：真实情绪维度 */
  emotions: MindEmotion[] = []
  /** 真实脑区之间由 from 字段形成的连接条数 */
  regionLinks: number = 0
  /** 内核真实神经元 / 隧道 / 绘图数（不再用演示值补齐） */
  sourceCount: number = 0
  tunnelCount: number = 0
  /** 内核真实时钟与状态，用于页面如实标注 */
  clockReading: string = ''
  awakeText: string = ''
  livedText: string = ''
  moodText: string = ''
  /** 是否成功读到内核真实结构（false = 连不上，页面要明确说本地数据） */
  realGraph: boolean = false

  /** 是否为兜底数据（后端不可达时为 true，UI 可提示） */
  offline: boolean = false

  /** 心境底色（#AARRGGBB）：五档映射，供状态页/首页把「她的感觉」画成光色 */
  moodColor(): string {
    if (this.moodText === '很好') return '#FF8FE8E2'
    if (this.moodText === '不错') return '#FFBFEAE5'
    if (this.moodText === '有点低落') return '#FFFFD9A8'
    if (this.moodText === '很低落') return '#FFFFC48A'
    return '#FFD9E2EF' // 平和 / 未知：不动灰蓝
  }

  /** 心境的一句话表达（把「圆点+数值」变成「感受」） */
  moodSentence(): string {
    if (this.moodText === '很好') return '此刻的她，心里亮堂堂的，觉得什么都好。'
    if (this.moodText === '不错') return '此刻的她，心情轻快，愿意多聊几句。'
    if (this.moodText === '有点低落') return '此刻的她，情绪有点沉，需要一点安静。'
    if (this.moodText === '很低落') return '此刻的她，情绪很低落，先别打扰她。'
    if (this.moodText === '平和') return '此刻的她，心境平和，正安静地陪着你。'
    return '此刻的她，正安静地陪着你。'
  }
}

/** 内核连接状态 */
export class EngineStatus {
  /** 服务能不能连上 */
  reachable: boolean = false
  /** 有没有配置大模型 API Key（没配的话对话会 400） */
  configured: boolean = false
  /** 给用户的可读说明 */
  message: string = ''
  baseUrl: string = ''
}

/** 错误种类，便于 UI 分别给引导 */
export type MindErrorKind = 'unreachable' | 'unconfigured' | 'empty' | 'busy' | 'unknown'

/**
 * 归一化错误（纯数据类）。
 * 注意：ArkTS 限制 throw 只能抛标准 Error 及其派生类型，且对自定义异常支持有限，
 * 所以这里不继承 Error、也不直接 throw；由适配层把它转成「标准 Error + 可读文案」向上传递。
 * UI 只处理 Error.message，不感知后端的原始错误格式。
 */
export class MindError {
  kind: MindErrorKind = 'unknown'
  /** 后端原始信息 */
  message: string = ''
  /** 转成中文、可直接展示给用户的引导 */
  hint: string = ''

  constructor(kind: MindErrorKind, message: string, hint: string) {
    this.kind = kind
    this.message = message
    this.hint = hint
  }
}
