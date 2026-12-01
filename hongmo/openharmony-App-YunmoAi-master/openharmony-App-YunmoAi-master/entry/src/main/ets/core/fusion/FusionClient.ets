import { RawHttpClient } from '../../common/net/RawHttpClient'
import { EnvConfig } from '../../common/net/EnvConfig'
import {
  FusionEvent,
  FusionLinkStatus,
  FusionMemoryItem,
  FusionPeer,
} from '../model/FusionModels'

/** 把任意 Object 安全当字典读（ArkTS 严格类型下不能随便点字段） */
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
  return v as number
}

function bool(v: Object | undefined, fallback: boolean = false): boolean {
  if (v === undefined || v === null) {
    return fallback
  }
  return v as boolean
}

/** 链路里固定的三个端，顺序即 UI 展示顺序（与「一个系统 · 三个视图」一一对应） */
const PEER_KEYS: string[] = ['kernel', 'harmony', 'echo']
/** 离线兜底时也要显示中文名，不能把 key 直接暴露给用户 */
const PEER_LABELS: string[] = ['宥枢记忆内核', '鸿蒙应用「宥枢」', 'ECHO 控制台']

/**
 * 把自检脚本写进来的机器标记清洗成人话（服务端已做一次，这里是双保险）。
 * 例：`自检:-1795931073242` → `链路自检`
 */
function tidyText(text: string): string {
  let s = text
  if (s.indexOf('自检') >= 0) {
    // ArkTS 不用正则替换，直接按「含长数字串」判定，避免展示毫秒时间戳/溢出负数
    let hasLongNumber: boolean = false
    let run: number = 0
    for (let i = 0; i < s.length; i++) {
      const code: number = s.charCodeAt(i)
      if (code >= 48 && code <= 57) {
        run++
      } else {
        if (run >= 8) {
          hasLongNumber = true
        }
        run = 0
      }
    }
    if (run >= 8) {
      hasLongNumber = true
    }
    if (hasLongNumber) {
      return '一条记录'
    }
    if (s.startsWith('自检：') || s.startsWith('自检:') || s.startsWith('自检-')) {
      return s.substring(3).trim().length > 0 ? s.substring(3).trim() : '一条记录'
    }
  }
  return s
}

/**
 * 记忆同步客户端 —— 鸿蒙端读写共享记忆的唯一出口。
 *
 * 真实接口（宥枢 start.js 的 /api/fusion/*，已在本机 HTTP 实测）：
 *   GET  /api/fusion/status           → 三端在线状态 + 事件 + 共同记忆
 *   POST /api/fusion/ping  {peer,note} → 上报心跳，让中枢知道「鸿蒙端在线」
 *   POST /api/fusion/note  {peer,text} → 写一条共同记忆（ECHO / 网页立刻可见）
 *   POST /api/fusion/chat  {peer,text,reply} → 把对话记进共同记忆
 *   POST /api/fusion/reset            → 演示前归零
 *
 * 所有方法都不抛异常：内核没启动时返回离线状态，App 主体功能不受影响（NFR：断网不白屏）。
 */
export class FusionClient {
  private static client: RawHttpClient | null = null

  private static async getClient(): Promise<RawHttpClient> {
    if (FusionClient.client === null) {
      const base = await EnvConfig.getBaseUrl()
      const token = EnvConfig.getFusionToken()
      FusionClient.client = new RawHttpClient(base, token)
    }
    return FusionClient.client
  }

  /** 地址在设置页改过之后要重建 */
  static reset(): void {
    FusionClient.client = null
  }

  /** 拉全量链路状态；连不上时返回带提示的离线对象 */
  static async status(): Promise<FusionLinkStatus> {
    const result = new FusionLinkStatus()
    try {
      const client = await FusionClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/fusion/status')
      result.ok = bool(raw['ok'])
      result.service = str(raw['service'])
      result.online = num(raw['online'])
      result.total = num(raw['total'], 3)

      const stats = asRecord(raw['stats'])
      result.pings = num(stats['pings'])
      result.notes = num(stats['notes'])
      result.chats = num(stats['chats'])

      const peers = asRecord(raw['peers'])
      for (const key of PEER_KEYS) {
        const p = asRecord(peers[key])
        const peer = new FusionPeer(key, str(p['label'], key))
        peer.online = bool(p['online'])
        peer.secondsAgo = num(p['secondsAgo'], -1)
        peer.pings = num(p['pings'])
        peer.notes = num(p['notes'])
        peer.chats = num(p['chats'])
        peer.note = str(p['note'])
        result.peerList.push(peer)
      }

      const events = raw['events']
      if (events !== undefined && events !== null) {
        const arr = events as Object[]
        for (const item of arr) {
          const e = asRecord(item)
          const ev = new FusionEvent()
          ev.at = num(e['at'])
          ev.peer = str(e['peer'])
          ev.label = str(e['label'])
          ev.kind = str(e['kind'])
          ev.text = tidyText(str(e['text']))
          result.events.push(ev)
        }
      }

      const memory = raw['memory']
      if (memory !== undefined && memory !== null) {
        const arr = memory as Object[]
        for (const item of arr) {
          const m = asRecord(item)
          const mi = new FusionMemoryItem()
          mi.at = num(m['at'])
          mi.peer = str(m['peer'])
          mi.label = str(m['label'])
          mi.kind = str(m['kind'])
          mi.text = tidyText(str(m['text']))
          mi.seq = num(m['seq'])
          result.memory.push(mi)
        }
      }
    } catch (error) {
      result.ok = false
      result.online = 0
      result.total = 3
      result.peerList = []
      for (let i = 0; i < PEER_KEYS.length; i++) {
        result.peerList.push(new FusionPeer(PEER_KEYS[i], PEER_LABELS[i]))
      }
      result.hint = '当前使用本机数据：连上电脑上的内核后，记忆会自动同步，'
        + 'App 其余功能不受影响。'
    }
    return result
  }

  /** 上报本端心跳。成功返回 true，失败静默 false */
  static async ping(note: string): Promise<boolean> {
    try {
      const client = await FusionClient.getClient()
      const body: Record<string, Object> = {}
      body['peer'] = 'harmony'
      body['note'] = note
      await client.post<Record<string, Object>>('/api/fusion/ping', body)
      return true
    } catch (error) {
      return false
    }
  }

  /** 写一条共同记忆（跨端可见） */
  static async writeNote(text: string): Promise<boolean> {
    try {
      const client = await FusionClient.getClient()
      const body: Record<string, Object> = {}
      body['peer'] = 'harmony'
      body['text'] = text
      await client.post<Record<string, Object>>('/api/fusion/note', body)
      return true
    } catch (error) {
      return false
    }
  }

  /** 把一轮对话记进共同记忆，供 ECHO / 网页端看到「鸿蒙端聊了什么」 */
  static async writeChat(text: string, reply: string): Promise<boolean> {
    try {
      const client = await FusionClient.getClient()
      const body: Record<string, Object> = {}
      body['peer'] = 'harmony'
      body['text'] = text
      body['reply'] = reply
      await client.post<Record<string, Object>>('/api/fusion/chat', body)
      return true
    } catch (error) {
      return false
    }
  }

  /** 演示前把事件与共同记忆归零 */
  static async resetDemo(): Promise<boolean> {
    try {
      const client = await FusionClient.getClient()
      const body: Record<string, Object> = {}
      await client.post<Record<string, Object>>('/api/fusion/reset', body)
      return true
    } catch (error) {
      return false
    }
  }
}
