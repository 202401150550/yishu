import { router } from '@kit.ArkUI'
import { AppTheme } from '../../common/theme/AppTheme'
import { NotebookComponent } from './index'

/**
 * 本子 · 全屏二级页入口（router.pushUrl('pages/notebook/Page')）。
 */
@Entry
@Component
struct NotebookPage {
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      NotebookComponent()
      Button() {
        Text('‹')
          .fontSize(26)
          .fontColor(AppTheme.TEXT)
      }
      .width(44)
      .height(44)
      .backgroundColor(AppTheme.BG_SOFT)
      .borderRadius(22)
      .position({ x: 12, y: 40 })
      .onClick(() => {
        router.back()
      })
    }
    .width('100%')
    .height('100%')
  }
}