import { AppTheme } from '../../common/theme/AppTheme'
import { KernelClient } from '../../core/kernel/KernelClient'
import { ScheduleItem } from '../../core/model/KernelModels'

/**
 * 计划 —— 她定好的定时事项（GET /api/schedule）。
 * 支持取消（POST /api/schedule/cancel）。连不上内核时空态 + 引导。
 */
@Component
export struct ScheduleComponent {
  @State items: ScheduleItem[] = []
  @State loaded: boolean = false

  aboutToAppear() {
    this.load()
  }

  private async load(): Promise<void> {
    this.items = await KernelClient.schedule()
    this.loaded = true
  }

  private async cancel(id: string): Promise<void> {
    await KernelClient.cancelSchedule(id)
    this.items = await KernelClient.schedule()
  }

  build() {
    Column() {
      Row() {
        Text('计划')
          .fontSize(AppTheme.FS_TITLE + 4)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.TEXT)
          .layoutWeight(1)
        if (this.loaded) {
          Text(`${this.items.length} 条`)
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

      if (this.items.length === 0) {
        Column() {
          Text('◌')
            .fontSize(40)
            .fontColor(AppTheme.TEXT_WEAK)
          Text(this.loaded ? '她还没有定下计划。' : '连接内核后，就能看到她的计划。')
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
            ForEach(this.items, (s: ScheduleItem) => {
              Row() {
                Column() {
                  Text(s.what)
                    .fontSize(AppTheme.FS_BODY)
                    .fontColor(AppTheme.TEXT)
                    .fontWeight(FontWeight.Medium)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(s.when)
                    .fontSize(AppTheme.FS_CAPTION)
                    .fontColor(AppTheme.TEXT_WEAK)
                    .margin({ top: 4 })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)

                Text('取消')
                  .fontSize(AppTheme.FS_CAPTION)
                  .fontColor(AppTheme.WARN)
                  .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                  .backgroundColor(AppTheme.BG_SOFT)
                  .borderRadius(AppTheme.RADIUS_SMALL)
                  .onClick(() => {
                    this.cancel(s.id)
                  })
              }
              .width('100%')
              .padding({ top: 15, bottom: 15 })
              .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })
            }, (s: ScheduleItem) => s.id)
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