import { router } from '@kit.ArkUI'
import { AppTheme } from '../../common/theme/AppTheme'
import { DrawingsComponent } from './index'

/**
 * 画作 · 全屏二级页入口（router.pushUrl('pages/drawings/Page')）。
 */
@Entry
@Component
struct DrawingsPage {
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      DrawingsComponent()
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