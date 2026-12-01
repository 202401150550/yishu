/**
 * 共同记忆数据模型 —— 应用内建同步状态在鸿蒙端的表现层类型。
 *
 * 来源：宥枢内核的 GET /api/fusion/status（真跑验证过的字段）。
 * 设计目的：把「鸿蒙 App / ECHO / 宥枢内核」三个原本各跑各的项目，
 *   变成同一条数据链上的三个可见节点，让融合关系在界面上能被看见。
 * 表现层只认这里的类型，不认接口字段，保持低耦合。
 */

/** 链路上的一个端 */
export class FusionPeer {
  key: string = ''
  label: string = ''
  online: boolean = false
  /** 距上次心跳的秒数；-1 表示从没来过 */
  secondsAgo: number = -1
  pings: number = 0
  notes: number = 0
  chats: number = 0
  note: string = ''

  constructor(key: string = '', label: string = '') {
    this.key = key
    this.label = label
  }
}

/** 一条联动事件 */
export class FusionEvent {
  at: number = 0
  peer: string = ''
  label: string = ''
  kind: string = ''
  text: string = ''
}

/** 一条共同记忆（任何一端写入，三端都能读到） */
export class FusionMemoryItem {
  at: number = 0
  peer: string = ''
  label: string = ''
  kind: string = ''
  text: string = ''
  seq: number = 0
}

/** 融合链路总状态 */
export class FusionLinkStatus {
  /** 中枢是否可达 */
  ok: boolean = false
  service: string = ''
  /** 在线端数 / 总端数（三端：内核 / 鸿蒙应用 / ECHO 控制台） */
  online: number = 0
  total: number = 3
  /** 固定顺序：内核 / 鸿蒙 / ECHO，方便 UI 直接画链路 */
  peerList: FusionPeer[] = []
  events: FusionEvent[] = []
  memory: FusionMemoryItem[] = []
  pings: number = 0
  notes: number = 0
  chats: number = 0
  /** 连不上时的可读说明（不白屏，给引导） */
  hint: string = ''

  /** 本端（鸿蒙应用）是否已被中枢看到 */
  harmonyOnline(): boolean {
    for (const p of this.peerList) {
      if (p.key === 'harmony') {
        return p.online
      }
    }
    return false
  }
}
