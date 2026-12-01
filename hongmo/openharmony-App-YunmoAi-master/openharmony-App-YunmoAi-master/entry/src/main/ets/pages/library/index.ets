import { AppTheme } from '../../common/theme/AppTheme'
import { KernelClient } from '../../core/kernel/KernelClient'
import { LibraryFile } from '../../core/model/KernelModels'

/**
 * 资料库 —— 你发给她的所有文件（GET /api/library）。
 * 支持删除（POST /api/library/delete）。连不上内核时空态 + 引导。
 */
@Component
export struct LibraryComponent {
  @State files: LibraryFile[] = []
  @State loaded: boolean = false

  aboutToAppear() {
    this.load()
  }

  private async load(): Promise<void> {
    this.files = await KernelClient.library()
    this.loaded = true
  }

  private async remove(id: string): Promise<void> {
    await KernelClient.deleteLibrary(id)
    this.files = await KernelClient.library()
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
        Text('资料库')
          .fontSize(AppTheme.FS_TITLE + 4)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.TEXT)
          .layoutWeight(1)
        if (this.loaded) {
          Text(`${this.files.length} 份`)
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

      if (this.files.length === 0) {
        Column() {
          Text('◌')
            .fontSize(40)
            .fontColor(AppTheme.TEXT_WEAK)
          Text(this.loaded ? '还没有发给她过文件。' : '连接内核后，就能看到资料库。')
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
            ForEach(this.files, (f: LibraryFile) => {
              Row() {
                Column() {
                  Text(f.name)
                    .fontSize(AppTheme.FS_BODY)
                    .fontColor(AppTheme.TEXT)
                    .fontWeight(FontWeight.Medium)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(`${f.kind} · ${f.chars} 字${f.cut ? '（截断）' : ''}`)
                    .fontSize(AppTheme.FS_CAPTION)
                    .fontColor(AppTheme.TEXT_WEAK)
                    .margin({ top: 4 })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)

                Text(this.fmt(f.at))
                  .fontSize(AppTheme.FS_CAPTION)
                  .fontColor(AppTheme.TEXT_WEAK)

                Text('✕')
                  .fontSize(16)
                  .fontColor(AppTheme.WARN)
                  .margin({ left: 14 })
                  .padding({ left: 6, right: 6, top: 4, bottom: 4 })
                  .onClick(() => {
                    this.remove(f.id)
                  })
              }
              .width('100%')
              .padding({ top: 15, bottom: 15 })
              .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })
            }, (f: LibraryFile) => f.id)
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