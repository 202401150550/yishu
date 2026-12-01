import { AppTheme } from '../../common/theme/AppTheme'
import { KernelClient } from '../../core/kernel/KernelClient'
import { NotebookPiece } from '../../core/model/KernelModels'

/**
 * 本子 —— 她写的本子（GET /api/notebook）。
 * 内核里每一篇有 id / title / subtitle / text / at，按「写下的先后」排。
 * 连不上内核时静默空态，页面显示引导文案，不白屏。
 */
@Component
export struct NotebookComponent {
  @State pieces: NotebookPiece[] = []
  @State loaded: boolean = false

  aboutToAppear() {
    this.load()
  }

  private async load(): Promise<void> {
    this.pieces = await KernelClient.notebook()
    this.loaded = true
  }

  /** 时间戳转 "M月D日" 友好文本 */
  private fmt(at: number): string {
    if (at <= 0) {
      return ''
    }
    const d = new Date(at)
    const month: number = d.getMonth() + 1
    const day: number = d.getDate()
    return `${month}月${day}日`
  }

  build() {
    Column() {
      // ---- 标题行 ----
      Row() {
        Text('本子')
          .fontSize(AppTheme.FS_TITLE + 4)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.TEXT)
          .layoutWeight(1)
        if (this.loaded) {
          Text(`${this.pieces.length} 篇`)
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_WEAK)
            .margin({ right: 4 })
        }
      }
      .width('100%')
      .padding({
        left: AppTheme.PAD_PAGE,
        right: AppTheme.PAD_PAGE,
        top: AppTheme.PAD_TOP,
        bottom: 20
      })

      if (this.pieces.length === 0) {
        // ---- 空态 ----
        Column() {
          Text('◌')
            .fontSize(40)
            .fontColor(AppTheme.TEXT_WEAK)
          Text(this.loaded ? '她还没写下什么。' : '连接内核后，就能看到她的本子。')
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
            ForEach(this.pieces, (piece: NotebookPiece) => {
              Column() {
                Row() {
                  Text(piece.title)
                    .fontSize(AppTheme.FS_SECTION - 4)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(AppTheme.TEXT)
                    .layoutWeight(1)
                  Text(this.fmt(piece.at))
                    .fontSize(AppTheme.FS_CAPTION)
                    .fontColor(AppTheme.TEXT_WEAK)
                }
                .width('100%')

                if (piece.subtitle.length > 0) {
                  Text(piece.subtitle)
                    .fontSize(AppTheme.FS_CAPTION)
                    .fontColor(AppTheme.TEXT_SUB)
                    .width('100%')
                    .margin({ top: 6 })
                }

                Text(piece.text)
                  .fontSize(AppTheme.FS_BODY - 1)
                  .fontColor(AppTheme.TEXT_SUB)
                  .lineHeight(24)
                  .width('100%')
                  .margin({ top: 12 })
              }
              .width('100%')
              .padding(AppTheme.PAD_CARD)
              .backgroundColor(AppTheme.BG_SOFT)
              .borderRadius(AppTheme.RADIUS)
              .alignItems(HorizontalAlign.Start)
              .margin({ bottom: 14 })
            }, (piece: NotebookPiece) => piece.id)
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