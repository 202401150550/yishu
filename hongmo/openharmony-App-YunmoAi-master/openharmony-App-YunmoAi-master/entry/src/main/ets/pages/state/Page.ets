import { router } from '@kit.ArkUI'
import { AppTheme } from '../../common/theme/AppTheme'
import { StateComponent } from './index'

/**
 * 她的状态 · 全屏二级页入口（router.pushUrl('pages/state/Page')）。
 * 内在时间 / 醒睡 / 疲劳 / 情绪的长列表，整屏展示更舒展。
 * 左上角浮动返回按钮（‹）由包装层提供，不侵入组件本身。
 */
@Entry
@Component
struct StatePage {
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      StateComponent()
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