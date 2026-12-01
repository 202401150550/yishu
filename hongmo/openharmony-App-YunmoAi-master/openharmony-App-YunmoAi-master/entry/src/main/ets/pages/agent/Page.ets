import { router } from '@kit.ArkUI'
import { AppTheme } from '../../common/theme/AppTheme'
import { AgentComponent } from './index'

/**
 * 智能体 · 全屏二级页入口（router.pushUrl('pages/agent/Page')）。
 *
 * 智能体是「工作台」形态：目标 + 待办 + 工具轨迹 + 审批按钮 + 输入区，
 * 需要整屏空间（像 Claude Code / Codex 那样专注），所以不放进底部 Tab。
 * 左上角浮动返回按钮（‹）由包装层提供；「配置」入口保留在组件头部。
 */
@Entry
@Component
struct AgentPage {
  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      AgentComponent()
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