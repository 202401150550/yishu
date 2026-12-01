import { router } from '@kit.ArkUI'
import { AppTheme } from '../../common/theme/AppTheme'
import { ScheduleComponent } from './index'

/**
 * 计划 · 全屏二级页入口（router.pushUrl('pages/schedule/Page')）。
 */
@Entry
@Component
struct SchedulePage {
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      ScheduleComponent()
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