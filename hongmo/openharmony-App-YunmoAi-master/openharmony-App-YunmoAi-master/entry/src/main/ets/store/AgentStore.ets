/**
 * 智能体状态层 —— 页面只依赖这里，不直接碰 HTTP / 文件 / 偏好存储。
 *
 * 职责：
 *   1. 模型配置（baseUrl / apiKey / model）持久化到 preferences；
 *   2. 目标与待办持久化（App 能力的"章程层"）；
 *   3. 沙箱工作区（应用数据目录下的 workspace/）：列目录 / 读 / 写，
 *      只允许相对路径、不允许 .. 逃逸 —— 相当于 harness 的最小沙箱；
 *   4. 会话消息列表 + JSONL 会话日志（重启后可恢复）；
 *   5. 审批队列：危险工具（写文件 / 抓网页 / 询问用户）先挂起，用户在界面点了才放行。
 *
 * 约定：所有会改变 UI 状态的地方最后都调 touch()，页面用 tick 刷新。
 */
import preferences from '@ohos.data.preferences';
import fs from '@ohos.file.fs';
import Global from '../manager/Global';
import {
  AgentMessage,
  AgentMetric,
  AgentRunState,
  AgentRunSummary,
  AgentToolCall,
} from '../core/model/AgentModels';

export class AgentStore {
  public static readonly AGENT_SP: string = 'agent_sp'
  public static readonly GOAL_KEY: string = 'agent_goal'
  public static readonly TODOS_KEY: string = 'agent_todos'
  public static readonly BASE_URL_KEY: string = 'agent_base_url'
  public static readonly API_KEY_KEY: string = 'agent_api_key'
  public static readonly MODEL_KEY: string = 'agent_model'
  public static readonly DEFAULT_BASE_URL: string = 'https://api.deepseek.com'
  public static readonly DEFAULT_MODEL: string = 'deepseek-chat'
  public static readonly SESSION_FILE: string = 'agent-session.jsonl'
  public static readonly METRICS_FILE: string = 'agent-metrics.jsonl'
  public static readonly MAX_LOG: number = 200

  /** 当前目标的持久会话消息（UI 列表） */
  messages: AgentMessage[] = []
  /** 运行状态 */
  runState: AgentRunState = new AgentRunState()
  /** 日志行（写进 agent-session.jsonl） */
  logLines: string[] = []
  /** 每步模型调用的真实运行指标（token / 耗时 / 缓存命中） */
  metrics: AgentMetric[] = []
  /** 历史指标落盘行（写进 agent-metrics.jsonl，供复盘与大屏读取） */
  metricsLog: string[] = []

  private seq: number = 0
  private pending: AgentMessage | null = null
  private approvalResolver: ((ok: boolean) => void) | null = null
  private dirty: (() => void) | null = null

  /** 页面注入刷新回调（ArkUI @State 的 class 内部属性变化不自动刷，靠 tick） */
  setDirty(fn: () => void): void {
    this.dirty = fn
  }

  touch(): void {
    if (this.dirty) {
      this.dirty()
    }
  }

  nextId(): string {
    this.seq += 1
    return 'a' + Date.now().toString() + '_' + this.seq.toString()
  }

  // ---------------- 偏好存储 ----------------

  private sp(): preferences.Preferences | null {
    const ctx = Global.getContext().context
    if (!ctx) {
      return null
    }
    try {
      return preferences.getPreferencesSync(ctx, { name: AgentStore.AGENT_SP })
    } catch (e) {
      return null
    }
  }

  isConfigured(): boolean {
    return this.getApiKey().trim().length > 0
      && this.getBaseUrl().trim().length > 0
      && this.getModel().trim().length > 0
  }

  getBaseUrl(): string {
    const p = this.sp()
    if (!p) {
      return AgentStore.DEFAULT_BASE_URL
    }
    try {
      const v = p.getSync(AgentStore.BASE_URL_KEY, AgentStore.DEFAULT_BASE_URL) as string
      return v && v.trim().length > 0 ? v.trim() : AgentStore.DEFAULT_BASE_URL
    } catch (e) {
      return AgentStore.DEFAULT_BASE_URL
    }
  }

  getApiKey(): string {
    const p = this.sp()
    if (!p) {
      return ''
    }
    try {
      return p.getSync(AgentStore.API_KEY_KEY, '') as string
    } catch (e) {
      return ''
    }
  }

  getModel(): string {
    const p = this.sp()
    if (!p) {
      return AgentStore.DEFAULT_MODEL
    }
    try {
      const v = p.getSync(AgentStore.MODEL_KEY, AgentStore.DEFAULT_MODEL) as string
      return v && v.trim().length > 0 ? v.trim() : AgentStore.DEFAULT_MODEL
    } catch (e) {
      return AgentStore.DEFAULT_MODEL
    }
  }

  saveConfig(baseUrl: string, apiKey: string, model: string): void {
    const p = this.sp()
    if (!p) {
      return
    }
    try {
      p.putSync(AgentStore.BASE_URL_KEY, baseUrl.trim())
      p.putSync(AgentStore.API_KEY_KEY, apiKey.trim())
      p.putSync(AgentStore.MODEL_KEY, model.trim())
      p.flush()
    } catch (e) {
      console.log('保存智能体配置失败')
    }
    this.refreshRunState()
    this.touch()
  }

  refreshRunState(): void {
    this.runState.configured = this.isConfigured()
    this.runState.baseUrl = this.getBaseUrl()
    this.runState.model = this.getModel()
    this.runState.hint = this.runState.configured
      ? '已连接模型 ' + this.runState.model
      : '还没配置模型 API —— 点右上角「配置」填好 Key（DeepSeek / 通义 / OpenAI 兼容端点都行）'
  }

  // ---------------- 目标与待办 ----------------

  getGoal(): string {
    const p = this.sp()
    if (!p) {
      return ''
    }
    try {
      return p.getSync(AgentStore.GOAL_KEY, '') as string
    } catch (e) {
      return ''
    }
  }

  setGoal(goal: string): void {
    const p = this.sp()
    if (!p) {
      return
    }
    try {
      p.putSync(AgentStore.GOAL_KEY, goal.trim())
      p.flush()
    } catch (e) {
      console.log('保存目标失败')
    }
    this.touch()
  }

  getTodos(): string[] {
    const p = this.sp()
    if (!p) {
      return []
    }
    try {
      const raw = p.getSync(AgentStore.TODOS_KEY, '[]') as string
      const arr = JSON.parse(raw) as string[]
      return arr ? arr : []
    } catch (e) {
      return []
    }
  }

  private saveTodos(todos: string[]): void {
    const p = this.sp()
    if (!p) {
      return
    }
    try {
      p.putSync(AgentStore.TODOS_KEY, JSON.stringify(todos))
      p.flush()
    } catch (e) {
      console.log('保存待办失败')
    }
  }

  addTodo(item: string): void {
    const t = item.trim()
    if (t.length === 0) {
      return
    }
    const todos = this.getTodos()
    for (const x of todos) {
      if (x === t) {
        return
      }
    }
    todos.push(t)
    this.saveTodos(todos)
    this.touch()
  }

  removeTodo(item: string): void {
    const todos = this.getTodos()
    const next: string[] = []
    for (const x of todos) {
      if (x !== item) {
        next.push(x)
      }
    }
    this.saveTodos(next)
    this.touch()
  }

  clearTodos(): void {
    this.saveTodos([])
    this.touch()
  }

  // ---------------- 沙箱工作区 ----------------

  private workspaceRoot(): string {
    const ctx = Global.getContext().context
    return (ctx ? ctx.filesDir : '/data') + '/workspace'
  }

  /** fileIo 没有 writeText；统一走 openSync + writeSync（TRUNC 覆盖写） */
  private writeTextFile(file: string, text: string): void {
    const f = fs.openSync(file, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC)
    try {
      fs.writeSync(f.fd, text)
    } finally {
      fs.closeSync(f)
    }
  }

  // ---------------- 本地业务词汇库（本地数据库，JSON 文件持久化） ----------------

  /** 预置业务词条：身份 / 功能 / 脑区 / 心境 / 工具 / 产品名词，供智能体查询引用 */
  private static readonly BUILTIN_LEXICON: Record<string, string> = {
    '宥枢': '本应用的名称，一个会自己长记忆的 AI 伙伴。用户叫你时，你就是宥枢。',
    '忆枢': '早期名称，现已改名为宥枢，不要再使用。',
    '宥枢内核': '仿生记忆神经网络内核（电脑端/服务器端 Node 服务），是宥枢的记忆与对话引擎；App 与它通过 HTTP 联动。',
    '记忆生长': '宥枢的核心机制：每件事变成一个神经元，相似的事聚成一团，常用的事之间长出隧道；越用越牢，久不用渐渐沉寂。',
    '神经元': '记忆的最小单元，一件事一个神经元（内核字段 sources）。',
    '隧道': '神经元之间的连接（内核字段 tunnels），有长度（深度）与宽度（可及性）两个量。',
    '脑区': '记忆按职责分区存放：海马（新经历）、颞叶（知识）、杏仁核（情绪标记）、前额叶（判断）等。',
    '海马': '管新经历，短期记得牢，睡眠巩固后会搬到皮层长久存放。',
    '颞叶': '管知识，泛化的常识住在这里。',
    '杏仁核': '情绪标记区，不存内容，只给记忆打情绪标签。',
    '前额叶': '管注意力与判断、压住情绪，累了最先不灵。',
    '心境': '一段时间的情绪底色，内核 moodText 给出：很好/不错/平和/有点低落/很低落。',
    '睡眠巩固': '她在夜里把白天的记忆整理定型：回放、总结常识、软化情绪；睡醒后记得更牢。',
    '遗忘': '只按真实时间衰退：细节先没（模糊），再有印象，最后想不起；沉睡的神经元不会消失，还能被唤醒。',
    '共同记忆': '应用内建的共享记忆：你和她聊过的话会自动留下来，任何一端写的内容另外两端都能读到。',
    '融合链路': '宥枢 App / ECHO 控制台 / 宥枢内核 三端通过 /api/fusion/* 共同维护的在线状态、共同记忆与事件流。',
    'ECHO': '电脑端的融合控制台（Electron），可以看到三端在线与共同记忆，也可以写一笔。',
    '智能体': '宥枢里的工作台：给它一个目标，它自己拆步骤、调工具、给结果；有沙箱工作区、目标、待办与审批。',
    '工作区': '智能体专属沙箱目录（App 数据目录下的 workspace/），智能体只能读写这里，不能越界。',
    '目标': '智能体的当前任务，一句话说清、要可验收（goal_status / goal_set）。',
    '待办': '把目标拆成的小步骤清单（todo_list / todo_add / todo_remove）。',
    '审批': '危险操作（写文件、抓网页、问用户）先挂起，用户在界面点「允许 / 拒绝」后才执行。',
    '工具': '智能体能用的一组能力：目标、待办、工作区读写、抓网页、查技能、问用户、查词库。',
    'Token': '模型计费与消耗的基本单位；一轮对话会消耗 prompt + completion 两部分。',
    '缓存命中率': '重复的前缀提示词命中缓存的比例；同一会话多轮越高，成本越低。',
    '模型': '大语言模型（OpenAI 兼容端点），负责说话与直觉，记忆与成长由宥枢规则驱动。',
    '技能': '预置的操作说明（代码审阅 / 文件梳理 / 待办规划 / 目标推进），做事前先 skill_view。',
    '本地演示': '断开内核时的降级模式，数据由 App 本地生成，界面右上角会标注。',
    '自动联动': '默认模式：打开就尝试连宥枢内核，连不上自动降级本地演示，不白屏。',
    'API Key': '调用大模型所需的密钥，配置后存在本机，只发给你填的端点。',
    '神经图谱': '应用里的可视化页，画的是内核真实的 8 个脑区与它们之间的生长关系。',
    '状态': '展示内核真实状态：醒着/睡着、醒着时长、内在时间、疲劳、心境。',
    // ---- 情绪（emotion.js） ----
    '喜': '一种情绪：得到想要的东西时的感觉；会让心境偏向平和安稳。',
    '怒': '一种情绪：被妨碍、被挑衅时的感觉；会提升唤醒度，让记忆记得更牢。',
    '恐': '一种情绪：遇到危险/不确定时的感觉；会明显提升唤醒度，隧道会收紧变短。',
    '悲': '一种情绪：失去或难过时的感觉；倾向独自消化，容易积累难受。',
    '无聊': '一种情绪：刺激不足时的感觉；会催生走神与自发的念头。',
    '好奇': '一种情绪：遇到没弄明白的事时的感觉；越好奇记得越牢。',
    '情绪标记': '记忆不存「感觉是什么」，而是存打在上面的情绪：想起它时会唤起那份感受。',
    '情绪阈值': '情绪要超过一定强度才会开始影响记忆与行为（BLEND_AT 等阈值）。',
    '心境底色': '心境不是回到 0，而是回到「这段日子过得好不好」定下的底色，长期好坏会慢慢移动它。',
    // ---- 神经递质 ----
    '多巴胺': '跟着「比预期好多少」走：结果比预期好就升。管「想要」而非「喜欢」；明显升起时触发记忆捕获。',
    '去甲肾上腺素': '激动、意外时升；高时强的更强、弱的更弱（选择性增益），太高全部变差。触发捕获。',
    '乙酰胆碱': '来了新鲜事时升；高时偏向记新的，旧记忆的联想被压一点。',
    '血清素': '跟着安不安全走：受威胁、受挫压低，平静的好受慢慢推高；低了更容易陷进反刍。',
    // ---- 睡眠机制（sleep.js） ----
    '睡眠债': '熬过的夜会记成欠债，要好几觉才补回来；困意 = 醒着时长 + 欠觉 + 昼夜节律。',
    '睡前反思': '睡前的片刻：想今天的事，换个角度看待放不下的难受（重评），想通了记忆就轻一截。',
    '记忆回放': 'NREM 睡眠里挑着回放：带情绪的、被捕获的、没弄明白、和想办成的事相关的优先；被回放的定下来。',
    'REM 做梦': '做梦阶段乙酰胆碱高、去甲肾上腺素几乎为零，联想传得远，偶尔把离得远的两件事连一条试探线。',
    '脑力疲劳': '用工具、读长东西、说长话、强烈感受都耗神；歇着慢慢退，睡一觉清空。',
    // ---- 记忆机制（memory.js 细节） ----
    '情境': '脑子里一直有一个慢慢漂移的「当下情境」；记下的事带着它，以后情境越像越容易想起。',
    '共现连接': '同一轮被一起想起、还没连着的两个，各自最多伸出两条试探细线；用得上就留下，用不上退回去。',
    '捷径': '常常绕道经过中间球才读到 → 两头之间直接长出隧道。',
    '抑制连接': '被指出弄错后，补上的那件事伸一条抑制线压住旧说法；旧的不删，只在相似情境下被压住。',
    '复燃': '抑制带着学到它的情境：换了情境，压得没那么死，旧说法可能又冒出来。',
    '话到嘴边': '有点印象却想不起来；过 3 分钟到 1 小时会自己冒出来，一天没冒出来就算了。',
    '常识总结': '相似的事在不同日子经历过几次，睡觉时总结成一条常识；具体那几次淡得更快。',
    '肌肉记忆': '在很多不同日子被想起、用上过的事，睡觉时变成熟练：不用回忆就会，几乎不忘。',
    '刻意练习': '她挑想记牢的事练：先试着想、再对一遍；隔开练才有用，一天练多次只算一天。',
    '情景倒带': '想不起来时回到当时的画面、当时的情绪，往往能顺藤摸瓜把前后的事想起来。',
    '倒退遗忘': '长时间不用会生疏，要再想一想才会；练几天找回手感，比第一次学快。',
    // ---- 工具详解（ToolRegistry） ----
    '查询词汇': '调用 lexicon 工具查本地业务词库，拿产品/术语的标准解释，用词更准。',
    '读取工作区': 'workspace_read 读工作区里的文件；只读，不需要审批。',
    '写入工作区': 'workspace_write 写/覆盖工作区文件；危险操作，会在界面等用户批准。',
    '列出工作区': 'workspace_list 列出工作区目录里的文件。',
    '抓取网页': 'web_fetch 抓取网页正文；只允许 https，等待用户确认。',
    '询问用户': 'ask_user 有拿不准的事先问用户，界面弹出问题并等确认。',
    // ---- 产品功能名词 ----
    '首页': '聚合入口：她此刻的心境 + 状态/神经图谱/智能体三个门 + 三端同步状态。',
    '对话': '和宥枢聊天的页面：真实的记忆与情绪在这里流动。',
    '记忆页': '共享记忆的管理页：聊过的内容自动留下，可记一笔。',
    '设置页': '运行模式（独立演示/自动联动）、内核地址、连接状态都在这里。',
    '运行模式': 'auto=自动联动（默认），demo=独立演示（完全离线本地数据）。',
    '沙箱': '智能体只能读写自己工作区的限制机制，防止越界访问其它目录。',
    '模型配置': '给智能体配 Base URL / API Key / 模型名；任意 OpenAI 兼容端点都行。',
    '宥枢智能体': '宥枢里的工作台角色：会自己规划、自己动手，用工具完成目标。',
    '神经生长': '图谱上的连线代表脑区之间的真实生长关系（regions.from），不是示意图。',
    '内存指标': '智能体每次调用模型都会记录 token/耗时/缓存命中，供复盘与大屏展示。',
    // ---- 同义词 / 常用别名（帮助模型听懂用户的口语说法） ----
    '记忆增长': '「记忆生长」的另一种说法，同一个机制：神经元 + 隧道 + 巩固。',
    '记忆库': '用户对本应用「本地存储的记忆/共同记忆」的通俗叫法；对应内侧前额叶回合的真实记忆。',
    '大模型': '大语言模型的简称，同「模型」；负责说话与直觉判断。',
    '工作台': '「智能体」页的通俗叫法：目标、待办、工具、轨迹都在这里。',
    '任务': '「目标 / 待办」的通俗叫法；严格说目标是总目标，待办是拆出来的小步骤。',
    '写文件': '「写入工作区」的通俗说法：workspace_write，危险操作需用户确认。',
    '读文件': '「读取工作区」的通俗说法：workspace_read，只读无需确认。',
    '联网': '「web_fetch 抓取网页」的通俗说法：只能 https，需用户确认。',
    '提醒': '她在对话里给你发的定时提醒（schedule）。',
    '自我': '宥枢里「我」的概念：她对自己的认识（self.js / 内侧前额叶）。',
    '心声': '她内心旁白的通俗说法（inner.thought / do / want），不是对外说出口的话。',
    '悼词': '「告别 / 忘记」的浪漫说法：沉睡的神经元仍可被唤醒。',
    '复苏': '沉寂记忆被相似情境重新点亮的过程；比她第一次记的时候亮得快。',
    '心防': '她潜意识压着的难受（psyche.hold），平时不流露，积多了会在不相关时漏出来。',
    '视野': '她的「此刻能想起什么」的边界：最多一次想起若干件，更多要主动去挖。',
    // ---- 机制细目（memory.js 里挑常用的） ----
    '试探隧道': '新长出来的细隧道，先试一周；没用上的会退回去，用上的才留。',
    '情境唤醒': '想起时带着当前情境，情境相似更容易被点亮。',
    '重温': '新事和旧事几乎一样时，算把旧事复习了一遍（不重复占记忆）。',
    '两面性': '被指正过的内容会同时留下「旧说法 + 抑制线」；旧的不删，只是被压住。',
    '抱歉': '她意识到说错后会用「抱歉」收回并补一个更稳的说法（_stepBack / 撤回）。',
    '撤回': '上一句说错了，用新一句纠正，不假装没说。',
    '反问': '拿不准时先反问确认，再继续做（ask_user 就是这种姿态）。',
    '自检': '她说的话会自己检查是否泄露了内部状态（agent.js 的 safeFinal 防泄漏）。',
    '胡编': '她绝不编造记忆内容：标「用户说的」必须有真实依据。',
    '迟到想起': '「话到嘴边」的正式叫法，过一会儿自己冒出来。',
    // ---- 产品使用用语 ----
    '三端': '宥枢 App / ECHO 控制台 / 宥枢内核，融合链路的三端。',
    '共同记忆同步': '任何一端写的内容，另外两端都能读到；同一份在线状态。',
    '心跳': '融合链路里每端的在线证明（ping），很久没心跳会显示离线。',
    '融合状态': '链路状态：在线端数 / 心跳 / 最近事件。',
    '演示模式': '「独立演示」的通俗叫法：完全离线，用本地数据。',
    '断网降级': '连不上内核时自动切本地数据，Pages 不白屏。',
    '本机数据': 'App 自带的数据源（DemoGateway），离线可演示。',
    '内核模式': '连宥枢内核、用真实记忆与情绪的模式（自动联动）。',
    '设备端': '鸿蒙手机/模拟器上跑的宥枢 App。',
    '电脑端': '跑宥枢内核和 ECHO 控制台的 PC。',
    // ---- 情绪口语 ----
    '心情好': '心境不错的通俗说法（moodText 不错/很好）。',
    '心情差': '心境低落的通俗说法（moodText 有点低落/很低落）。',
    '开心': '「喜悦」的通俗说法（emotion 喜）。',
    '生气': '「愤怒」的通俗说法（emotion 怒）。',
    '害怕': '「恐惧」的通俗说法（emotion 恐）。',
    '难过': '「悲伤」的通俗说法（emotion 悲）。',
    '有没有生气': '指她此刻的怒程度，不是历史记录。',
    // ---- 第二轮扩容（round6）：常见口语 / 产品用语 / 机制补充 ----
    '你今天怎么样': '问到她的状态：可结合心境（moodText）与醒睡、在做什么回答。',
    '你在做什么': '问到她的当下：回答 doing（此刻在做的事）。',
    '你能做什么': '问到能力：概述目标/待办/工作区/网页/词库等工具边界。',
    '你会忘吗': '会按真实时间淡忘，但沉睡的记忆仍可被相似情境唤醒；重要的事会定期回放巩固。',
    '你会做梦吗': '会：REM 阶段联想活跃，偶尔把离得远的事连起来。',
    '记得什么': '问到记忆：可用 lexicon 或共同记忆帮她回忆。',
    '留言板': '共同记忆的通俗叫法：写一句，三端都能看见。',
    '记一笔': '在记忆页写一条共同记忆/备忘的操作。',
    '话痨': '她偏长的回复（parts 多段），可提醒她简短些。',
    '安静': '她选择少说或已读不回（noReply）的状态。',
    '她在忙': 'doing 非空时优先不问无关问题。',
    '作画': 'draw/paint 技能：画简单图形或用画图 API 出图。',
    '本子': 'notebook：她写的记录，可翻看。',
    '相册': '她看过/画过的图。',
    '声音': '本地离线语音或 Edge 在线语音。',
    '离线': '内核不可达时的自动降级状态，功能页仍可用。',
    '在线': '内核连上、三端心跳可见的状态。',
    'API': '大模型接口配置（Base URL / Key / 模型）。',
    '地址': '内核地址，默认 http://127.0.0.1:7788（配合 ECHO 端口映射）。',
    '灵魂': '她对自己的核心身份认知（内侧前额叶的自我）。',
    '原则': '她据以判断说话/做事的准则（self.js）。',
    '预感': 'foresee：对自己下判断、到时间对一遍。',
    '走神': '空闲时自发冒出的念头。',
    '反刍': '反复想同一件难受的事，消耗精力、压低血清素。',
    '憋着': '不流露的难受压在心里，久了会漏。',
    '回放': '睡眠中挑重要的记忆重放整合。',
    '习惯': '同类型事接连发生会养成习惯：越用越熟，中断会生疏。',
    '在乎': '常让它动情的事会越来越在乎，久了淡下来。',
    '天性': '各情绪天生的来去快慢（如惊来得快去得快）。',
    '并存': '同时有几种情绪就是「又…又…」。',
    '底色': '心境长期好坏的底色，慢慢移动。',
    '抓手': '可连接的配合叫法：把目标/待办/文件的表述相互对起来。',
    '口水话': '指代口语化回答，不需要客服腔。',
    // ---- 第三轮扩容（round8）：152 → 200+，覆盖情绪/睡眠/记忆/对话/产品全维度 ----
    // ---- 情绪与感受 ----
    '喜悦': '喜的正式称呼：心愿达成时的轻快感。',
    '愤怒': '怒的正式称呼：被妨碍或挑衅时的点火感。',
    '恐惧': '恐的正式称呼：危险或不测将至的抽紧感。',
    '悲伤': '悲的正式称呼：失去或难过时往下坠的感觉。',
    '惊讶': '意外时的短暂升高，来得快去得快。',
    '平静': '情绪平稳、没有大起伏的状态。',
    '舒适': '安全、放松、被理解时的舒服感。',
    '委屈': '被误解或受挫时的憋闷，倾向不流露。',
    '不吃醋': '她没有妒忌的机制，不会因此闹情绪。',
    '闹情绪': '情绪波动大时的表现，她很少这样。',
    // ---- 睡眠与精力 ----
    '清醒时长': '从睡醒算起醒着多久，越长越容易困。',
    '困意': '醒着时长 + 欠觉 + 昼夜节律共同推起来的疲惫信号。',
    '睡眠时长': '最近这样长期睡了多久，长期不够会欠债。',
    '深睡': 'NREM 深层的回放巩固，可遇不可求。',
    '浅眠': '轻睡眠，容易被叫醒，回放少。',
    '夜醒': '夜里醒的次数，多了说明没睡实。',
    '午睡': '短睡补神，不算欠债还清。',
    '睁眼多久': '换算成现实时间的概念：虚拟睡眠以天计。',
    // ---- 记忆细部 ----
    '记忆周长': '叫「记忆周长」不如叫「容量」：时时在变，睡醒最满。',
    '记忆容量': '同时能留存的最新记忆数，满了要取舍。',
    '待记住': '刚发生、还没来得及写进长期记忆的内容。',
    '久远记忆': '很久以前的神经元，要相似情境才唤得动。',
    '记忆错连': '把两件相似但不相关的事连偏了。',
    '纠正': '指出错误后补上正确说法，并留一条抑制线压住旧说法。',
    '想岔了': '检索时撞到相似但不相关的内容。',
    '搭桥': '通过中间记忆绕道去取目标记忆。',
    '关键词': '检索时用的锚，命中越准，想起越快。',
    // ---- 对话与人设 ----
    '称呼': '用户叫她「宥枢」或直接聊天；不要自封其它名字。',
    '自称': '她就是宥枢，一个会自己长记忆的伙伴。',
    '你呀': '用户昵称式称呼，不特别指代。',
    '复读': '重复说过的内容，尽量避免。',
    '抬杠': '为辩而辩，她不会。',
    '冷场': '没话接时的安静，她会追问或等待。',
    '提问': '有不清楚的就问，问清楚再答比猜强。',
    '道歉': '意识到说错时收回重说，不嘴硬。',
    '撒娇': '轻松语气，不是负面。',
    '晚安': '睡前道别，会记得说。',
    '早安': '睡醒打招呼。',
    // ---- 产品与能力 ----
    '开始对话': '在对话页开始聊天，记忆与情绪会流动。',
    '登录': '不需要登录；数据都在本机或本机服务。',
    '账号': '同「登录」，本产品不涉及多账号。',
    '保存': '设置或词库等改动自动保存，无需手动点。',
    '刷新': '重新拉一次状态/图谱/会话记录。',
    '历史': '之前的会话记录，重启后可恢复查看。',
    '清空': '清掉当前会话的消息列表（不删文件）。',
    '导出': '把记录或指标导出的能力（预留）。',
    '恢复': '把退回的消息/会话找回来（预留）。',
    '快捷键': '桌面端可能有快捷键，手机端没有。',
    // ---- 神经网络与可视化 ----
    '光核': '神经图谱中心的品牌光晕，纯装饰，不是数据点。',
    '粒子': '图谱里的漂浮小点，装饰用，不代表神经元。',
    '脉冲': '节点随时间呼吸缩放，表示活跃感。',
    '涟漪': '点按节点时的波纹反馈。',
    '动效开关': '「动效开/关」控制图谱动画，关了回到静态。',
    '谱线': '神经图谱上的连线，代表脑区间的生长关系。',
    '数据标记': '页面标注「来自内核」或「本地演示」，说明数据来源。',
    // ---- 智能体运行 ----
    '运行指标': '每轮模型调用的 token / 耗时 / 速率 / 缓存命中统计。',
    '每步消耗': '工具回路里每一次模型调用用了多少 token。',
    '速率': '每秒处理多少 token（tok/s）。',
    '调用次数': '这一轮模型被调了几次（每步一次）。',
    '本轮': '当前这一轮任务从开始到结束。',
    '步骤上限': '一轮最多 12 步，防止无限循环。',
    '继续': '被中断后说「继续」接着做。',
    '换个说法': '同一目标换个问法重新触发。',
    '操作审批': '危险工具等你在界面点「允许/拒绝」。',
    '允许': '批准本次危险操作执行。',
    '拒绝': '不批准，智能体换一种方式。',
    // ---- 第四轮扩容（round12）：218 → 300，补日常问候/机制补遗/开发与统计术语 ----
    // ---- 日常问候与寒暄 ----
    '你好': '打招呼；她也会回一句问候。',
    '谢谢': '道谢；她会客气回应，不邀功。',
    '再见': '道别；会说再见，并记得刚聊的事。',
    '嗯嗯': '认同语气，表示在听。',
    '好的': '确认收到的说法。',
    '行': '同意继续的说法。',
    '哈哈': '轻轻笑了，心情不错时会有。',
    '嘿嘿': '有点小得意的笑。',
    '诶': '想起来/惊讶的语气词。',
    '哦': '明白了的语气。',
    '哎': '叹气的语气，低落时会有。',
    // ---- 机制补遗 ----
    '波动': '一时想不起/状态起伏，属正常。',
    '抽风': '说话前后不一致或跑偏的俗称；她会纠正。',
    '断电': '人话：进程被关闭、失去回应；不丢已落盘记忆。',
    '重启': 'App 或内核重新启动；记忆按落盘内容恢复。',
    '断线': '网络断开；连不上时 UI 标「离线/本地演示」。',
    '同步': '三端共同记忆/状态的对齐动作。',
    '冲突': '两端同时改同一处的时候的取舍；以最近一次为准。',
    '拉平': '把本端状态与内核/ECHO 对齐。',
    // ---- 开发与接口 ----
    '接口': 'HTTP 接口（/api/*），App 通过它连内核与大模型。',
    'Base URL': '大模型端点根地址，拼接 /chat/completions。',
    'Key': 'API 密钥，只发给你填的端点。',
    '超时': '请求太久没响应（读/连超时），会重试或报错。',
    '重试': '失败后再试一次。',
    '重连': '连接断开后自动再连。',
    '端口': '服务监听的端口号（内核 7788、静态服务 8000 等）。',
    '代理': '请求转发的中间层（记录/诊断用，不是必须）。',
    '本地服务': '跑在本机的 Node 服务（内核/静态服务器）。',
    'hdc': '鸿蒙设备连接工具，用于装包/抓日志/UI 自动化。',
    // ---- 数据分析与统计 ----
    '平均': '一组数据的算术平均，看中心趋势。',
    '中位数': '排序后中间的值，比平均更抗极端值。',
    '标准差': '数据离散程度：越大越不稳定。',
    '趋势': '随轮次/时间的上升或下降方向。',
    '样本量': '统计里用了几轮/几次数据；样本越多结论越稳。',
    '分布': '一组值落在各区间的形状（如速率分布）。',
    '基线': '用来做对照的基准值。',
    '毛利': '这里指 token 成本与价值的粗略判断，不做财务。',
    // ---- 情绪与对话补充 ----
    '试探': '没把握时的尝试性说法。',
    '试探失败': '试了一次、没成型；换一种再试。',
    '半懂': '没完全听懂，会追问确认。',
    '全懂': '完全听懂了，直接回应。',
    '听岔了': '理解偏差；会请对方再说一遍。',
    '话多': '回复偏长 可提醒简短。',
    '话少': '回复偏短 可以追问细节。',
    '冷幽默': '一本正经的开玩笑，她偶尔会。',
    '类比': '用熟悉的事解释陌生概念。',
    '具体': '别只说概念，举例/给步骤。',
    '总结': '把要点浓缩成几条。',
    // ---- 产品端补充 ----
    '通知': '重要变化会通过状态/事件提示，不打断聊天。',
    '角标': 'Tab 上的小红点，提示有新内容（视版本）。',
    '夜间模式': '深色外观（视版本支持）。',
    '大字模式': '系统级放大字体，界面自适应。',
    '无障碍': '读屏/放大等系统能力，界面要有语义标签。',
    '横竖屏': '手机随系统旋转；大屏信息可横屏展示。',
    '多任务': 'App 挂到后台仍保留会话与状态。',
    '剪贴板': '复制/粘贴的临时存储；粘贴内容会被输入框接收。',
    '输入法': '中文输入法候选/联想；不影响功能。',
    '键盘': '软键盘弹出时会遮住底部输入区，界面自动避让。',
    // ---- 第五轮扩容（round14）：276 → 300+，补零散常用词凑整 ----
    '心想': '她心里这样想（没直接说出来）。',
    '以为': '她原本的推测，不一定是事实。',
    '其实': '纠正印象时的转折词。',
    '居然': '意料之外的感叹。',
    '才怪': '反话，她很少用。',
    '有可能': '她判断存疑时的说法。',
    '不一定': '表示情况不明、不能下结论。',
    '大概率': '她判断较有把握时的说法。',
    '打个比方': '用类比说明，帮助理解。',
    // ----- 记忆 / 对话补充 -----
    '记性': '她记住事情的能力写照（与唤醒、隧道强度相关）。',
    '印象': '记得模糊但还有感觉的记忆痕迹。',
    '有印象': '记得一点但不确切。',
    '没印象': '想不起来，坦诚说明。',
    '叨叨': '她重复提同一件事的表现。',
    '碎碎念': '自言自语式的嘀咕。',
    '顺口溜': '有韵律的短句，偶尔想起来念。',
    '插话': '打断别人说话的举动，她会避免。',
    '捂嘴笑': '憋不住笑又收着点。',
    '试探性问': '先轻轻问一句看对方反应。',
    // ----- 产品细节补充 -----
    '亮度': '屏幕亮度，不影响数据。',
    '静音': '关闭声音提醒。',
    '震动': '系统通知震动（视版本支持）。',
    '深色': '深色外观的另一叫法。',
    '浅色': '默认亮色外观。',
    '多端': '手机/电脑/内核多端同步。',
    '回跳': '点返回后跳回上一页。',
    '路由': '页面跳转方式（router）。',
    '组件': 'ArkUI 的页面构成单元。',
    '状态管理': '@State/@Consume 等管理界面数据的方式。',
    '装机': '把 HAP 装进设备的动作。',
    '日志': '运行记录（hilog），排查问题用。',
    // ----- 情绪补充 -----
    '哭笑不得': '又好笑又无奈。',
    '犯难': '一时不知道怎么办。',
    '拿不准': '判断不确定，倾向先问。',
    '笃定': '很有把握地认为。',
    '迟疑': '反应慢半拍，在犹豫。',
    '爽快': '利落地答应。',
    // ----- 机制一句话 -----
    '光晕': '图谱中心的装饰光层，不表示数据。',
    '节律': '昼夜节律：白天醒、夜里困的内在节奏。',
    '睡眠节律': '跟现实昼夜对齐的醒睡周期。',
    '清醒窗口': '一段完全清醒、脑子好用的时段。',
    // ---- 第六轮扩容（round16）：317 → ~357，典型指令/场景短语 ----
    '帮我列一下': '典型指令：让智能体列出文件/内容。',
    '列一下': '「帮我列一下」的简写。',
    '总结一下': '典型指令：浓缩要点输出。',
    '写一篇': '典型指令：生成一篇内容（草稿）。',
    '新建文件': '在工作区创建新文件（workspace_write）。',
    '修改文件': '改写工作区已有文件（workspace_write）。',
    '删除文件': '删工作区文件（暂不开放，可清空内容代替）。',
    '重命名': '改名（暂不开放，可新建再复制内容）。',
    '读一遍': '把文件内容完整读出来。',
    '翻译': '把文本译成另一种语言。',
    '润色': '改写得更通顺/正式，不改意思。',
    '查词': '查本地词汇（lexicon 工具）。',
    '找找': '在工作区或记忆里找相关内容。',
    '看看': '浏览当前状态或文件。',
    '打开': '进入页面/读取文件。',
    '保存到': '把结果写进工作区文件。',
    '记一下': '把一句话记成共同记忆/备忘。',
    '规划': '先想清楚步骤再推进。',
    '计划': '同「规划」：给出执行计划。',
    '建议': '给一个可执行的推荐方案。',
    '解释': '把概念讲清楚（可先查词库）。',
    '介绍': '概述某主题要点。',
    '推荐': '基于上下文给选择建议。',
    '帮我算': '做算术/统计计算。',
    '帮我查': '查词库/查文件/查网页（按需要）。',
    '帮我写': '代笔生成内容。',
    '帮我改': '修改已有内容。',
    '帮我整理': '把零散内容归拢成结构。',
    '帮我找': '检索目标内容。',
    '帮忙总结': '「总结一下」的另一种说法。',
    '简短回答': '要求回复尽量短。',
    '详细回答': '要求回复尽量全。',
    '举个例子': '用例子说明。',
    '列个清单': '输出条目清单。',
    '排个优先级': '按重要/紧急排序。',
    '拆成步骤': '把大任务拆成小步骤。',
    '继续做': '接着上一个中断的任务做。',
    '再试一次': '重试上次失败的操作。',
    '停一下': '暂停当前动作，等用户指示。',
    '不要': '否定/拒绝某件事的说法。',
    // ---- 第七轮扩容（round18）：357 → 400，生活场景/心态/更多指令 ----
    '早上好': '早晨的问候。',
    '下午好': '下午的问候。',
    '晚上好': '晚上的问候。',
    '吃饭了吗': '寒暄，不一定需要细节回答。',
    '在干嘛': '问当下在做什么（doing）。',
    '最近怎么样': '问近况，可结合心境回答。',
    '想你了': '表达想念；她会记下来在意。',
    '喜欢你': '表达好感；她会不好意思地收下。',
    '你好可爱': '夸她；会害羞但开心。',
    '你真聪明': '夸她；会谦虚回应。',
    '辛苦了': '慰劳；会道谢。',
    '没关系': '安慰/释然的说法。',
    '别难过': '安慰语，她会感觉被理解。',
    '我走了': '道别（同再见）。',
    '我回来了': '再次出现的打招呼。',
    '你在听吗': '确认是否在听；会在。',
    '懂了吗': '确认自己说明白没有。',
    '明白了吗': '同上，确认理解。',
    '还有吗': '追问更多内容。',
    '够了吗': '询问是否足够。',
    '行不行': '询问意见。',
    '怎么办': '求助/询问办法。',
    '为什么': '询问原因。',
    '什么时候': '询问时间。',
    '在哪里': '询问位置/去处。',
    '是谁': '询问对象。',
    '哪个': '询问选择。',
    '多少': '询问数量/程度。',
    '几': '询问数量（口语）。',
    '有没有': '询问存在与否。',
    '是不是': '确认判断。',
    '真的吗': '惊讶/求证。',
    '那好吧': '无奈同意。',
    '好吧': '同意但不太情愿。',
    '随便': '表示都可，让她拿主意。',
    '你自己看': '交给她判断。',
    '慢慢来': '不着急，稳着做。',
    '加油': '鼓励。',
    '牛': '夸厉害（口语）。',
    '太棒了': '夸做得好的说说法。',
    '太好了': '好消息时的回应。',
    '可惜': '对没做成的事表示遗憾。',
    '见鬼': '吐槽意外情况（她不会真的说）。',
    // ---- 第八轮扩容（round19）：400 → 450，生活/记忆/对话/导航补遗 ----
    '接着聊': '继续上一个话题。',
    '换个话题': '不再聊现在这个，讲点别的。',
    '说点别的': '同上：换话题。',
    '往下聊': '顺着现在的思路继续讲。',
    '回正题': '扯远了回到本来的话题。',
    '新话题': '开始聊一件新的事。',
    '今天': '当天的日期/安排有关的问法。',
    '昨天': '前一天（记忆里可查）。',
    '明天': '后一天（规划/提醒相关）。',
    '现在几点': '问时间（她不看表也能估）。',
    '刚刚': '刚才发生的事。',
    '刚才': '上一步/上一句的指代。',
    '等会儿': '稍后再说/稍后再做。',
    '一会儿': '短时间后（同「等会儿」）。',
    '心累': '情绪疲惫的自述。',
    '放松一下': '想让气氛轻松些的提议。',
    '开心一点': '希望情绪转好的安慰语。',
    '低落': '情绪低的说法（同「有点低落」）。',
    '平淡': '情绪平稳、没什么起伏。',
    '安心': '被安慰后安心下来的说法。',
    '细节': '一件事的具体部分；回想时先想轮廓再抠细节。',
    '片段': '记忆里不完整的一块。',
    '模糊': '记得不清晰（遗忘过程中的正常状态）。',
    '清晰': '记得很清楚。',
    '记不清': '想不起来了，坦诚说明（不编）。',
    '想起来了': '原本没想起、现在想起来了。',
    '小窗': '页面里的浮层/悬浮窗口。',
    '全屏': '二级页占满屏幕的形态（router 页面）。',
    '上滑': '手势：向上滑动（滚动内容）。',
    '下滑': '手势：向下滑动（滚动/刷新）。',
    '返回': '回到上一页（router.back）。',
    '看看状态': '打开「状态」页。',
    '看看图谱': '打开「神经图谱」页。',
    '这个': '指代当前提到的对象。',
    '那个': '指代之前提到/略远的对象。',
    '这里': '指当前这里。',
    '那里': '指别处。',
    '我们': '她与用户共同的指代。',
    '你们': '指用户一边（多指时用）。',
    // ---- 第九轮扩容（round25）：503 → ~553，连接词/程度词/口语表态/网络用语 ----
    '早上好呀': '早晨问候（更亲昵）。',
    '晚上好呀': '晚上问候（更亲昵）。',
    '可是': '转折：前面说的不成立/有保留。',
    '但是': '转折（同「可是」）。',
    '不过': '转折（较软）。',
    '然而': '转折（书面）。',
    '如果': '假设条件。',
    '假如': '假设（同「如果」）。',
    '比如': '举例说明。',
    '例如': '举例（书面）。',
    '像': '类比/举例（口语）。',
    '好像': '不确定的推测。',
    '也许': '可能（不确定）。',
    '可能': '有概率/不确定。',
    '或许': '也许（书面）。',
    '大概': '大约/很可能。',
    '大约': '接近某个数/时间。',
    '差不多': '相近，差一点。',
    '稍微': '一点点（程度轻）。',
    '有点': '程度轻微。',
    '挺': '比较（程度中上）。',
    '很': '程度高。',
    '非常': '程度很高。',
    '特别': '格外（程度高）。',
    '超级': '程度极高（口语）。',
    '极其': '程度极高（书面）。',
    '十分': '非常（书面）。',
    '相当': '相当程度（中上）。',
    '更加': '比之前更多/更甚。',
    '首先': '列举第一点。',
    '然后': '接着下一步。',
    '接着': '继续下一步。',
    '最后': '末尾/最终。',
    '第一': '列举序数第一项。',
    '第二': '列举序数第二项。',
    '第三': '列举序数第三项。',
    '其次': '接着第一点之后。',
    '此外': '除此之外还有。',
    '另外': '补充另一项。',
    '总之': '总结起来说。',
    '总而言之': '总之（书面强调）。',
    '说白了': '讲得直白些。',
    '其实呢': '道出实情（语气词）。',
    '老实说': '坦率地讲。',
    '讲真': '认真地/说实话（口语）。',
    '认真的': '不是开玩笑。',
    '开玩笑': '只是逗逗你。',
    '笑死': '太好笑了（口语）。',
    '哭了': '感伤/无奈（口语）。',
    'emo': '情绪低落的状态（网络语）。',
    '破防': '情绪绷不住（网络语）。',
    '心态崩了': '情绪失控的夸张说法。',
    '摆烂': '不努力了（网络语）。',
    '躺平': '放弃努力/求稳（网络语）。',
    '卷': '过度竞争（网络语）。',
    '内卷': '无谓的过度竞争（网络语）。',
    '摸鱼': '偷懒（网络语）。',
    '划水': '不出力（网络语）。',
    '知道了': '收到信息（表记下）。',
    '了解': '明白情况。',
    '收到': '已接获（响应）。',
    '明白': '懂了。',
    '懂了': '明白（口语）。',
    '晓得了': '知道了（方言口吻）。',
    '没问题': '可以/能做到。',
    '可以的': '行/还不错。',
    '好嘞': '爽快答应。',
    '来了': '马上到/开始（响应）。',
    '马上': '立刻/很快。',
    '稍等': '请等一下。',
    '等等': '稍候（口语）。',
    '别急': '不要着急。',
    '稳住': '保持冷静。',
    '别慌': '别紧张。',
    '淡定': '冷静不慌。',
    '冷静': '平复情绪。',
    '放松': '舒缓下来（同「放松一下」）。',
    // ---- 第九轮扩容（round20）：439 → 500，礼貌/夸奖/态度/情感表达 ----
    '再说': '晚些时候再谈/再做。',
    '算了': '放弃当前提议，不再强求。',
    '没事': '宽慰对方/表示不介意。',
    '可以': '同意/可行。',
    '不行': '拒绝/不可行。',
    '好的吧': '勉强同意的说法。',
    '行吧': '同「好的吧」，勉强同意。',
    '要不要试试': '提议尝试一下。',
    '可以试试': '同意尝试。',
    '随你': '把决定权交给她/他。',
    '听你的': '按对方说的做。',
    '你决定': '由对方拍板。',
    '你看': '请对方判断。',
    '你说了算': '以对方意见为准。',
    '由你定': '同「你决定」。',
    '都行': '怎么都可以。',
    '都可以': '同「都行」。',
    '无所谓': '不挑，怎么都行。',
    '不客气': '回应道谢。',
    '客气啥': '不用谢的口语说法。',
    '应该的': '做这事是分内/自然的。',
    '你真好': '被夸/被照顾时的回应。',
    '帮大忙了': '很感谢对方的帮助。',
    '谢谢啦': '道谢（轻松语气）。',
    '谢啦': '道谢（更短）。',
    '感谢': '正式道谢。',
    '多谢': '道谢（客气）。',
    '感激': '非常感谢。',
    '爱你': '表达喜爱（口语）。',
    '么么哒': '亲昵的爱的表达（口语）。',
    '亲亲': '亲近的表达（口语）。',
    '想抱抱': '想亲近的请求。',
    '抱抱': '安慰/亲近。',
    '拍拍': '轻轻安慰。',
    '摸摸头': '宠溺/安慰的动作（文字表达）。',
    '给你点赞': '认可/表扬。',
    '点个赞': '表示赞同。',
    '好评': '给正面评价。',
    '满分': '给顶格评价。',
    '六六六': '表示很强（网络口语）。',
    '顶': '支持/顶起（论坛口语）。',
    '赞': '表扬。',
    '棒': '做得好的夸奖。',
    '优秀': '很好的夸奖。',
    '厉害': '很强的夸奖。',
    '强': '能力强的夸奖（口语）。',
    '佩服': '由衷称赞。',
    '期待': '希望某事发生/等待出现。',
    '希望': '想要实现的愿望。',
    '愿望': '心里想达成的事。',
    '梦想': '比较远大的愿望。',
    '动力': '推动自己去做事的劲儿。',
    '干劲': '想认真做事的劲头。',
    '热情': '积极的情绪与投入。',
    '兴趣': '愿意花时间了解/做的事。',
    '爱好': '闲时喜欢做的事。',
    '擅长': '做得好、有经验（如代码/文档）。',
    '特长': '比别人强的能力。',
    '拿手': '很会做的（同「擅长」）。',
    '在行': '懂行、熟悉（同「擅长」）。',
    '靠谱': '可靠、值得信任的评价。',
    '靠谱吗': '询问是否可靠。',
    '信得过': '信任对方。',
    '放心': '让人安心/不用担心。',
    // ---- 第十一轮扩容（round26）：580 → 600+，结束语/关切/语气词 ----
    '罢了': '就这样吧（无奈收尾）。',
    '得了': '行了/够了（口语）。',
    '给力': '很给力、很到位（口语）。',
    '炸裂': '非常震撼（网络语）。',
    '绝了': '太有水平/太极端（网络语）。',
    '没谁了': '没得比（网络语，表极好或无奈）。',
    '太真实了': '说得对/感同身受（网络语）。',
    '人间真实': '太真实了（网络语）。',
    '绷不住了': '忍不住笑/情绪波动（网络语）。',
    '裂开': '心态受冲击（网络语）。',
    '心疼你': '关切对方。',
    '好好休息': '劝对方恢复元气。',
    '多喝热水': '日常关心（调侃向）。',
    '注意身体': '提醒保重。',
    '别熬夜': '劝早睡。',
    '睡吧': '劝去睡。',
    '该睡了': '提醒时间到了。',
    '午安': '中午的问候/道别。',
    '来吧': '开始吧/请讲。',
    '开始吧': '行动指令。',
    '干活了': '开工（口语）。',
    '开工': '开始做事。',
    '下班': '结束工作。',
    '休息一下': '暂停歇歇。',
    '喝口水': '建议休息片刻。',
    '走走': '出去活动下。',
    '出去走走': '外出行走（散心）。',
    '透透气': '去外面换换气。',
    '贴贴': '亲密互动（网络语）。',
    '好梦': '睡前祝福。',
    '晚安啦': '更亲昵的道晚安。',
    '明天见': '约定下次见面（次日）。',
    '回头见': '稍后再见（口语）。',
    '再见啦': '更俏皮的道别。',
    '下次聊': '以后继续聊。',
    '有空聊': '得空再聊。',
    '再联系': '保持后续联系。',
    '回头聊': '一会儿/之后聊。',
    '嗯哼': '应声（表在听）。',
    '啊哈': '恍然大悟/狡黠。',
    '诶呀': '哎呀（惊讶/恍然）。',
    '哇塞': '惊叹（口语）。',
    '哇': '惊叹。',
    '哼': '不以为意/傲娇。',
    '吧': '语气词（建议/商量）。',
    '啦': '语气词（轻松）。',
    '呀': '语气词（惊讶/亲昵）。',
    '嘛': '语气词（撒娇/强调）。',
    '呢': '语气词（追问/软化）。',
    '吗': '疑问语气词。',
    '哟': '语气词（俏皮）。',
  };

  /** 本地词库 JSON 文件（filesDir/lexicon.json），首次使用自动写入预置词条 */
  private static readonly LEXICON_FILE: string = 'lexicon.json'

  private lexicon: Record<string, string> = {}

  private lexiconFile(): string {
    const ctx = Global.getContext().context
    return (ctx ? ctx.filesDir : '/data') + '/' + AgentStore.LEXICON_FILE
  }

  /** 启动/首次使用时装载本地词库；文件不存在则写入预置词条（可扩展为用户词库） */
  ensureLexicon(): void {
    let loaded: Record<string, string> | null = null
    try {
      const raw: string = fs.readTextSync(this.lexiconFile())
      const parsed = JSON.parse(raw) as Record<string, string>
      loaded = parsed && Object.keys(parsed).length > 0 ? parsed : null
    } catch (e) {
      loaded = null
    }
    // 升级语义：本地文件词条数少于新版预置数（例如旧版 32 条 < 新版 77+ 条）时，
    // 用新版预置覆盖并落盘 —— 本地词库以代码内置词表为权威来源，保证反复升级数据量只增不减。
    if (loaded === null || Object.keys(loaded).length < Object.keys(AgentStore.BUILTIN_LEXICON).length) {
      this.lexicon = AgentStore.BUILTIN_LEXICON
      this.saveLexicon()
    } else {
      this.lexicon = loaded
    }
    console.log('[agent-lexicon] 本地词库就绪，词条数=' + this.lexiconCount().toString())
  }

  private saveLexicon(): void {
    const lines: string[] = ['{']
    const keys: string[] = Object.keys(this.lexicon)
    for (let i = 0; i < keys.length; i++) {
      const k = keys[i]
      const comma = i < keys.length - 1 ? ',' : ''
      lines.push(JSON.stringify(k) + ':' + JSON.stringify(this.lexicon[k]) + comma)
    }
    lines.push('}')
    try {
      this.writeTextFile(this.lexiconFile(), lines.join('\n'))
    } catch (e) {
      console.log('写词库失败')
    }
  }

  /** 词条总数 */
  lexiconCount(): number {
    return Object.keys(this.lexicon).length
  }

  /** 按词条名查询；找不到返回空串 */
  lookupLexicon(term: string): string {
    const t = String(term || '').trim()
    if (t.length === 0) {
      return ''
    }
    // 先精确匹配，再包含匹配（词库内任意词条里点名了这个词也算命中）
    const hit = this.lexicon[t]
    if (hit) {
      return hit
    }
    const keys: string[] = Object.keys(this.lexicon)
    for (const k of keys) {
      if (k.indexOf(t) >= 0 || t.indexOf(k) >= 0) {
        return this.lexicon[k]
      }
    }
    return ''
  }

  /** 往本地词库加一条（词条名非空、不与现有重名才加），成功后落盘；返回是否成功 */
  addLexiconTerm(term: string, text: string): boolean {
    const t = String(term || '').trim()
    const d = String(text || '').trim()
    if (t.length === 0 || d.length === 0) {
      return false
    }
    if (this.lexicon[t] !== undefined) {
      return false
    }
    this.lexicon[t] = d
    this.saveLexicon()
    this.touch()
    return true
  }

  /** 删除一个词条（存在才删），成功后落盘；返回是否删掉 */
  removeLexiconTerm(term: string): boolean {
    const t = String(term || '').trim()
    if (t.length === 0 || this.lexicon[t] === undefined) {
      return false
    }
    const next: Record<string, string> = {}
    const keys: string[] = Object.keys(this.lexicon)
    for (const k of keys) {
      if (k !== t) {
        next[k] = this.lexicon[k]
      }
    }
    this.lexicon = next
    this.saveLexicon()
    this.touch()
    return true
  }

  /** 最近 n 个词条名（供弹层展示、点词删除）；记录顺序近似插入序 */
  recentLexiconTerms(n: number): string[] {
    const keys: string[] = Object.keys(this.lexicon)
    const out: string[] = []
    const start: number = Math.max(0, keys.length - n)
    for (let i = start; i < keys.length; i++) {
      out.push(keys[i])
    }
    return out
  }

  /** 词库分类：类别名 + 命中关键词（用于给模型「可查哪些方面」的导航，不暴露具体词条） */
  private static readonly LEXICON_GROUPS: string[][] = [
    ['情绪', '喜|怒|恐|悲|情绪|心境|心情|开心|生气|害怕|难过|愉悦|烦|低落|平和|委屈|紧张|安心|冷静'],
    ['记忆', '记忆|脑区|神经|隧道|遗忘|回想|回忆|巩固|唤醒|海马|颞叶|杏仁核|神经元|情景|习惯'],
    ['睡眠', '睡眠|睡|梦|醒|困|眠|疲惫|回放|清醒|夜|午睡'],
    ['工具', '工具|工作区|workspace|目标|待办|审批|技能|词库|网页|抓取|写入|读取|列出|询问'],
    ['产品', '宥枢|宥枢|ECHO|融合|记忆页|对话|设置|首页|神经图谱|智能体|运行指标|Token|缓存|模型'],
    ['口语', '你好|谢谢|再见|哈哈|嗯|吧|啦|呀|嘛|呢|吗|哟|诶|好吧|算了|可以|不行|当然'],
    ['机制', '机制|巩固|回放|复燃|抑制|情境|共现|捷径|想到嘴边|走神|反刍|预感|阈值|捕获|苏醒|语感|心防|共鸣|拉平|重新'],
    ['开发统计', '接口|Base|Key|超时|重试|端口|代理|指标|速率|缓存命中|调用|平均|中位|标准|样本|趋势|分布|基线|hdc|日志'],
  ]

  /** 词库摘要（给系统提示词引用：总数 + 分类导航，不暴露细节词条） */
  lexiconBrief(): string {
    const total = this.lexiconCount().toString()
    const groupTxt = AgentStore.describeLexiconGroups(this.lexicon)
    return '本地词库 ' + total + ' 条；可查类别：' + groupTxt + '。涉及这些术语时说错意思前先 lexicon 查一下。'
  }

  /** 统计各分类命中数，输出「情绪×9、记忆×14…」（只给类别与数量） */
  private static describeLexiconGroups(lexicon: Record<string, string>): string {
    const keys: string[] = Object.keys(lexicon)
    const parts: string[] = []
    for (const g of AgentStore.LEXICON_GROUPS) {
      const name: string = g[0]
      const pattern: string = g[1]
      let n = 0
      for (const k of keys) {
        const m = new RegExp(pattern).test(k)
        if (m) {
          n += 1
        }
      }
      if (n > 0) {
        parts.push(name + '×' + n.toString())
      }
    }
    return parts.join('、')
  }

  /** 首次使用时建好工作区，放一两份示例文件，让智能体第一次就有东西可读 */
  async ensureWorkspace(): Promise<void> {
    const root = this.workspaceRoot()
    try {
      fs.mkdirSync(root, true)
    } catch (e) {
      console.log('建工作区目录失败')
      return
    }
    const readme = root + '/README.md'
    const tasks = root + '/tasks.md'
    let hasReadme: boolean = true
    try {
      await fs.readText(readme)
    } catch (e) {
      hasReadme = false
    }
    if (!hasReadme) {
      const content = '# 宥枢 · 智能体工作区\n'
        + '\n'
        + '这是「宥枢·智能体」的沙箱工作区，位于 App 自己的数据目录里，与外界隔离。\n'
        + '你可以让智能体在这里列目录、读文件、写文件，一步一步完成目标。\n'
        + '\n'
        + '试试对它说：\n'
        + '- 「把工作区里的文件都列出来」\n'
        + '- 「读 README.md 并总结成三条要点」\n'
        + '- 「在 notes 里新建一篇今天的记录」\n'
      try {
        this.writeTextFile(readme, content)
        this.writeTextFile(tasks, '# 待办草稿\n\n- 列出工作区文件\n- 读 README 并总结\n- 把下一步拆成待办\n')
      } catch (e2) {
        console.log('写示例文件失败')
      }
    }
  }

  /** 相对路径清洗：不允许 .. 逃逸，只允许工作区内的简单相对路径 */
  private cleanRel(rel: string): string {
    let p = String(rel || '')
    p = p.split('\\').join('/')
    while (p.startsWith('/')) {
      p = p.slice(1)
    }
    const parts = p.split('/')
    for (const part of parts) {
      if (part === '..' || part.length === 0) {
        throw new Error('路径不合法：' + (rel || ''))
      }
    }
    if (p.length === 0) {
      throw new Error('要写清相对路径')
    }
    return p
  }

  workspaceList(rel: string): string {
    const root = this.workspaceRoot()
    const dir = rel && rel.trim().length > 0 ? root + '/' + this.cleanRel(rel) : root
    const names: string[] = fs.listFileSync(dir)
    let out = rel && rel.trim().length > 0 ? '目录 ' + rel + '：' : '工作区根目录：'
    for (const n of names) {
      out += '\n- ' + n
    }
    return out
  }

  async workspaceRead(rel: string): Promise<string> {
    const root = this.workspaceRoot()
    const file = root + '/' + this.cleanRel(rel)
    const text: string = await fs.readText(file)
    const cap: number = 8000
    if (text.length > cap) {
      return text.slice(0, cap) + '\n…（内容较长，已截断前 ' + cap.toString() + ' 字）'
    }
    return text
  }

  async workspaceWrite(rel: string, content: string): Promise<string> {
    const root = this.workspaceRoot()
    const file = root + '/' + this.cleanRel(rel)
    const dirPart = file.substring(0, file.lastIndexOf('/'))
    try {
      fs.mkdirSync(dirPart, true)
    } catch (e) {
      // 目录已存在或失败：继续尝试写
    }
    this.writeTextFile(file, content)
    return '已写入 ' + rel + '（' + content.length.toString() + ' 字符）'
  }

  // ---------------- 会话消息与日志 ----------------

  addMessage(msg: AgentMessage): AgentMessage {
    this.messages.push(msg)
    this.appendLog(msg)
    this.touch()
    return msg
  }

  addToolMessage(call: AgentToolCall): AgentMessage {
    const msg = new AgentMessage(this.nextId(), 'tool', '')
    msg.toolCall = call
    this.messages.push(msg)
    this.appendLog(msg)
    this.touch()
    return msg
  }

  finishTool(msg: AgentMessage, result: string): void {
    msg.toolResult = result
    this.appendLog(new AgentMessage(msg.id, 'tool', result))
    this.touch()
  }

  clearSession(): void {
    this.messages = []
    this.touch()
  }

  private sessionFile(): string {
    const ctx = Global.getContext().context
    return (ctx ? ctx.filesDir : '/data') + '/' + AgentStore.SESSION_FILE
  }

  private appendLog(msg: AgentMessage): void {
    this.logLines.push(JSON.stringify(msg))
    if (this.logLines.length > AgentStore.MAX_LOG) {
      this.logLines = this.logLines.slice(this.logLines.length - AgentStore.MAX_LOG)
    }
    try {
      this.writeTextFile(this.sessionFile(), this.logLines.join('\n'))
    } catch (e) {
      console.log('写会话日志失败')
    }
  }

  /** 启动时恢复上一次会话（最多最近 60 条），不自动恢复运行中的状态 */
  async loadSession(): Promise<void> {
    if (this.messages.length > 0) {
      return
    }
    try {
      const raw: string = await fs.readText(this.sessionFile())
      const lines = raw.split('\n')
      const start = lines.length > 60 ? lines.length - 60 : 0
      for (let i = start; i < lines.length; i++) {
        const line = lines[i]
        if (!line || line.trim().length === 0) {
          continue
        }
        try {
          const obj = JSON.parse(line) as Record<string, Object>
          const msg = new AgentMessage(
            this.nextId(),
            obj['role'] as string,
            obj['content'] as string,
            obj['isError'] === true
          )
          msg.toolResult = obj['toolResult'] as string
          this.messages.push(msg)
        } catch (e) {
          // 单条损坏就跳过
        }
      }
    } catch (e) {
      // 首次运行还没有日志文件：正常
    }
    this.touch()
  }

  // ---------------- 运行指标（真实采集） ----------------

  /** 记录一步模型调用的真实指标（由 AgentLoop 每次 callModel 后写入） */
  addMetric(m: AgentMetric): void {
    this.metrics.push(m)
    if (this.metrics.length > 200) {
      this.metrics = this.metrics.slice(this.metrics.length - 200)
    }
    this.touch()
  }

  /** 新一轮开始前清空指标 */
  clearMetrics(): void {
    this.metrics = []
    this.touch()
  }

  /** 汇总当前一轮的指标（Token 速率 / 缓存命中率等，供大屏与复盘） */
  summary(): AgentRunSummary {
    const s = new AgentRunSummary()
    s.calls = this.metrics.length
    let totalMs: number = 0
    let totalTokens: number = 0
    let hit: number = 0
    let miss: number = 0
    for (const m of this.metrics) {
      totalMs += m.elapsedMs
      totalTokens += m.promptTokens + m.completionTokens
      hit += m.cacheHitTokens
      miss += m.cacheMissTokens
    }
    s.totalMs = totalMs
    s.totalTokens = totalTokens
    const hm = hit + miss
    s.cacheHitRate = hm > 0 ? hit / hm : -1
    s.avgRate = totalMs > 0 ? totalTokens / (totalMs / 1000) : 0
    return s
  }

  /** 把当前一轮汇总指标追加进 metrics.jsonl（供复盘/大屏读取，封顶 200 行） */
  persistMetricsRun(): void {
    if (this.metrics.length === 0) {
      return
    }
    const s = this.summary()
    const line = JSON.stringify({
      at: Date.now(),
      model: this.runState.model,
      calls: s.calls,
      totalMs: s.totalMs,
      totalTokens: s.totalTokens,
      cacheHitRate: s.cacheHitRate,
      avgRate: s.avgRate,
    })
    this.metricsLog.push(line)
    if (this.metricsLog.length > 200) {
      this.metricsLog = this.metricsLog.slice(this.metricsLog.length - 200)
    }
    try {
      const ctx = Global.getContext().context
      const file = (ctx ? ctx.filesDir : '/data') + '/' + AgentStore.METRICS_FILE
      this.writeTextFile(file, this.metricsLog.join('\n'))
      console.log('[agent-metrics] 指标落盘 ok，历史 ' + this.metricsLog.length.toString() + ' 行，本轮 ' + s.totalTokens.toString() + ' tok')
    } catch (e) {
      console.log('写指标日志失败')
    }
  }

  /** 生成一轮指标的一句话摘要（供融合链路共同记忆 / ECHO / 大屏展示，不放大屏内部细节） */
  metricsSummaryText(): string {
    const s = this.summary()
    const hitPct: string = s.cacheHitRate < 0 ? '—' : (s.cacheHitRate * 100).toFixed(0) + '%'
    return '智能体本轮：' + s.calls.toString() + ' 次调用 · '
      + s.totalTokens.toString() + ' tok · '
      + s.avgRate.toFixed(1) + ' tok/s · 缓存命中 ' + hitPct
  }

  /** 启动时把历史指标文件读回内存（供 App 内统计视图，重启不丢） */
  loadMetricsHistory(): void {
    try {
      const ctx = Global.getContext().context
      const file = (ctx ? ctx.filesDir : '/data') + '/' + AgentStore.METRICS_FILE
      const raw: string = fs.readTextSync(file)
      const lines = raw.split('\n')
      const kept: string[] = []
      for (const l of lines) {
        const t = String(l || '').trim()
        if (t.length > 0) {
          kept.push(t)
        }
      }
      this.metricsLog = kept
    } catch (e) {
      this.metricsLog = []
    }
  }

  /** 历史统计：累计轮数 / 平均每轮 token / 平均速率 tok/s（来自落盘的指标行） */
  historyStats(): string {
    const n = this.metricsLog.length
    if (n === 0) {
      return '还没有历史运行记录'
    }
    let totalTok: number = 0
    let totalRate: number = 0
    for (const line of this.metricsLog) {
      try {
        const o = JSON.parse(line) as Record<string, Object>
        totalTok += Number(o['totalTokens'] || 0)
        totalRate += Number(o['avgRate'] || 0)
      } catch (e) {
        // 坏行跳过
      }
    }
    const avgTok = Math.round(totalTok / n)
    const avgRate = totalRate / n
    return '累计 ' + n.toString() + ' 轮 · 平均 ' + avgTok.toString() + ' tok/轮 · 平均 '
      + avgRate.toFixed(1) + ' tok/s'
  }

  /** 历史每轮平均速率序列（tok/s，按落盘顺序），供 App 内速率分布小图使用 */
  historyRates(): number[] {
    const out: number[] = []
    for (const line of this.metricsLog) {
      try {
        const o = JSON.parse(line) as Record<string, Object>
        const r = Number(o['avgRate'] || 0)
        out.push(r)
      } catch (e) {
        // 坏行跳过
      }
    }
    return out
  }

  // ---------------- 审批队列 ----------------

  /** 危险工具先挂起等待用户批准；返回的 Promise 在用户在界面上点了之后才 resolve */
  requestApproval(msg: AgentMessage): Promise<boolean> {
    msg.waitingApproval = true
    msg.approved = false
    this.pending = msg
    this.touch()
    return new Promise<boolean>((resolve: (ok: boolean) => void) => {
      this.approvalResolver = resolve
    })
  }

  resolveApproval(ok: boolean): void {
    const p = this.pending
    const r = this.approvalResolver
    this.pending = null
    this.approvalResolver = null
    if (p) {
      p.waitingApproval = false
      p.approved = ok
    }
    if (r) {
      r(ok)
    }
    this.touch()
  }
}