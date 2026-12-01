import { GatewayFactory } from '../core/gateway/GatewayFactory'
import { IMindGateway } from '../core/gateway/IMindGateway'
import { FusionClient } from '../core/fusion/FusionClient'
import { FusionLinkStatus } from '../core/model/FusionModels'
import {
  ChatMessage,
  EngineStatus,
  MindSnapshot,
} from '../core/model/MindModels'

/**
 * 状态层：页面只依赖这里，不直接碰 HTTP / 网关实现。
 * 依赖方向严格单向：页面 → MindStore → Gateway → HTTP → 内核。
 *
 * 不用 @Observed / @State 是因为 ArkUI 的组件用 @State 持有本 Store 的实例，
 * 由 aboutToAppear 主动拉取并赋值触发刷新，改动面最小、最不容易出编译问题。
 */
export class MindStore {
  /** 对话消息列表 */
  messages: ChatMessage[] = []
  /** 神经网络快照 */
  snapshot: MindSnapshot = new MindSnapshot()
  /** 内核连接状态 */
  engine: EngineStatus = new EngineStatus()
  /** 融合链路：三端共享的在线状态 / 事件 / 共同记忆 */
  link: FusionLinkStatus = new FusionLinkStatus()
  /** 是否正在等回复 */
  sending: boolean = false
  /** 输入中的文本 */
  input: string = ''

  private seq: number = 0

  /**
   * 每次都向工厂取「当前」网关，而不是在构造时缓存。
   * 修复：设置页切换运行模式后，原来缓存的旧网关不会更新，导致点了没反应。
   */
  private currentGateway(): IMindGateway {
    return GatewayFactory.create()
  }

  private nextId(): string {
    this.seq += 1
    return `${Date.now()}_${this.seq}`
  }

  /**
   * 离线兜底：只有「连不上内核」时才换成 App 自带演示数据。
   *
   * 2026-11-29 修正：以前只要 neuronCount/linkCount 是 0 就补 18/27/3，
   * 结果内核明明返回了 8 个真实脑区，整个 snapshot 却被演示数据覆盖，
   * 真实图谱永远画不出来。现在优先看 realGraph：
   * 内核连上了就用内核的原值（哪怕是空库 0 也如实显示），绝不拿假数冒充。
   */
  private async withFallback(snap: MindSnapshot): Promise<MindSnapshot> {
    // 内核真实结构已读到：一律原样返回，不做任何数值修饰
    if (snap.realGraph || !snap.offline) {
      return snap
    }
    // auto 模式连不上内核：如实空态（不借演示数补齐），页面按 offline 显示未连接。
    // demo 模式由 GatewayFactory 直接选用 DemoGateway，这里不再兜底顶替。
    return snap
  }

  /**
   * 页面出现时调用：拉状态 + 快照 + 融合链路。
   * 融合链路上报心跳是 best-effort（连不上静默失败），不影响主体功能。
   */
  async refresh(): Promise<void> {
    const gateway = this.currentGateway()
    this.engine = await gateway.status()
    this.snapshot = await this.withFallback(await gateway.snapshot())
    if (GatewayFactory.isFusionEnabled()) {
      await FusionClient.ping('鸿蒙应用「宥枢」在线')
      this.link = await FusionClient.status()
    }
  }

  /**
   * 一键验证联动：写一条共同记忆 → 重新拉三端状态。
   * 答辩时点一下，ECHO 控制台和宥枢网页会立刻出现这条记录，
   * 用真实数据证明三个项目在同一条链上，而不是各跑各的。
   */
  async verifyLink(): Promise<void> {
    await FusionClient.writeNote('来自鸿蒙端的一次联动验证 · 宥枢')
    this.link = await FusionClient.status()
  }

  /** 发送一条消息 */
  async send(text: string): Promise<void> {
    const content = text.trim()
    if (content.length === 0 || this.sending) {
      return
    }
    this.messages.push(new ChatMessage(this.nextId(), 'user', content))
    this.input = ''
    this.sending = true
    try {
      const gateway = this.currentGateway()
      const reply = await gateway.chat(content)
      const answer = reply.noReply || reply.text.length === 0
        ? '（她这次选择了已读不回）' : reply.text
      this.messages.push(new ChatMessage(this.nextId(), 'assistant', answer))
      // 把这一轮对话写进三端共同记忆：ECHO / 网页端能立刻看到鸿蒙端聊了什么
      if (GatewayFactory.isFusionEnabled()) {
        await FusionClient.writeChat(content, answer)
      }
      // 回复会改变内核状态，顺手刷新快照（同样走空库兜底）
      this.snapshot = await this.withFallback(await gateway.snapshot())
      this.engine = await gateway.status()
    } catch (error) {
      let hint = '出了点问题，请稍后重试'
      if (error instanceof Error) {
        hint = error.message
      }
      this.messages.push(new ChatMessage(this.nextId(), 'assistant', hint, true))
    } finally {
      this.sending = false
    }
  }

  /** 清空对话（新建会话） */
  clear(): void {
    this.messages = []
  }
}
