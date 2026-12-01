import { MindStore } from '../../store/MindStore'
import { AppTheme } from '../../common/theme/AppTheme'
import { EnvConfig } from '../../common/net/EnvConfig'
import { GatewayFactory } from '../../core/gateway/GatewayFactory'
import { FusionClient } from '../../core/fusion/FusionClient'
import { KernelClient } from '../../core/kernel/KernelClient'
import { SkillItem, SoundOptions, VoiceOption, UsageStatus } from '../../core/model/KernelModels'

/**
 * 设置页 —— Apple 风格重做：白底分组列表（iOS settings 观感）、
 * 单一强调色、极细分割线，不再用一堆深紫小卡片。
 *
 * 2026-11-30 改进：
 *   - 消费共享的 MindStore（@Consume）
 *   - 「连接说明」折叠化（Collapsible）
 *   - 优化文本换行和信息密度
 *
 * 2026-12-01 全功能接入：
 *   - 新增「她的能力」分组：Skills 开关列表（内核真实开关）
 *   - 新增「声音」分组：Edge 音色选择
 *   - 新增「身体」分组：永不疲劳开关
 *   - 新增「用量」分组：近 24 小时 token 用量
 */
@Component
export struct SettingsComponent {
  @Consume store: MindStore = new MindStore()
  @State address: string = ''
  @State token: string = ''
  @State saved: boolean = false
  /** true = 独立演示模式（完全离线）；false = 自动联动（默认） */
  @State demoMode: boolean = false
  /** 「连接说明」是否展开 */
  @State helpExpanded: boolean = false

  /** Skills 列表（内核真实开关） */
  @State skills: SkillItem[] = []
  /** 声音设置 */
  @State sound: SoundOptions = new SoundOptions()
  /** 永不疲劳（省电模式） */
  @State tireless: boolean = false
  /** 用量统计 */
  @State usage: UsageStatus = new UsageStatus()

  aboutToAppear() {
    this.loadAddress()
    this.demoMode = GatewayFactory.isDemoMode()
    this.store.refresh().catch((err: Error) => {
      console.error('设置页刷新失败: ' + err)
    })
    this.loadKernelData()
  }

  /** 拉内核扩展数据（Skills / 声音 / 永不疲劳 / 用量）。连不上内核时静默空态 */
  private async loadKernelData(): Promise<void> {
    this.skills = await KernelClient.skills()
    this.sound = await KernelClient.soundOptions()
    const body = await KernelClient.body()
    this.tireless = body.tireless
    this.usage = await KernelClient.usage()
  }

  /** 切一个 Skill 的开关 */
  private async toggleSkill(id: string, on: boolean): Promise<void> {
    await KernelClient.setSkill(id, on)
    this.skills = await KernelClient.skills()
  }

  /** 选择声音 */
  private async pickVoice(name: string): Promise<void> {
    await KernelClient.chooseSound(name)
    this.sound = await KernelClient.soundOptions()
  }

  /** 切永不疲劳 */
  private async toggleTireless(isOn: boolean): Promise<void> {
    this.tireless = isOn
    await KernelClient.setTireless(isOn)
  }

  private async switchMode(useDemo: boolean): Promise<void> {
    this.demoMode = useDemo
    EnvConfig.setRunMode(useDemo
      ? EnvConfig.RUN_MODE_DEMO : EnvConfig.RUN_MODE_AUTO)
    GatewayFactory.reset()
    FusionClient.reset()
    await this.store.refresh()
  }

  private async loadAddress(): Promise<void> {
    this.address = await EnvConfig.getBaseUrl()
    this.token = EnvConfig.getFusionToken()
  }

  private async saveAddress(): Promise<void> {
    let value = this.address.trim()
    if (value.length === 0) {
      value = EnvConfig.DEFAULT_BASE_URL
    }
    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      value = 'http://' + value
    }
    await EnvConfig.setBaseUrl(value)
    this.address = value
    EnvConfig.setFusionToken(this.token)
    GatewayFactory.reset()
    FusionClient.reset()
    this.saved = true
    setTimeout(() => {
      this.saved = false
    }, 1500)
    await this.store.refresh()
  }

  @Builder
  groupTitle(text: string) {
    Text(text)
      .fontSize(AppTheme.FS_CAPTION)
      .fontColor(AppTheme.TEXT_WEAK)
      .width('100%')
      .margin({ top: AppTheme.GAP_SECTION, bottom: 10 })
  }

  /** 只传常量序号，状态在 @Builder 内部读，避免按值传参导致数据不刷新 */
  @Builder
  infoLine(which: number) {
    Row() {
      Text(which === 0 ? '连接状态' : '模型配置')
        .fontSize(AppTheme.FS_BODY)
        .fontColor(AppTheme.TEXT_SUB)
        .layoutWeight(1)
      Text(which === 0
        ? (this.store.engine.reachable ? '已连接' : '未连接')
        : (this.store.engine.configured ? '已配置' : '未配置'))
        .fontSize(AppTheme.FS_BODY - 1)
        .fontColor(AppTheme.TEXT)
    }
    .width('100%')
    .padding({ top: 13, bottom: 13 })
    .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })
  }

  build() {
    Column() {
      Text('设置')
        .fontSize(AppTheme.FS_TITLE + 4)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.TEXT)
        .width('100%')
        .padding({
          left: AppTheme.PAD_PAGE,
          right: AppTheme.PAD_PAGE,
          top: AppTheme.PAD_TOP,
          bottom: 20
        })

      Scroll() {
        Column() {
          // ---- App 信息 ----
          Image($r('app.media.yoshu_log'))
            .width(68)
            .height(68)
            .borderRadius(34)
            .margin({ top: 8 })
          Text('宥枢')
            .fontSize(AppTheme.FS_SECTION)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.TEXT)
            .margin({ top: 14 })
          Text('基于 HarmonyOS 的智能伙伴应用')
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_WEAK)
            .margin({ top: 5 })

          // ---- 运行模式 ----
          this.groupTitle('运行模式')

          Column() {
            Row() {
              Column() {
                Text('独立演示模式')
                  .fontSize(AppTheme.FS_BODY)
                  .fontColor(AppTheme.TEXT)
                  .fontWeight(FontWeight.Medium)
                Text('完全离线，使用内置演示数据')
                  .fontSize(AppTheme.FS_CAPTION)
                  .fontColor(AppTheme.TEXT_WEAK)
                  .margin({ top: 3 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Toggle({ type: ToggleType.Switch, isOn: this.demoMode })
                .onChange((isOn: boolean) => {
                  this.switchMode(isOn)
                })
            }
            .width('100%')
            .padding({ top: 13, bottom: 13 })
            .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })
          }
          .width('100%')

          // ---- 连接配置 ----
          this.groupTitle('连接配置')

          this.infoLine(0)
          this.infoLine(1)

          // ---- 自定义地址 ----
          Row() {
            Column() {
              Text('自定义内核地址')
                .fontSize(AppTheme.FS_BODY)
                .fontColor(AppTheme.TEXT)
              Text('输入内核的完整 URL（带 http/https）')
                .fontSize(AppTheme.FS_CAPTION)
                .fontColor(AppTheme.TEXT_WEAK)
                .margin({ top: 3 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .padding({ top: 13, bottom: 13 })
          .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })

          TextInput({ text: this.address, placeholder: 'http://localhost:8080' })
            .width('100%')
            .height(44)
            .fontSize(AppTheme.FS_BODY - 1)
            .fontColor(AppTheme.TEXT)
            .backgroundColor(AppTheme.FILL)
            .borderRadius(AppTheme.RADIUS_SMALL)
            .padding({ left: 12, right: 12 })
            .onChange((value: string) => {
              this.address = value
            })
            .margin({ top: 12, bottom: 12 })

          // ---- 访问令牌（服务器部署且设了 FUSION_TOKEN 时填写，留空则不带） ----
          Text('访问令牌（可选）')
            .fontSize(AppTheme.FS_BODY)
            .fontColor(AppTheme.TEXT)
            .width('100%')
          Text('服务器部署时，内核设了 FUSION_TOKEN 就填这里；留空 = 不带头')
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_WEAK)
            .lineHeight(19)
            .width('100%')
            .margin({ top: 3 })

          TextInput({ text: this.token, placeholder: '（可选）访问令牌' })
            .width('100%')
            .height(44)
            .fontSize(AppTheme.FS_BODY - 1)
            .fontColor(AppTheme.TEXT)
            .backgroundColor(AppTheme.FILL)
            .borderRadius(AppTheme.RADIUS_SMALL)
            .padding({ left: 12, right: 12 })
            .onChange((value: string) => {
              this.token = value
            })
            .margin({ top: 12, bottom: 12 })

          Row() {
            Button('保存')
              .layoutWeight(1)
              .height(44)
              .backgroundColor(AppTheme.ACCENT)
              .fontColor(AppTheme.TEXT_ON_ACCENT)
              .borderRadius(AppTheme.RADIUS_SMALL)
              .onClick(() => {
                this.saveAddress()
              })

            if (this.saved) {
              Text('✓ 已保存')
                .fontSize(AppTheme.FS_CAPTION)
                .fontColor(AppTheme.SUCCESS)
                .margin({ left: 12 })
            }
          }
          .width('100%')

          // ---- 帮助说明（可折叠） ----
          this.groupTitle('帮助')

          Column() {
            Row() {
              Text('常见问题')
                .fontSize(AppTheme.FS_BODY)
                .fontColor(AppTheme.TEXT)
                .layoutWeight(1)
              Text(this.helpExpanded ? '▼' : '›')
                .fontSize(16)
                .fontColor(AppTheme.TEXT_WEAK)
            }
            .width('100%')
            .padding({ top: 13, bottom: 13 })
            .onClick(() => {
              this.helpExpanded = !this.helpExpanded
            })

            if (this.helpExpanded) {
              Column() {
                Text('1. 本应用自动连接到宥枢内核（若已配置），否则使用本机演示数据。')
                  .fontSize(AppTheme.FS_CAPTION)
                  .fontColor(AppTheme.TEXT_SUB)
                  .width('100%')
                  .margin({ bottom: 10 })

                Text('2. 记忆功能包括「聊天记忆」和「活动记录」，自动保存无需手动操作。')
                  .fontSize(AppTheme.FS_CAPTION)
                  .fontColor(AppTheme.TEXT_SUB)
                  .width('100%')
                  .margin({ bottom: 10 })

                Text('3. 若内核离线，应用会自动切换为本机数据，不影响聊天和记忆。')
                  .fontSize(AppTheme.FS_CAPTION)
                  .fontColor(AppTheme.TEXT_SUB)
                  .width('100%')
                  .margin({ bottom: 10 })

                Text('4. 自定义地址需在宥枢网页配置 API Key，重启本应用后生效。')
                  .fontSize(AppTheme.FS_CAPTION)
                  .fontColor(AppTheme.TEXT_SUB)
                  .width('100%')
              }
              .width('100%')
              .padding({
                left: 12,
                right: 12,
                top: 12,
                bottom: 12
              })
              .backgroundColor(AppTheme.BG_SOFT)
              .borderRadius(AppTheme.RADIUS_SMALL)
            }
          }
          .width('100%')
          .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })

          Text('记忆功能本身不需要大模型 API Key')
            .fontSize(12)
            .fontColor(AppTheme.TEXT_WEAK)
            .width('100%')
            .textAlign(TextAlign.Center)
            .margin({ top: 24, bottom: 32 })

          // ================= 全功能接入（2026-12-01）=================

          // ---- 她的能力：Skills 开关（内核真实设置，仅联网时生效）----
          if (this.skills.length > 0) {
            this.groupTitle('她的能力')

            Column() {
              ForEach(this.skills, (skill: SkillItem) => {
                Row() {
                  Column() {
                    Text(skill.name)
                      .fontSize(AppTheme.FS_BODY)
                      .fontColor(AppTheme.TEXT)
                      .fontWeight(FontWeight.Medium)
                    Text(skill.desc)
                      .fontSize(AppTheme.FS_CAPTION)
                      .fontColor(AppTheme.TEXT_WEAK)
                      .lineHeight(18)
                      .margin({ top: 3 })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)

                  Toggle({ type: ToggleType.Switch, isOn: skill.on })
                    .onChange((isOn: boolean) => {
                      this.toggleSkill(skill.id, isOn)
                    })
                }
                .width('100%')
                .padding({ top: 13, bottom: 13 })
                .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })
              }, (skill: SkillItem) => skill.id)
            }
            .width('100%')
          }

          // ---- 声音：Edge 音色选择（内核真实选项）----
          if (this.sound.edge.length > 0) {
            this.groupTitle('声音')

            Column() {
              ForEach(this.sound.edge, (voice: VoiceOption) => {
                Row() {
                  Column() {
                    Text(voice.traits.length > 0 ? voice.traits : voice.short)
                      .fontSize(AppTheme.FS_BODY - 1)
                      .fontColor(AppTheme.TEXT)
                    Text(voice.short)
                      .fontSize(AppTheme.FS_CAPTION)
                      .fontColor(AppTheme.TEXT_WEAK)
                      .margin({ top: 3 })
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)

                  if (this.sound.chosen === voice.name) {
                    Text('✓')
                      .fontSize(16)
                      .fontColor(AppTheme.ACCENT)
                  } else {
                    Text('')
                      .width(16)
                  }
                }
                .width('100%')
                .padding({ top: 12, bottom: 12 })
                .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })
                .onClick(() => {
                  this.pickVoice(voice.name)
                })
              }, (voice: VoiceOption) => voice.name)
            }
            .width('100%')
          }

          // ---- 身体：永不疲劳 ----
          this.groupTitle('身体')

          Column() {
            Row() {
              Column() {
                Text('永不疲劳')
                  .fontSize(AppTheme.FS_BODY)
                  .fontColor(AppTheme.TEXT)
                  .fontWeight(FontWeight.Medium)
                Text('打开后她不困、不睡，也不需要补觉')
                  .fontSize(AppTheme.FS_CAPTION)
                  .fontColor(AppTheme.TEXT_WEAK)
                  .margin({ top: 3 })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Toggle({ type: ToggleType.Switch, isOn: this.tireless })
                .onChange((isOn: boolean) => {
                  this.toggleTireless(isOn)
                })
            }
            .width('100%')
            .padding({ top: 13, bottom: 13 })
            .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })
          }
          .width('100%')

          // ---- 用量：近 24 小时 ----
          if (this.usage.calls > 0 || this.usage.input > 0 || this.usage.output > 0) {
            this.groupTitle('接口用量（近 24 小时）')

            Column() {
              Row() {
                Text('调用次数')
                  .fontSize(AppTheme.FS_BODY)
                  .fontColor(AppTheme.TEXT_SUB)
                  .layoutWeight(1)
                Text(`${this.usage.calls}`)
                  .fontSize(AppTheme.FS_BODY)
                  .fontColor(AppTheme.TEXT)
              }
              .width('100%')
              .padding({ top: 13, bottom: 13 })
              .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })

              Row() {
                Text('输入 / 缓存 / 输出')
                  .fontSize(AppTheme.FS_BODY)
                  .fontColor(AppTheme.TEXT_SUB)
                  .layoutWeight(1)
                Text(`${this.usage.input} / ${this.usage.cached} / ${this.usage.output}`)
                  .fontSize(AppTheme.FS_BODY - 1)
                  .fontColor(AppTheme.TEXT)
              }
              .width('100%')
              .padding({ top: 13, bottom: 13 })
            }
            .width('100%')
          }

          Text('以上能力需要连接宥枢内核；离线或演示模式下保持内核原有设置')
            .fontSize(12)
            .fontColor(AppTheme.TEXT_WEAK)
            .width('100%')
            .textAlign(TextAlign.Center)
            .margin({ top: 24, bottom: 32 })
        }
        .width('100%')
        .padding({ left: AppTheme.PAD_PAGE, right: AppTheme.PAD_PAGE })
        .alignItems(HorizontalAlign.Center)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.BG)
  }
}