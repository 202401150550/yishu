import { AppTheme } from '../common/theme/AppTheme'
import { HomeComponent } from './home/index'
import { ChatComponent } from './chat/index'
import { FusionComponent } from './fusion/index'
import { SettingsComponent } from './settings/index'
import { MindStore } from '../store/MindStore'

/**
 * 主框架 —— 底部只保留 4 个一级 Tab（参考微信 / iOS 的「聚合首页 + 二级页」结构）：
 *   首页 / 对话 / 记忆 / 设置
 *
 * 神经图谱、她的状态、智能体 改为「全屏二级页」（各模块目录下的 Page 入口），
 * 从首页入口进入。理由：
 *   - 底部标签太多会挤（原来 7 个，每个只剩 ~54dp）；
 *   - 智能体是「工作台」形态，需要整屏空间（轨迹 + 审批 + 输入），
 *     塞在底部标签里不符合 Claude Code / Codex 的使用方式；
 *   - 神经图谱是画布、她的状态是长列表，全屏也更合适。
 *
 * 2026-11-30 改进：提升 MindStore 到根组件，用 @Provide/@Consume 在子页面共享。
 * 修复：用户在「对话」页聊天后切到「首页」，首页能看到同一个 store 的最新状态。
 */
@Entry
@Component
struct Index {
  @State currentIndex: number = 0
  @Provide store: MindStore = new MindStore()
  private tabsController: TabsController = new TabsController()
  @State tabLoading: boolean = false

  aboutToAppear() {
    this.store.refresh().catch((err: Error) => {
      console.error('初始化 store 失败: ' + err)
    })
  }

  @Builder
  TabBuilder(title: string, targetIndex: number) {
    Column() {
      Row()
        .width(22)
        .height(2)
        .borderRadius(1)
        .backgroundColor(this.currentIndex === targetIndex
          ? AppTheme.ACCENT : AppTheme.BG)
        .margin({ bottom: 9 })
      Text(title)
        .fontSize(12)
        .fontWeight(this.currentIndex === targetIndex ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.currentIndex === targetIndex
          ? AppTheme.ACCENT : AppTheme.TEXT_WEAK)
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .backgroundColor(AppTheme.BG)
    .opacity(this.tabLoading && targetIndex === this.currentIndex ? 0.6 : 1)
    .onClick(() => {
      this.currentIndex = targetIndex
      this.tabsController.changeIndex(this.currentIndex)
    })
  }

  build() {
    Column() {
      Tabs({ barPosition: BarPosition.End, controller: this.tabsController }) {
        TabContent() {
          HomeComponent()
        }.tabBar(this.TabBuilder('首页', 0))

        TabContent() {
          ChatComponent()
        }.tabBar(this.TabBuilder('对话', 1))

        TabContent() {
          FusionComponent()
        }.tabBar(this.TabBuilder('记忆', 2))

        TabContent() {
          SettingsComponent()
        }.tabBar(this.TabBuilder('设置', 3))
      }
      .onChange((index: number) => {
        this.currentIndex = index
        // 轻微的视觉反馈：页面切换时 Tab 透明度 drop
        this.tabLoading = true
        setTimeout(() => {
          this.tabLoading = false
        }, 100)
      })
      .backgroundColor(AppTheme.BG)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.BG)
  }
}