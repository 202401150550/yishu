import { ChatReply, EngineStatus, MindSnapshot } from '../model/MindModels'

/**
 * 内核网关接口 —— 表现层只依赖这个接口，不依赖具体实现。
 *
 * 这就是「低耦合」的落点：
 *   - 今天是宥枢（XuqiongshuGateway）；
 *   - 明天换任何大模型后端，只要实现这三个方法，页面一行都不用改；
 *   - 答辩离线演示还能换成 MockGateway（不联网也能展示界面）。
 */
export interface IMindGateway {
  /** 发一条消息，拿回复 */
  chat(message: string): Promise<ChatReply>
  /** 取神经网络当前快照 */
  snapshot(): Promise<MindSnapshot>
  /** 探活 + 是否已配置模型 */
  status(): Promise<EngineStatus>
}
