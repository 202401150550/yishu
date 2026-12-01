import { router } from '@kit.ArkUI'
import { AppTheme } from '../../common/theme/AppTheme'
import { MindGraphComponent } from './index'

/**
 * 神经图谱 · 全屏二级页入口（router.pushUrl('pages/mind/Page')）。
 * 底部一级 Tab 只留 4 个，图谱这类「画布 + 长清单」页面整屏展示。
 * 左上角浮动返回按钮（‹）由包装层提供，不侵入图谱组件本身。
 */
@Entry
@Component
struct MindPage {
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      MindGraphComponent()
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