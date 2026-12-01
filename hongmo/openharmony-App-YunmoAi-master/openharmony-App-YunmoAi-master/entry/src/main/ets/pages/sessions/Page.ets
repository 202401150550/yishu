import { router } from '@kit.ArkUI'
import { AppTheme } from '../../common/theme/AppTheme'
import { SessionsComponent } from './index'

/**
 * 她（多她管理）· 全屏二级页入口（router.pushUrl('pages/sessions/Page')）。
 */
@Entry
@Component
struct SessionsPage {
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      SessionsComponent()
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