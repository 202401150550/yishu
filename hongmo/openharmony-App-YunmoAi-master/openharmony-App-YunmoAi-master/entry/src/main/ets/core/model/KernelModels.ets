/**
 * 内核扩展数据模型 —— 鸿蒙端全功能客户端新增的领域模型。
 *
 * 来源：宥枢 2.3.21 真实接口（已在本机 HTTP 实测字段）。
 * 设计目的：与 MindModels / FusionModels 一致，表现层只认这里的类型，
 *   由 core/kernel/* 客户端把内核裸对象翻译成这些模型。
 */

/** 本子的一篇（GET /api/notebook → pieces[]） */
export class NotebookPiece {
  id: string = ''
  title: string = ''
  subtitle: string = ''
  text: string = ''
  at: number = 0
}

/** 身体状态（GET /api/body） */
export class BodyStatus {
  tireless: boolean = false
}

/**
 * 一个 Skill（GET /api/skills → skills[]）
 * 注意：内核里 on 表示「开着」，UI 上开关就是编辑这个字段。
 */
export class SkillItem {
  id: string = ''
  name: string = ''
  desc: string = ''
  on: boolean = true
}

/** 一条计划（GET /api/schedule → items[]） */
export class ScheduleItem {
  id: string = ''
  what: string = ''
  task: boolean = false
  when: string = ''
  at: number = 0
  repeat: string = ''
  done: number = 0
}

/** 接口用量（GET /api/usage） */
export class UsageStatus {
  since: number = 0
  calls: number = 0
  input: number = 0
  cached: number = 0
  output: number = 0
}

/** 资料库一个文件（GET /api/library → files[]） */
export class LibraryFile {
  id: string = ''
  name: string = ''
  kind: string = ''
  chars: number = 0
  at: number = 0
  cut: boolean = false
}

/** 她交出的一个文件（GET /api/made → files[]） */
export class MadeFile {
  id: string = ''
  ext: string = ''
  name: string = ''
  kind: string = ''
  size: number = 0
  at: number = 0
  about: string = ''
}

/** 一幅画（GET /api/drawings → drawings[]） */
export class DrawingItem {
  id: string = ''
  at: number = 0
  kind: string = ''
  about: string = ''
}

/** 声音选项（GET /api/sound-options → edge[]） */
export class VoiceOption {
  name: string = ''
  short: string = ''
  lang: string = ''
  gender: string = ''
  traits: string = ''
}

/** 声音设置全貌 */
export class SoundOptions {
  chosen: string = ''
  local: VoiceOption[] = []
  edge: VoiceOption[] = []
}

/** 系统提示词（GET /api/prompt） */
export class PromptInfo {
  text: string = ''
  max: number = 0
}

/** 方法/观念（GET /api/methods → methods[]），字段以内核实测为准 */
export class MethodItem {
  id: string = ''
  text: string = ''
  at: number = 0
}

/** 自我进化：她提的一个改动（GET /api/proposals） */
export class ProposalItem {
  id: string = ''
  at: number = 0
  why: string = ''
  status: string = ''
  /** 改动的文件清单（UI 展示用） */
  editFiles: string[] = []
}

/** 会话（多她管理，/hub/sessions） */
export class SessionItem {
  id: string = ''
  name: string = ''
  paused: boolean = false
}

/** 内核版本/状态信息（GET /api/boot） */
export class BootInfo {
  boot: string = ''
}