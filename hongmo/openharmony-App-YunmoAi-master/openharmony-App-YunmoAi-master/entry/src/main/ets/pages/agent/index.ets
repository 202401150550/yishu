/**
 * 智能体控制台 —— 类 Claude Code / Codex / DSH 的界面形态：
 *   目标卡 + 待办卡 + 会话/工具轨迹 + 审批按钮 + 模型配置。
 *
 * 设计沿用宥枢 Apple 风：白底、大标题、浅灰块、单一品牌色、胶囊按钮。
 */
import { AgentStore } from '../../store/AgentStore'
import { AgentLoop } from '../../core/agent/AgentLoop'
import { AppTheme } from '../../common/theme/AppTheme'
import { AgentMessage, AgentMetric } from '../../core/model/AgentModels'

/** 把毫秒时间戳格式化成 HH:mm */
function timeLabel(at: number): string {
  if (at <= 0) {
    return ''
  }
  const d: Date = new Date(at)
  const h: number = d.getHours()
  const m: number = d.getMinutes()
  const hh: string = h < 10 ? '0' + h.toString() : h.toString()
  const mm: string = m < 10 ? '0' + m.toString() : m.toString()
  return hh + ':' + mm
}

function toolLabel(msg: AgentMessage): string {
  if (msg.toolCall === null) {
    return ''
  }
  return msg.toolCall.name
}

function toolBrief(msg: AgentMessage): string {
  if (msg.toolCall === null) {
    return ''
  }
  // 把工具参数里最要紧的部分揉成一行（截断展示）
  try {
    const args = JSON.parse(msg.toolCall.argumentsJson) as Record<string, Object>
    const name = msg.toolCall.name
    let brief = ''
    if (name === 'workspace_write' || name === 'workspace_read' || name === 'workspace_list') {
      brief = args['path'] as string
    } else if (name === 'goal_set') {
      brief = args['title'] as string
    } else if (name === 'todo_add' || name === 'todo_remove') {
      brief = args['item'] as string
    } else if (name === 'web_fetch' || name === 'ask_user') {
      brief = args['url'] as string ?? args['question'] as string
    }
    if (brief && brief.length > 0) {
      return brief
    }
  } catch (e) {
    // 参数解析失败就只显示工具名
  }
  return ''
}

@Component
export struct AgentComponent {
  @State store: AgentStore = new AgentStore()
  @State tick: number = 0
  @State prompt: string = ''
  @State showConfig: boolean = false
  @State cfgBase: string = ''
  @State cfgKey: string = ''
  @State cfgModel: string = ''
  @State goalDraft: string = ''
  @State editingGoal: boolean = false
  @State todoDraft: string = ''
  @State showLexicon: boolean = false
  @State lexTerm: string = ''
  @State lexDef: string = ''
  @State lexMsg: string = ''
  private loop: AgentLoop = new AgentLoop()

  aboutToAppear() {
    this.store.setDirty(() => {
      this.tick += 1
    })
    this.loop.attach(this.store)
    this.store.ensureWorkspace()
    this.store.ensureLexicon()
    this.store.loadMetricsHistory()
    this.store.refreshRunState()
    this.store.loadSession()
  }

  private openConfig() {
    this.cfgBase = this.store.getBaseUrl()
    this.cfgKey = this.store.getApiKey()
    this.cfgModel = this.store.getModel()
    this.showConfig = true
  }

  private saveConfig() {
    this.store.saveConfig(this.cfgBase, this.cfgKey, this.cfgModel)
    this.showConfig = false
  }

  /** 打开词库弹层（词条数实时显示） */
  private openLexicon() {
    this.lexTerm = ''
    this.lexDef = ''
    this.lexMsg = ''
    this.showLexicon = true
  }

  /** 加词：成功/失败都给出反馈文案 */
  private addLexiconTerm() {
    const ok: boolean = this.store.addLexiconTerm(this.lexTerm, this.lexDef)
    if (ok) {
      this.lexMsg = '已加入词库（当前 ' + this.store.lexiconCount().toString() + ' 条）'
      this.lexTerm = ''
      this.lexDef = ''
    } else {
      this.lexMsg = this.lexTerm.trim().length === 0 || this.lexDef.trim().length === 0
        ? '词条与解释都要填'
        : '词条已存在，请换个词'
    }
  }

  private saveGoal() {
    this.store.setGoal(this.goalDraft)
    this.editingGoal = false
  }

  private addTodo() {
    this.store.addTodo(this.todoDraft)
    this.todoDraft = ''
  }

  private run() {
    if (this.store.runState.running) {
      return
    }
    const p = this.prompt
    this.prompt = ''
    this.loop.run(p)
  }

  @Builder
  statusPill() {
    Row() {
      Circle()
        .width(6)
        .height(6)
        .fill(this.store.runState.configured ? AppTheme.SUCCESS : AppTheme.WARN)
      Text(this.store.runState.configured
        ? '在线 · ' + this.store.runState.model
        : '未配置模型')
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.store.runState.configured ? AppTheme.SUCCESS : AppTheme.WARN)
        .margin({ left: 7 })
    }
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor(this.store.runState.configured ? AppTheme.SUCCESS_SOFT : AppTheme.FILL)
    .borderRadius(AppTheme.RADIUS_PILL)
    .onClick(() => {
      this.openConfig()
    })
  }

  @Builder
  sectionHeader(title: string, desc: string) {
    Column() {
      Text(title)
        .fontSize(AppTheme.FS_SECTION)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.TEXT)
        .width('100%')
      Text(desc)
        .fontSize(AppTheme.FS_CAPTION)
        .fontColor(AppTheme.TEXT_WEAK)
        .width('100%')
        .margin({ top: 5 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .margin({ top: AppTheme.GAP_SECTION, bottom: 12 })
  }

  @Builder
  goalCard() {
    Column() {
      Row() {
        Text('当前目标')
          .fontSize(AppTheme.FS_CAPTION)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppTheme.TEXT_SUB)
          .layoutWeight(1)
        Text(this.editingGoal ? '完成' : '改目标')
          .fontSize(AppTheme.FS_CAPTION)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppTheme.ACCENT)
          .onClick(() => {
            if (!this.editingGoal) {
              this.goalDraft = this.store.getGoal()
            } else {
              this.saveGoal()
            }
            this.editingGoal = !this.editingGoal
          })
      }
      .width('100%')

      if (this.editingGoal) {
        TextInput({ text: this.goalDraft, placeholder: '例如：把工作区 README 整理成 3 条要点' })
          .width('100%')
          .height(44)
          .fontSize(AppTheme.FS_BODY)
          .fontColor(AppTheme.TEXT)
          .placeholderColor(AppTheme.TEXT_WEAK)
          .backgroundColor(AppTheme.FILL)
          .borderRadius(AppTheme.RADIUS_SMALL)
          .padding({ left: 14, right: 14 })
          .margin({ top: 12 })
          .onChange((v: string) => {
            this.goalDraft = v
          })
          .onSubmit(() => {
            this.saveGoal()
            this.editingGoal = false
          })
      } else {
        Text(this.store.getGoal().length > 0
          ? this.store.getGoal()
          : '还没有目标。直接对它说想完成什么，或点右上「改目标」写一句。')
          .fontSize(AppTheme.FS_BODY)
          .fontColor(this.store.getGoal().length > 0 ? AppTheme.TEXT : AppTheme.TEXT_WEAK)
          .lineHeight(23)
          .width('100%')
          .margin({ top: 10 })
      }
    }
    .width('100%')
    .padding(AppTheme.PAD_CARD)
    .backgroundColor(AppTheme.BG_SOFT)
    .borderRadius(AppTheme.RADIUS)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  todoCard() {
    Column() {
      Row() {
        Text('待办')
          .fontSize(AppTheme.FS_CAPTION)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppTheme.TEXT_SUB)
          .layoutWeight(1)
        Text('点词条删除')
          .fontSize(11)
          .fontColor(AppTheme.TEXT_WEAK)
      }
      .width('100%')

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.store.getTodos(), (t: string) => {
          Text(t)
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT)
            .padding({ left: 12, right: 12, top: 7, bottom: 7 })
            .backgroundColor(AppTheme.ACCENT_SOFT)
            .borderRadius(AppTheme.RADIUS_PILL)
            .margin({ right: 8, top: 10 })
            .onClick(() => {
              this.store.removeTodo(t)
            })
        }, (t: string) => t)
      }
      .width('100%')
      .margin({ top: 4 })

      Row() {
        TextInput({ text: this.todoDraft, placeholder: '加一条待办…' })
          .layoutWeight(1)
          .height(44)
          .fontSize(AppTheme.FS_BODY)
          .fontColor(AppTheme.TEXT)
          .placeholderColor(AppTheme.TEXT_WEAK)
          .backgroundColor(AppTheme.FILL)
          .borderRadius(22)
          .padding({ left: 14, right: 14 })
          .onChange((v: string) => {
            this.todoDraft = v
          })
          .onSubmit(() => {
            this.addTodo()
          })
        Button() {
          Text('＋')
            .fontSize(20)
            .fontColor(AppTheme.TEXT_ON_ACCENT)
        }
        .width(44)
        .height(44)
        .backgroundColor(AppTheme.ACCENT)
        .borderRadius(22)
        .margin({ left: 10 })
        .onClick(() => {
          this.addTodo()
        })
      }
      .width('100%')
      .margin({ top: 14 })
    }
    .width('100%')
    .padding(AppTheme.PAD_CARD)
    .backgroundColor(AppTheme.SURFACE)
    .borderRadius(AppTheme.RADIUS)
    .border({ width: 0.5, color: AppTheme.LINE })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  userBubble(msg: AgentMessage) {
    Row() {
      Blank()
      Text(msg.content)
        .fontSize(AppTheme.FS_BODY)
        .fontColor(AppTheme.TEXT_ON_ACCENT)
        .lineHeight(23)
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .backgroundColor(AppTheme.ACCENT)
        .borderRadius(18)
        .constraintSize({ maxWidth: '82%' })
    }
    .width('100%')
    .margin({ top: 10 })
  }

  @Builder
  assistantBubble(msg: AgentMessage) {
    Row() {
      Text(msg.content)
        .fontSize(AppTheme.FS_BODY)
        .fontColor(msg.isError ? AppTheme.WARN : AppTheme.TEXT)
        .lineHeight(23)
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .backgroundColor(AppTheme.FILL)
        .borderRadius(18)
        .constraintSize({ maxWidth: '86%' })
      Blank()
    }
    .width('100%')
    .margin({ top: 10 })
  }

  @Builder
  toolRow(msg: AgentMessage) {
    Column() {
      Row() {
        Text('⚙ ' + toolLabel(msg))
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(toolLabel(msg) === 'ask_user' ? AppTheme.ACCENT : AppTheme.TEXT_SUB)
        Blank()
        if (msg.waitingApproval) {
          Text('等待你确认')
            .fontSize(12)
            .fontColor(AppTheme.WARN)
        } else {
          Text(msg.approved ? '已执行' : '已拒绝')
            .fontSize(12)
            .fontColor(msg.approved ? AppTheme.SUCCESS : AppTheme.TEXT_WEAK)
        }
      }
      .width('100%')

      Text(toolBrief(msg).length > 0 ? toolBrief(msg) : '（参数为空）')
        .fontSize(AppTheme.FS_CAPTION)
        .fontColor(AppTheme.TEXT)
        .lineHeight(19)
        .width('100%')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 6 })

      if (msg.waitingApproval) {
        Row() {
          Button() {
            Text(toolLabel(msg) === 'ask_user' ? '同意 · 继续' : '允许')
              .fontSize(AppTheme.FS_CAPTION)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppTheme.TEXT_ON_ACCENT)
          }
          .height(34)
          .backgroundColor(AppTheme.ACCENT)
          .borderRadius(17)
          .onClick(() => {
            this.store.resolveApproval(true)
          })
          Button() {
            Text('拒绝')
              .fontSize(AppTheme.FS_CAPTION)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppTheme.TEXT_SUB)
          }
          .height(34)
          .backgroundColor(AppTheme.FILL)
          .borderRadius(17)
          .margin({ left: 10 })
          .onClick(() => {
            this.store.resolveApproval(false)
          })
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .margin({ top: 10 })
      } else if (msg.toolResult.length > 0) {
        Text(msg.toolResult.length > 90
          ? msg.toolResult.slice(0, 90) + '…'
          : msg.toolResult)
          .fontSize(12)
          .fontColor(AppTheme.TEXT_WEAK)
          .lineHeight(18)
          .width('100%')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 6 })
      }
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 11, bottom: 11 })
    .backgroundColor(AppTheme.BG_SOFT)
    .borderRadius(AppTheme.RADIUS_SMALL)
    .margin({ top: 10 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  configPanel() {
    Column() {
      Text('模型配置')
        .fontSize(AppTheme.FS_SECTION)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.TEXT)
        .width('100%')
      Text('支持任意 OpenAI 兼容的函数调用端点（DeepSeek / 通义 / Kimi / Ollama…）。')
        .fontSize(AppTheme.FS_CAPTION)
        .fontColor(AppTheme.TEXT_WEAK)
        .lineHeight(19)
        .width('100%')
        .margin({ top: 6 })

      TextInput({ text: this.cfgBase, placeholder: 'Base URL，如 https://api.deepseek.com' })
        .width('100%')
        .height(46)
        .fontSize(AppTheme.FS_BODY)
        .fontColor(AppTheme.TEXT)
        .placeholderColor(AppTheme.TEXT_WEAK)
        .backgroundColor(AppTheme.FILL)
        .borderRadius(AppTheme.RADIUS_SMALL)
        .padding({ left: 14, right: 14 })
        .margin({ top: 16 })
        .onChange((v: string) => {
          this.cfgBase = v
        })

      TextInput({ text: this.cfgKey, placeholder: 'API Key' })
        .type(InputType.Password)
        .width('100%')
        .height(46)
        .fontSize(AppTheme.FS_BODY)
        .fontColor(AppTheme.TEXT)
        .placeholderColor(AppTheme.TEXT_WEAK)
        .backgroundColor(AppTheme.FILL)
        .borderRadius(AppTheme.RADIUS_SMALL)
        .padding({ left: 14, right: 14 })
        .margin({ top: 10 })
        .onChange((v: string) => {
          this.cfgKey = v
        })

      TextInput({ text: this.cfgModel, placeholder: '模型名，如 deepseek-chat' })
        .width('100%')
        .height(46)
        .fontSize(AppTheme.FS_BODY)
        .fontColor(AppTheme.TEXT)
        .placeholderColor(AppTheme.TEXT_WEAK)
        .backgroundColor(AppTheme.FILL)
        .borderRadius(AppTheme.RADIUS_SMALL)
        .padding({ left: 14, right: 14 })
        .margin({ top: 10 })
        .onChange((v: string) => {
          this.cfgModel = v
        })

      Row() {
        Button() {
          Text('保存')
            .fontSize(AppTheme.FS_BODY)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppTheme.TEXT_ON_ACCENT)
        }
        .layoutWeight(1)
        .height(48)
        .backgroundColor(AppTheme.ACCENT)
        .borderRadius(24)
        .onClick(() => {
          this.saveConfig()
        })
        Button() {
          Text('取消')
            .fontSize(AppTheme.FS_BODY)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppTheme.TEXT_SUB)
        }
        .layoutWeight(1)
        .height(48)
        .backgroundColor(AppTheme.FILL)
        .borderRadius(24)
        .margin({ left: 12 })
        .onClick(() => {
          this.showConfig = false
        })
      }
      .width('100%')
      .margin({ top: 22 })
    }
    .width('92%')
    .padding(24)
    .backgroundColor(AppTheme.SURFACE)
    .borderRadius(AppTheme.RADIUS)
    .border({ width: 0.5, color: AppTheme.LINE })
  }

  private runMetrics(): string {
    const s = this.store.summary()
    const hitPct: string = s.cacheHitRate < 0 ? '—' : (s.cacheHitRate * 100).toFixed(0) + '%'
    return '本轮 ' + s.calls.toString() + ' 次调用 · ' + s.totalTokens.toString() + ' tok'
      + ' · ' + s.avgRate.toFixed(1) + ' tok/s · 缓存命中 ' + hitPct
  }

  /** 每步 token 柱高（vp）：按 token 量线性映射、封顶 64，做小图表 */
  private metricBarHeight(tokens: number): number {
    const h = tokens / 50
    if (h <= 4) {
      return 4
    }
    if (h > 64) {
      return 64
    }
    return h
  }

  /** 按工具类型取柱色：蓝色=工作区，绿色=目标/待办，橙色=抓网页，紫色=技能/词库，粉红=问用户，灰=直接回复 */
  private toolColor(toolName: string): string {
    if (toolName.startsWith('workspace')) {
      return AppTheme.ACCENT
    }
    if (toolName.startsWith('goal') || toolName.startsWith('todo')) {
      return AppTheme.SUCCESS
    }
    if (toolName.startsWith('web')) {
      return AppTheme.WARN
    }
    if (toolName.startsWith('skill') || toolName.startsWith('lexicon')) {
      return '#FF7A6FD7'
    }
    if (toolName.startsWith('ask')) {
      return '#FFD66BA0'
    }
    return AppTheme.IDLE
  }

  /** 柱下标：工具名（截断为短名）或步号 */
  private barLabel(m: AgentMetric): string {
    if (m.toolName === 'final' || m.toolName.length === 0) {
      return m.step.toString()
    }
    const short = m.toolName.replace('workspace_', 'ws.').replace('goal_', 'g.').replace('todo_', 't.')
    if (short.length > 8) {
      return short.slice(0, 8)
    }
    return short
  }

  /** 历史速率柱高（vp）：按 tok/s 线性映射、封顶 56 */
  private rateBarHeight(rate: number): number {
    const h = rate / 22
    if (h <= 5) {
      return 5
    }
    if (h > 56) {
      return 56
    }
    return h
  }

  /** 历史每轮平均速率分布小图（纯 ArkUI，数据来自 agent-metrics.jsonl） */
  @Builder
  historyRateChart() {
    Column() {
      Row() {
        Text('历史速率分布')
          .fontSize(11)
          .fontColor(AppTheme.TEXT_WEAK)
          .layoutWeight(1)
        Text('每轮 tok/s')
          .fontSize(11)
          .fontColor(AppTheme.TEXT_WEAK)
      }
      .width('100%')

      Row() {
        ForEach(this.store.historyRates(), (rate: number, idx: number) => {
          Column() {
            Text(rate.toFixed(0))
              .fontSize(9)
              .fontColor(AppTheme.TEXT_SUB)
              .maxLines(1)
            Blank()
            Column()
              .width(16)
              .height(this.rateBarHeight(rate))
              .backgroundColor(AppTheme.SUCCESS)
              .borderRadius(4)
            Text('R' + (idx + 1).toString())
              .fontSize(9)
              .fontColor(AppTheme.TEXT_WEAK)
              .margin({ top: 3 })
          }
          .layoutWeight(1)
          .height(80)
          .alignItems(HorizontalAlign.Center)
        }, (rate: number, idx: number) => idx.toString())
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)
      .margin({ top: 8 })
    }
    .width('100%')
    .padding(12)
    .backgroundColor(AppTheme.BG_SOFT)
    .borderRadius(AppTheme.RADIUS_SMALL)
    .margin({ top: 2, bottom: 8 })
    .alignItems(HorizontalAlign.Start)
  }

  /** 每步 token 柱状小图（真实采集 metrics 驱动，纯 ArkUI 布局，无第三方图表） */
  @Builder
  metricsChart() {
    Column() {
      Row() {
        Text('每步 token 消耗')
          .fontSize(11)
          .fontColor(AppTheme.TEXT_WEAK)
          .layoutWeight(1)
        Text('步号 · tok')
          .fontSize(11)
          .fontColor(AppTheme.TEXT_WEAK)
      }
      .width('100%')

      Row() {
        ForEach(this.store.metrics, (m: AgentMetric) => {
          Column() {
            Text((m.promptTokens + m.completionTokens).toString())
              .fontSize(10)
              .fontColor(AppTheme.TEXT_SUB)
              .maxLines(1)
            Blank()
            Column()
              .width(18)
              .height(this.metricBarHeight(m.promptTokens + m.completionTokens))
              .backgroundColor(this.toolColor(m.toolName))
              .borderRadius(4)
            Text(this.barLabel(m))
              .fontSize(9)
              .fontColor(AppTheme.TEXT_WEAK)
              .maxLines(1)
              .margin({ top: 4 })
          }
          .layoutWeight(1)
          .height(96)
          .alignItems(HorizontalAlign.Center)
        }, (m: AgentMetric) => m.at.toString() + '_' + m.step.toString())
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)
      .margin({ top: 10 })
    }
    .width('100%')
    .padding(12)
    .backgroundColor(AppTheme.BG_SOFT)
    .borderRadius(AppTheme.RADIUS_SMALL)
    .margin({ top: 2, bottom: 8 })
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column() {
        // ---- 固定头部 ----
        Row() {
          Text('智能体')
            .fontSize(AppTheme.FS_TITLE + 4)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.TEXT)
            .layoutWeight(1)
          this.statusPill()
          Text('词库 ' + this.store.lexiconCount().toString())
            .fontSize(AppTheme.FS_CAPTION)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppTheme.ACCENT)
            .margin({ left: 10 })
            .onClick(() => {
              this.openLexicon()
            })
          Text('配置')
            .fontSize(AppTheme.FS_CAPTION)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppTheme.ACCENT)
            .margin({ left: 14 })
            .onClick(() => {
              this.openConfig()
            })
        }
        .width('100%')
        .padding({
          left: AppTheme.PAD_PAGE,
          right: AppTheme.PAD_PAGE,
          top: AppTheme.PAD_TOP,
          bottom: 8
        })

        Scroll() {
          Column() {
            // ---- 助手说明 ----
            Text('给它一个目标，它自己拆步骤、用工具，一步一步做。')
              .fontSize(AppTheme.FS_CAPTION)
              .fontColor(AppTheme.TEXT_WEAK)
              .lineHeight(20)
              .width('100%')

            // ---- 目标卡 ----
            this.goalCard()

            // ---- 待办卡 ----
            this.todoCard()

            // ---- 会话 / 工具轨迹 ----
            this.sectionHeader('这次的任务', '它每一步做了什么，都会记在这里')

            // ---- 运行指标（真实采集自模型 usage）----
            if (this.store.metrics.length > 0) {
              Text(this.runMetrics())
                .fontSize(12)
                .fontColor(AppTheme.TEXT_WEAK)
                .lineHeight(18)
                .width('100%')
                .margin({ top: 2, bottom: 6 })
              // 每步 token 柱状小图（真实 metrics 驱动）
              if (this.store.metrics.length > 1) {
                this.metricsChart()
              }
            }
            // ---- 历史统计（来自落盘的 agent-metrics.jsonl，重启不丢）----
            if (this.store.metricsLog.length > 0) {
              Text(this.store.historyStats())
                .fontSize(11)
                .fontColor(AppTheme.TEXT_WEAK)
                .lineHeight(18)
                .width('100%')
                .margin({ top: 0, bottom: 6 })
              // 历史速率分布小图
              this.historyRateChart()
            }

            if (this.store.messages.length === 0) {
              Text('还没有对话。在下面输入一句话试试，例如：'
                + '「把工作区里的文件都列出来，读 README 并总结成三点」')
                .fontSize(AppTheme.FS_CAPTION)
                .fontColor(AppTheme.TEXT_WEAK)
                .lineHeight(21)
                .width('100%')
                .margin({ top: 8 })
            } else {
              ForEach(this.store.messages, (msg: AgentMessage) => {
                if (msg.role === 'user') {
                  this.userBubble(msg)
                } else if (msg.role === 'assistant') {
                  this.assistantBubble(msg)
                } else {
                  this.toolRow(msg)
                }
              }, (msg: AgentMessage) => msg.id)
            }

            if (this.store.runState.running) {
              Text('正在想，第 ' + this.store.runState.steps.toString()
                + ' / ' + this.store.runState.maxSteps.toString() + ' 步…')
                .fontSize(AppTheme.FS_CAPTION)
                .fontColor(AppTheme.TEXT_WEAK)
                .margin({ top: 12 })
            }

            Blank()
              .height(28)
          }
          .width('100%')
          .padding({ left: AppTheme.PAD_PAGE, right: AppTheme.PAD_PAGE })
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
        .width('100%')

        // ---- 底部输入 ----
        Row() {
          TextInput({ text: this.prompt, placeholder: '给它一个目标或一句话…' })
            .layoutWeight(1)
            .height(48)
            .fontSize(AppTheme.FS_BODY)
            .fontColor(AppTheme.TEXT)
            .placeholderColor(AppTheme.TEXT_WEAK)
            .backgroundColor(AppTheme.FILL)
            .borderRadius(24)
            .padding({ left: 18, right: 18 })
            .onChange((v: string) => {
              this.prompt = v
            })
            .onSubmit(() => {
              this.run()
            })

          Button() {
            Text(this.store.runState.running ? '·' : '↑')
              .fontSize(22)
              .fontColor(AppTheme.TEXT_ON_ACCENT)
          }
          .width(48)
          .height(48)
          .backgroundColor(AppTheme.ACCENT)
          .borderRadius(24)
          .margin({ left: 10 })
          .enabled(!this.store.runState.running)
          .onClick(() => {
            this.run()
          })
        }
        .width('100%')
        .padding({
          left: AppTheme.PAD_PAGE,
          right: AppTheme.PAD_PAGE,
          top: 12,
          bottom: 24
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppTheme.BG)

      // ---- 配置遮罩层（点遮罩不关闭，避免误触；用「取消 / 保存」按钮） ----
      if (this.showConfig) {
        Column() {
          Blank()
          this.configPanel()
          Blank()
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#66000000')
      }

      // ---- 词库遮罩层：查看词条数 + 加新词（本地数据库随用随长） ----
      if (this.showLexicon) {
        Column() {
          Blank()
          Column() {
            Row() {
              Text('本地业务词库')
                .fontSize(AppTheme.FS_TITLE)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.TEXT)
                .layoutWeight(1)
              Text('关闭')
                .fontSize(14)
                .fontColor(AppTheme.ACCENT)
                .onClick(() => {
                  this.showLexicon = false
                })
            }
            .width('100%')

            Text('当前 ' + this.store.lexiconCount().toString()
              + ' 条 · 智能体会用 lexicon 工具查这里的词，用对词表达')
              .fontSize(AppTheme.FS_CAPTION)
              .fontColor(AppTheme.TEXT_WEAK)
              .lineHeight(20)
              .width('100%')
              .margin({ top: 8, bottom: 20 })

            TextInput({ placeholder: '新词条，如：短视频脚本', text: this.lexTerm })
              .fontSize(14)
              .height(46)
              .backgroundColor(AppTheme.FILL)
              .borderRadius(AppTheme.RADIUS_SMALL)
              .margin({ bottom: 12 })
              .onChange((v: string) => {
                this.lexTerm = v
              })

            TextInput({ placeholder: '解释（一句话说清它是什么）', text: this.lexDef })
              .fontSize(14)
              .height(46)
              .backgroundColor(AppTheme.FILL)
              .borderRadius(AppTheme.RADIUS_SMALL)
              .margin({ bottom: 12 })
              .onChange((v: string) => {
                this.lexDef = v
              })

            Row() {
              Text(this.lexMsg.length > 0 ? this.lexMsg : ' ')
                .fontSize(12)
                .fontColor(this.lexMsg.indexOf('已加入') === 0 ? AppTheme.SUCCESS : AppTheme.WARN)
                .layoutWeight(1)
              Text('加入词库')
                .fontSize(14)
                .fontColor('#FFFFFFFF')
                .padding({ left: 20, right: 20, top: 9, bottom: 9 })
                .backgroundColor(AppTheme.ACCENT)
                .borderRadius(AppTheme.RADIUS_PILL)
                .onClick(() => {
                  this.addLexiconTerm()
                })
            }
            .width('100%')
            .margin({ top: 16 })

            // ---- 最近词条：显示词义，点一下删除（本地词库随用随长，也能整理） ----
            Text('最近词条（点可删除）')
              .fontSize(12)
              .fontColor(AppTheme.TEXT_WEAK)
              .width('100%')
              .margin({ top: 18, bottom: 8 })
            Column() {
              ForEach(this.store.recentLexiconTerms(6), (name: string) => {
                Column() {
                  Text(name)
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(AppTheme.TEXT)
                    .width('100%')
                  Text(this.store.lookupLexicon(name))
                    .fontSize(12)
                    .fontColor(AppTheme.TEXT_SUB)
                    .lineHeight(19)
                    .width('100%')
                    .margin({ top: 3 })
                }
                .width('100%')
                .padding(12)
                .backgroundColor(AppTheme.FILL)
                .borderRadius(AppTheme.RADIUS_SMALL)
                .margin({ bottom: 8 })
                .alignItems(HorizontalAlign.Start)
                .onClick(() => {
                  const removed: boolean = this.store.removeLexiconTerm(name)
                  this.lexMsg = removed
                    ? '已删除「' + name + '」（当前 ' + this.store.lexiconCount().toString() + ' 条）'
                    : '删除失败'
                })
              }, (name: string) => name)
            }
            .width('100%')
          }
          .width('100%')
          .padding({
            left: AppTheme.PAD_CARD,
            right: AppTheme.PAD_CARD,
            top: 22,
            bottom: 22
          })
          .backgroundColor(AppTheme.SURFACE)
          .borderRadius(AppTheme.RADIUS)
          .margin({ left: AppTheme.PAD_PAGE, right: AppTheme.PAD_PAGE })
          Blank()
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#66000000')
      }
    }
    .width('100%')
    .height('100%')
  }
}