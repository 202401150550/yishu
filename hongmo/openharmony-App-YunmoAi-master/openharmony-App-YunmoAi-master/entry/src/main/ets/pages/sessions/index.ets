import { AppTheme } from '../../common/theme/AppTheme'
import { KernelClient } from '../../core/kernel/KernelClient'
import { SessionItem } from '../../core/model/KernelModels'

/**
 * 她 —— 多她管理（/hub/sessions）。
 * 列出所有会话，支持：暂停/继续、改名（内联编辑）、删除、新建。
 * 连不上内核时静默空态 + 引导，不白屏。
 */
@Component
export struct SessionsComponent {
  @State sessions: SessionItem[] = []
  @State loaded: boolean = false
  /** 正在改名的会话 id（空 = 没有在改） */
  @State editingId: string = ''
  /** 内联输入的临时名字 */
  @State editName: string = ''

  aboutToAppear() {
    this.load()
  }

  private async load(): Promise<void> {
    this.sessions = await KernelClient.sessions()
    this.loaded = true
  }

  /** 暂停 / 继续 */
  private async toggle(id: string, paused: boolean): Promise<void> {
    await KernelClient.setSessionPaused(id, paused)
    this.sessions = await KernelClient.sessions()
  }

  /** 进入改名态 */
  private startRename(s: SessionItem): void {
    this.editingId = s.id
    this.editName = s.name
  }

  /** 提交改名 */
  private async confirmRename(id: string): Promise<void> {
    const name = this.editName.trim()
    this.editingId = ''
    if (name.length === 0) {
      return
    }
    await KernelClient.renameSession(id, name)
    this.sessions = await KernelClient.sessions()
  }

  /** 新建一个她 */
  private async create(): Promise<void> {
    const name = `她 ${this.sessions.length + 1}`
    await KernelClient.newSession(name)
    this.sessions = await KernelClient.sessions()
  }

  /** 删除 */
  private async remove(id: string): Promise<void> {
    await KernelClient.deleteSession(id)
    this.sessions = await KernelClient.sessions()
  }

  build() {
    Column() {
      // ---- 标题行 ----
      Row() {
        Text('她')
          .fontSize(AppTheme.FS_TITLE + 4)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.TEXT)
          .layoutWeight(1)
        if (this.loaded) {
          Text(`${this.sessions.length} 个`)
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_WEAK)
            .margin({ right: 4 })
        }
        Text('＋ 新建')
          .fontSize(AppTheme.FS_BODY - 1)
          .fontColor(AppTheme.ACCENT)
          .padding({ left: 12, right: 12, top: 7, bottom: 7 })
          .backgroundColor(AppTheme.ACCENT_SOFT)
          .borderRadius(AppTheme.RADIUS_PILL)
          .onClick(() => {
            this.create()
          })
      }
      .width('100%')
      .padding({
        left: AppTheme.PAD_PAGE,
        right: AppTheme.PAD_PAGE,
        top: AppTheme.PAD_TOP,
        bottom: 20
      })

      if (this.sessions.length === 0) {
        Column() {
          Text('◌')
            .fontSize(40)
            .fontColor(AppTheme.TEXT_WEAK)
          Text(this.loaded ? '还没有她。点右上角「＋ 新建」创建一个。'
            : '连接内核后，就能管理你的每一个她。')
            .fontSize(AppTheme.FS_BODY)
            .fontColor(AppTheme.TEXT_SUB)
            .margin({ top: 16 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        Scroll() {
          Column() {
            ForEach(this.sessions, (s: SessionItem) => {
              Column() {
                // ---- 这一行：在线 / 改名字 ----
                if (this.editingId === s.id) {
                  Row() {
                    TextInput({ text: this.editName, placeholder: '她的名字' })
                      .layoutWeight(1)
                      .height(42)
                      .fontSize(AppTheme.FS_BODY - 1)
                      .fontColor(AppTheme.TEXT)
                      .backgroundColor(AppTheme.FILL)
                      .borderRadius(AppTheme.RADIUS_SMALL)
                      .padding({ left: 12, right: 12 })
                      .onChange((value: string) => {
                        this.editName = value
                      })
                      .onSubmit(() => {
                        this.confirmRename(s.id)
                      })
                    Text('确定')
                      .fontSize(AppTheme.FS_BODY - 1)
                      .fontColor(AppTheme.ACCENT)
                      .margin({ left: 10 })
                      .onClick(() => {
                        this.confirmRename(s.id)
                      })
                  }
                  .width('100%')
                } else {
                  Row() {
                    Column() {
                      Text(s.name)
                        .fontSize(AppTheme.FS_BODY)
                        .fontColor(AppTheme.TEXT)
                        .fontWeight(FontWeight.Medium)
                      Text(s.paused ? '已暂停' : '在线')
                        .fontSize(AppTheme.FS_CAPTION)
                        .fontColor(s.paused ? AppTheme.WARN : AppTheme.SUCCESS)
                        .margin({ top: 4 })
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Start)

                    if (s.paused) {
                      Text('继续')
                        .fontSize(AppTheme.FS_CAPTION)
                        .fontColor(AppTheme.SUCCESS)
                        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                        .backgroundColor(AppTheme.SUCCESS_SOFT)
                        .borderRadius(AppTheme.RADIUS_SMALL)
                        .onClick(() => {
                          this.toggle(s.id, false)
                        })
                    } else {
                      Text('暂停')
                        .fontSize(AppTheme.FS_CAPTION)
                        .fontColor(AppTheme.WARN)
                        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                        .backgroundColor(AppTheme.BG_SOFT)
                        .borderRadius(AppTheme.RADIUS_SMALL)
                        .onClick(() => {
                          this.toggle(s.id, true)
                        })
                    }
                  }
                  .width('100%')
                }

                // ---- 底部操作行 ----
                Row() {
                  Text('改名')
                    .fontSize(AppTheme.FS_CAPTION)
                    .fontColor(AppTheme.TEXT_SUB)
                    .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                    .backgroundColor(AppTheme.BG_SOFT)
                    .borderRadius(AppTheme.RADIUS_SMALL)
                    .onClick(() => {
                      this.startRename(s)
                    })
                  Text('删除')
                    .fontSize(AppTheme.FS_CAPTION)
                    .fontColor(AppTheme.WARN)
                    .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                    .backgroundColor(AppTheme.BG_SOFT)
                    .borderRadius(AppTheme.RADIUS_SMALL)
                    .margin({ left: 10 })
                    .onClick(() => {
                      this.remove(s.id)
                    })
                }
                .width('100%')
                .margin({ top: 14 })
              }
              .width('100%')
              .padding(AppTheme.PAD_CARD)
              .backgroundColor(AppTheme.BG_SOFT)
              .borderRadius(AppTheme.RADIUS)
              .alignItems(HorizontalAlign.Start)
              .margin({ bottom: 14 })
            }, (s: SessionItem) => s.id)
          }
          .width('100%')
          .padding({ left: AppTheme.PAD_PAGE, right: AppTheme.PAD_PAGE })
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.BG)
  }
}