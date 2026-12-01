import { IMindGateway } from './IMindGateway'
import { XuqiongshuGateway } from './XuqiongshuGateway'
import { DemoGateway } from './DemoGateway'
import { EnvConfig } from '../../common/net/EnvConfig'

/**
 * 网关工厂 —— 全项目唯一决定「数据来源」的开关。
 *
 * 融合后默认「自动联动」（auto）：App 打开就走 XuqiongshuGateway，
 * 它内部自带降级 —— 内核可达就用真实神经网络数据，不可达就回落到本地数据，
 * 所以自动联动 **不会** 让主体在断网时白屏，反而默认把三个项目连成一条数据链。
 * 只有在设置页主动选「独立演示」时，才完全走本地、不联网。
 *
 * 低耦合的证据：页面与状态层只认 IMindGateway 接口，换实现不改一行 UI 代码。
 */
export class GatewayFactory {
  private static instance: IMindGateway | null = null
  /** 记录实例对应的模式，模式变了就重建 */
  private static mode: string = ''

  static create(): IMindGateway {
    const mode = EnvConfig.getRunMode()
    if (GatewayFactory.instance === null || GatewayFactory.mode !== mode) {
      GatewayFactory.instance = (mode === EnvConfig.RUN_MODE_DEMO)
        ? new DemoGateway()
        : new XuqiongshuGateway()
      GatewayFactory.mode = mode
    }
    return GatewayFactory.instance
  }

  /** 当前是否为「完全离线」的独立演示模式 */
  static isDemoMode(): boolean {
    return EnvConfig.getRunMode() === EnvConfig.RUN_MODE_DEMO
  }

  /** 当前是否参与融合链路（自动联动 / 内核优先都参与） */
  static isFusionEnabled(): boolean {
    return !GatewayFactory.isDemoMode()
  }

  /** 换实现用（例如单元测试注入假数据） */
  static set(gateway: IMindGateway): void {
    GatewayFactory.instance = gateway
    GatewayFactory.mode = EnvConfig.getRunMode()
  }

  /** 地址或模式变更后重置，避免复用旧实例 */
  static reset(): void {
    GatewayFactory.instance = null
    GatewayFactory.mode = ''
  }
}

/** 兼容旧名称：早期文档/代码里叫 MockGateway，实际就是独立演示网关 */
export { DemoGateway as MockGateway }
