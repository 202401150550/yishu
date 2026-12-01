import { RawHttpClient } from '../../common/net/RawHttpClient'
import { EnvConfig } from '../../common/net/EnvConfig'
import {
  BodyStatus,
  BootInfo,
  DrawingItem,
  LibraryFile,
  MadeFile,
  MethodItem,
  NotebookPiece,
  PromptInfo,
  ProposalItem,
  ScheduleItem,
  SessionItem,
  SkillItem,
  SoundOptions,
  UsageStatus,
  VoiceOption,
} from '../model/KernelModels'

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

function listOf(v: Object | undefined): Object[] {
  if (v === undefined || v === null) {
    return []
  }
  return v as Object[]
}

/**
 * 内核扩展客户端 —— 鸿蒙端「全功能接入」的统一出口。
 *
 * 设计（对应分层原则）：
 *   - 一个类集中封装 2.3.21 内核的扩展接口（本子/相册/文件/计划/Skills/声音/多她/用量）；
 *   - 与 FusionClient 同构：所有方法都不抛异常，连不上内核返回空态/离线值，
 *     页面按空数据渲染，不白屏（NFR：断网降级）；
 *   - 数据模型全部收敛在 core/model/KernelModels，UI 不感知内核字段。
 */
export class KernelClient {
  private static client: RawHttpClient | null = null

  private static async getClient(): Promise<RawHttpClient> {
    if (KernelClient.client === null) {
      const base = await EnvConfig.getBaseUrl()
      const token = EnvConfig.getFusionToken()
      KernelClient.client = new RawHttpClient(base, token)
    }
    return KernelClient.client
  }

  /** 地址在设置页改过之后要重建 */
  static reset(): void {
    KernelClient.client = null
  }

  // ---------- 本子 ----------

  /** 她写的本子（GET /api/notebook → pieces[]） */
  static async notebook(): Promise<NotebookPiece[]> {
    const out: NotebookPiece[] = []
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/notebook')
      for (const item of listOf(raw['pieces'])) {
        const r = asRecord(item)
        const p = new NotebookPiece()
        p.id = str(r['id'])
        p.title = str(r['title'])
        p.subtitle = str(r['subtitle'])
        p.text = str(r['text'])
        p.at = num(r['at'])
        out.push(p)
      }
    } catch (error) {
      // 连不上内核：空态
    }
    return out
  }

  // ---------- 身体与睡眠 ----------

  /** 身体状态（GET /api/body） */
  static async body(): Promise<BodyStatus> {
    const out = new BodyStatus()
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/body')
      out.tireless = bool(raw['tireless'])
    } catch (error) {
      // 离线空态
    }
    return out
  }

  /** 切「永不疲劳」开关（POST /api/body {tireless}） */
  static async setTireless(tireless: boolean): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      body['tireless'] = tireless
      await client.post<Record<string, Object>>('/api/body', body)
      return true
    } catch (error) {
      return false
    }
  }

  /** 哄她睡觉（POST /api/sleep） */
  static async sleep(): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      await client.post<Record<string, Object>>('/api/sleep', body)
      return true
    } catch (error) {
      return false
    }
  }

  /** 唤醒（POST /api/wake） */
  static async wake(): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      await client.post<Record<string, Object>>('/api/wake', body)
      return true
    } catch (error) {
      return false
    }
  }

  /** 让她「此刻想想」（POST /api/muse/now） */
  static async museNow(): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      await client.post<Record<string, Object>>('/api/muse/now', body)
      return true
    } catch (error) {
      return false
    }
  }

  // ---------- Skills / 做法 ----------

  /** Skills 列表（GET /api/skills → skills[]） */
  static async skills(): Promise<SkillItem[]> {
    const out: SkillItem[] = []
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/skills')
      for (const item of listOf(raw['skills'])) {
        const r = asRecord(item)
        const s = new SkillItem()
        s.id = str(r['id'])
        s.name = str(r['name'])
        s.desc = str(r['desc'])
        s.on = bool(r['on'], true)
        out.push(s)
      }
    } catch (error) {
      // 离线空态
    }
    return out
  }

  /** 开关一个 Skill（POST /api/skills） */
  static async setSkill(id: string, on: boolean): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      body['id'] = id
      body['on'] = on
      await client.post<Record<string, Object>>('/api/skills', body)
      return true
    } catch (error) {
      return false
    }
  }

  /** 做法/观念列表（GET /api/methods → methods[]） */
  static async methods(): Promise<MethodItem[]> {
    const out: MethodItem[] = []
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/methods')
      for (const item of listOf(raw['methods'])) {
        const r = asRecord(item)
        const m = new MethodItem()
        m.id = str(r['id'])
        m.text = str(r['text'])
        m.at = num(r['at'])
        out.push(m)
      }
    } catch (error) {
      // 离线空态
    }
    return out
  }

  // ---------- 计划 ----------

  /** 计划列表（GET /api/schedule → items[]） */
  static async schedule(): Promise<ScheduleItem[]> {
    const out: ScheduleItem[] = []
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/schedule')
      for (const item of listOf(raw['items'])) {
        const r = asRecord(item)
        const s = new ScheduleItem()
        s.id = str(r['id'])
        s.what = str(r['what'])
        s.task = bool(r['task'])
        s.when = str(r['when'])
        s.at = num(r['at'])
        s.repeat = str(r['repeat'])
        s.done = num(r['done'])
        out.push(s)
      }
    } catch (error) {
      // 离线空态
    }
    return out
  }

  /** 取消一条计划（POST /api/schedule/cancel {id}） */
  static async cancelSchedule(id: string): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      body['id'] = id
      await client.post<Record<string, Object>>('/api/schedule/cancel', body)
      return true
    } catch (error) {
      return false
    }
  }

  // ---------- 资料库 / 相册 / 画作 ----------

  /** 资料库文件列表（GET /api/library → files[]） */
  static async library(): Promise<LibraryFile[]> {
    const out: LibraryFile[] = []
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/library')
      for (const item of listOf(raw['files'])) {
        const r = asRecord(item)
        const f = new LibraryFile()
        f.id = str(r['id'])
        f.name = str(r['name'])
        f.kind = str(r['kind'])
        f.chars = num(r['chars'])
        f.at = num(r['at'])
        f.cut = bool(r['cut'])
        out.push(f)
      }
    } catch (error) {
      // 离线空态
    }
    return out
  }

  /** 删除资料库文件（POST /api/library/delete {id}） */
  static async deleteLibrary(id: string): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      body['id'] = id
      await client.post<Record<string, Object>>('/api/library/delete', body)
      return true
    } catch (error) {
      return false
    }
  }

  /** 她交出的文件列表（GET /api/made → files[]） */
  static async made(): Promise<MadeFile[]> {
    const out: MadeFile[] = []
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/made')
      for (const item of listOf(raw['files'])) {
        const r = asRecord(item)
        const m = new MadeFile()
        m.id = str(r['id'])
        m.ext = str(r['ext'])
        m.name = str(r['name'])
        m.kind = str(r['kind'])
        m.size = num(r['size'])
        m.at = num(r['at'])
        m.about = str(r['about'])
        out.push(m)
      }
    } catch (error) {
      // 离线空态
    }
    return out
  }

  /** 画作列表（GET /api/drawings → drawings[]） */
  static async drawings(): Promise<DrawingItem[]> {
    const out: DrawingItem[] = []
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/drawings')
      for (const item of listOf(raw['drawings'])) {
        const r = asRecord(item)
        const d = new DrawingItem()
        d.id = str(r['id'])
        d.at = num(r['at'])
        d.kind = str(r['kind'])
        d.about = str(r['about'])
        out.push(d)
      }
    } catch (error) {
      // 离线空态
    }
    return out
  }

  // ---------- 声音 ----------

  /** 声音选项（GET /api/sound-options） */
  static async soundOptions(): Promise<SoundOptions> {
    const out = new SoundOptions()
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/sound-options')
      const chosen = raw['chosen']
      if (chosen !== undefined && chosen !== null) {
        const c = asRecord(chosen)
        out.chosen = str(c['name'])
      } else {
        out.chosen = str(raw['chosenName'])
      }
      for (const item of listOf(raw['edge'])) {
        const r = asRecord(item)
        const v = new VoiceOption()
        v.name = str(r['name'])
        v.short = str(r['short'])
        v.lang = str(r['lang'])
        v.gender = str(r['gender'])
        v.traits = str(r['traits'])
        out.edge.push(v)
      }
      for (const item of listOf(raw['local'])) {
        const r = asRecord(item)
        const v = new VoiceOption()
        v.name = str(r['name'])
        v.short = str(r['short'])
        v.lang = str(r['lang'])
        v.gender = str(r['gender'])
        v.traits = str(r['traits'])
        out.local.push(v)
      }
    } catch (error) {
      // 离线空态
    }
    return out
  }

  /** 选声音（POST /api/sound-choose {name}） */
  static async chooseSound(name: string): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      body['name'] = name
      await client.post<Record<string, Object>>('/api/sound-choose', body)
      return true
    } catch (error) {
      return false
    }
  }

  // ---------- 提示词 / 用量 / 内核信息 ----------

  /** 系统提示词（GET /api/prompt） */
  static async prompt(): Promise<PromptInfo> {
    const out = new PromptInfo()
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/prompt')
      out.text = str(raw['text'])
      out.max = num(raw['max'])
    } catch (error) {
      // 离线空态
    }
    return out
  }

  /** 接口用量（GET /api/usage） */
  static async usage(): Promise<UsageStatus> {
    const out = new UsageStatus()
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/usage')
      out.since = num(raw['since'])
      const total = asRecord(raw['total'])
      out.calls = num(total['calls'])
      out.input = num(total['input'])
      out.cached = num(total['cached'])
      out.output = num(total['output'])
    } catch (error) {
      // 离线空态
    }
    return out
  }

  /** 内核启动标记（GET /api/boot） */
  static async boot(): Promise<BootInfo> {
    const out = new BootInfo()
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/boot')
      out.boot = str(raw['boot'])
    } catch (error) {
      // 离线空态
    }
    return out
  }

  // ---------- 自我进化（她提的改动） ----------

  /** 待批/测试中的改动（GET /api/proposals） */
  static async proposals(): Promise<ProposalItem[]> {
    const out: ProposalItem[] = []
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/api/proposals')
      const rawObj: Object = raw as Object
      const arr: Object[] = rawObj as Object[]
      for (const item of arr) {
        const r = asRecord(item)
        const p = new ProposalItem()
        p.id = str(r['id'])
        p.at = num(r['at'])
        p.why = str(r['why'])
        p.status = str(r['status'])
        const edits = r['edits']
        if (edits !== undefined && edits !== null) {
          const editArr = edits as Object[]
          for (const e of editArr) {
            const er = asRecord(e)
            p.editFiles.push(str(er['file']))
          }
        }
        out.push(p)
      }
    } catch (error) {
      // 离线空态
    }
    return out
  }

  /** 处理一份改动（POST /api/proposals/decide {id, ok}） */
  static async decideProposal(id: string, ok: boolean): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      body['id'] = id
      body['ok'] = ok
      await client.post<Record<string, Object>>('/api/proposals/decide', body)
      return true
    } catch (error) {
      return false
    }
  }

  // ---------- 多她管理（/hub/sessions） ----------

  /** 会话列表（GET /hub/sessions） */
  static async sessions(): Promise<SessionItem[]> {
    const out: SessionItem[] = []
    try {
      const client = await KernelClient.getClient()
      const raw = await client.get<Record<string, Object>>('/hub/sessions')
      const list = raw['list']
      if (list !== undefined && list !== null) {
        const arr = list as Object[]
        for (const item of arr) {
          const r = asRecord(item)
          const s = new SessionItem()
          s.id = str(r['id'])
          s.name = str(r['name'])
          s.paused = bool(r['paused'])
          out.push(s)
        }
      } else {
        // 兼容直接返回列表的形态
        const rawObj: Object = raw as Object
        const arr = rawObj as Object[]
        for (const item of arr) {
          const r = asRecord(item)
          const s = new SessionItem()
          s.id = str(r['id'])
          s.name = str(r['name'])
          s.paused = bool(r['paused'])
          out.push(s)
        }
      }
    } catch (error) {
      // 离线空态
    }
    return out
  }

  /** 暂停 / 继续一个她（POST /hub/pause | /hub/resume {id}） */
  static async setSessionPaused(id: string, paused: boolean): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      body['id'] = id
      const path = paused ? '/hub/pause' : '/hub/resume'
      await client.post<Record<string, Object>>(path, body)
      return true
    } catch (error) {
      return false
    }
  }

  /** 改名（POST /hub/rename {id, name}） */
  static async renameSession(id: string, name: string): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      body['id'] = id
      body['name'] = name
      await client.post<Record<string, Object>>('/hub/rename', body)
      return true
    } catch (error) {
      return false
    }
  }

  /** 新建一个她（POST /hub/sessions {name}） */
  static async newSession(name: string): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      body['name'] = name
      await client.post<Record<string, Object>>('/hub/sessions', body)
      return true
    } catch (error) {
      return false
    }
  }

  /** 删除一个她（POST /hub/delete {id}） */
  static async deleteSession(id: string): Promise<boolean> {
    try {
      const client = await KernelClient.getClient()
      const body: Record<string, Object> = {}
      body['id'] = id
      await client.post<Record<string, Object>>('/hub/delete', body)
      return true
    } catch (error) {
      return false
    }
  }
}