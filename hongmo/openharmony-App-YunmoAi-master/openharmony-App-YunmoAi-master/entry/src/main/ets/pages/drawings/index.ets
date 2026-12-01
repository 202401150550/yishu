import { AppTheme } from '../../common/theme/AppTheme'
import { KernelClient } from '../../core/kernel/KernelClient'
import { DrawingItem } from '../../core/model/KernelModels'

/**
 * 画作 —— 她看过、画过的图（GET /api/drawings）。
 * 内核里每幅有 id / at / kind / about（on/off 由内核自己定义）。
 */
@Component
export struct DrawingsComponent {
  @State drawings: DrawingItem[] = []
  @State loaded: boolean = false

  aboutToAppear() {
    this.load()
  }

  private async load(): Promise<void> {
    this.drawings = await KernelClient.drawings()
    this.loaded = true
  }

  private fmt(at: number): string {
    if (at <= 0) {
      return ''
    }
    const d = new Date(at)
    return `${d.getMonth() + 1}月${d.getDate()}日`
  }

  build() {
    Column() {
      Row() {
        Text('画作')
          .fontSize(AppTheme.FS_TITLE + 4)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.TEXT)
          .layoutWeight(1)
        if (this.loaded) {
          Text(`${this.drawings.length} 幅`)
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

      if (this.drawings.length === 0) {
        Column() {
          Text('◌')
            .fontSize(40)
            .fontColor(AppTheme.TEXT_WEAK)
          Text(this.loaded ? '她还没画过什么。' : '连接内核后，就能看到她的画作。')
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
            ForEach(this.drawings, (d: DrawingItem) => {
              Column() {
                Row() {
                  Text(d.kind === 'draw' ? '她画的' : '她看过的')
                    .fontSize(AppTheme.FS_CAPTION)
                    .fontColor(AppTheme.TEXT_WEAK)
                  Blank()
                  Text(this.fmt(d.at))
                    .fontSize(AppTheme.FS_CAPTION)
                    .fontColor(AppTheme.TEXT_WEAK)
                }
                .width('100%')

                Text(d.about.length > 0 ? d.about : '（没有描述）')
                  .fontSize(AppTheme.FS_BODY - 1)
                  .fontColor(AppTheme.TEXT_SUB)
                  .lineHeight(24)
                  .width('100%')
                  .margin({ top: 10 })
              }
              .width('100%')
              .padding(AppTheme.PAD_CARD)
              .backgroundColor(AppTheme.BG_SOFT)
              .borderRadius(AppTheme.RADIUS)
              .alignItems(HorizontalAlign.Start)
              .margin({ bottom: 14 })
            }, (d: DrawingItem) => d.id)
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