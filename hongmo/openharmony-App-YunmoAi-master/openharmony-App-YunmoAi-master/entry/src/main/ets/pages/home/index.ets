import { router } from '@kit.ArkUI'
import { BusinessError } from '@kit.BasicServicesKit'
import { MindStore } from '../../store/MindStore'
import { AppTheme } from '../../common/theme/AppTheme'
import { GatewayFactory } from '../../core/gateway/GatewayFactory'

/**
 * 首页 —— 聚合入口（参考微信 / iOS 的「一个主页 + 几扇门」结构）。
 *
 * 本轮改造（2026-11-29）：底部从 7 个 Tab 收敛为 4 个，
 * 图谱 / 她的状态 / 智能体 都从这里的「门」进入全屏二级页。
 * 首页只保留真正值得看的：她此刻的状态 + 两个大入口 + 记住的内容。
 *
 * 2026-11-30 改进：
 *   - 消费共享的 MindStore（@Consume），不再自己创建
 *   - 删除「最近 6 条记忆」卡片冗余，改为纯入口卡片
 *   - 指标卡片响应式布局
 */
@Component
export struct HomeComponent {
  @Consume store: MindStore = new MindStore()

  aboutToAppear() {
    this.store.refresh().catch((err: Error) => {
      console.error('首页刷新失败: ' + err)
    })
  }

  private go(url: string) {
    router.pushUrl({ url: url }).catch((err: BusinessError) => {
      console.error('页面打开失败: ' + err.message)
    })
  }

  /**
   * 区块标题（与设置页一致的浅灰小字）
   */
  @Builder
  groupTitle(text: string) {
    Text(text)
      .fontSize(AppTheme.FS_CAPTION)
      .fontColor(AppTheme.TEXT_WEAK)
      .width('100%')
      .margin({ top: AppTheme.GAP_SECTION, bottom: 12 })
  }

  /**
   * 她的世界 · 小方卡入口
   */
  @Builder
  miniCell(title: string, icon: string, url: string) {
    Column() {
      Text(icon)
        .fontSize(22)
        .fontColor(AppTheme.ACCENT)
      Text(title)
        .fontSize(AppTheme.FS_CAPTION)
        .fontColor(AppTheme.TEXT_SUB)
        .margin({ top: 10 })
    }
    .layoutWeight(1)
    .padding({ top: 18, bottom: 18 })
    .backgroundColor(AppTheme.BG_SOFT)
    .borderRadius(AppTheme.RADIUS_SMALL)
    .onClick(() => {
      if (url.length > 0) {
        this.go(url)
      } else {
        // 设置是一个一级 Tab，不跳转
      }
    })
  }

  /**
   * 指标数字 —— 单个指标卡片
   */
  @Builder
  metric(which: number) {
    Column() {
      Text(which === 0 ? `${this.store.snapshot.regions.length}`
        : which === 1 ? `${this.store.snapshot.regionLinks}`
        : `${this.store.snapshot.emotions.length}`)
        .fontSize(AppTheme.FS_METRIC_SMALL)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.TEXT)
      Text(which === 0 ? '真实脑区' : which === 1 ? '生长连接' : '情绪维度')
        .fontSize(AppTheme.FS_CAPTION)
        .fontColor(AppTheme.TEXT_WEAK)
        .margin({ top: 6 })
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }

  /**
   * 全屏入口大卡（神经图谱 / 她的状态 / 智能体）
   */
  @Builder
  entryCard(title: string, desc: string, icon: string, which: number) {
    Column() {
      Text(icon)
        .fontSize(26)
        .fontColor(AppTheme.ACCENT)
        .width('100%')
        .alignSelf(ItemAlign.Start)
      Text(title)
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.TEXT)
        .width('100%')
        .margin({ top: 14 })
      Text(desc)
        .fontSize(AppTheme.FS_CAPTION)
        .fontColor(AppTheme.TEXT_SUB)
        .lineHeight(19)
        .width('100%')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ top: 5 })
      Text('›')
        .fontSize(18)
        .fontColor(AppTheme.TEXT_WEAK)
        .width('100%')
        .margin({ top: 10 })
        .alignSelf(ItemAlign.End)
    }
    .layoutWeight(1)
    .padding(AppTheme.PAD_CARD)
    .backgroundColor(AppTheme.SURFACE)
    .borderRadius(AppTheme.RADIUS)
    .border({ width: 0.5, color: AppTheme.LINE })
    .onClick(() => {
      if (which === 0) {
        this.go('pages/mind/Page')
      } else if (which === 1) {
        this.go('pages/state/Page')
      } else {
        this.go('pages/agent/Page')
      }
    })
  }

  build() {
    Column() {
      // ---- 顶部极简状态行（自动连内核；连不上安静降级，不解释）----
      Row() {
        Text('宥枢')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppTheme.TEXT_SUB)
        Blank()
        Text(this.store.link.ok
          ? '已同步'
          : '')
          .fontSize(AppTheme.FS_CAPTION)
          .fontColor(AppTheme.TEXT_WEAK)
      }
      .width('100%')
      .padding({
        left: AppTheme.PAD_PAGE,
        right: AppTheme.PAD_PAGE,
        top: AppTheme.PAD_TOP - 8,
        bottom: 10
      })

      Scroll() {
        Column() {
          // ---- Hero 文案 ----
          Text('会自己长记忆的')
            .fontSize(AppTheme.FS_HERO)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.TEXT)
            .width('100%')
          Text('AI 智能伙伴')
            .fontSize(AppTheme.FS_HERO)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.ACCENT)
            .width('100%')

          // ---- 此刻心境：光点 + 一句话（把「她的感觉」从图标变成表达）----
          Row() {
            Circle()
              .width(8)
              .height(8)
              .fill(this.store.snapshot.moodText.length > 0
                ? this.store.snapshot.moodColor()
                : AppTheme.SUCCESS)
            Text(this.store.snapshot.moodSentence())
              .fontSize(AppTheme.FS_BODY - 1)
              .fontColor(AppTheme.TEXT_SUB)
              .lineHeight(21)
              .margin({ left: 8 })
              .layoutWeight(1)
          }
          .width('100%')
          .margin({ top: 18 })

          // ---- 三个指标卡片（响应式）----
          Row() {
            this.metric(0)
            Text('').width(12)
            this.metric(1)
            Text('').width(12)
            this.metric(2)
          }
          .width('100%')
          .margin({ top: AppTheme.GAP_SECTION })
          .padding({
            left: AppTheme.PAD_CARD,
            right: AppTheme.PAD_CARD,
            top: 20,
            bottom: 20
          })
          .backgroundColor(AppTheme.BG_SOFT)
          .borderRadius(AppTheme.RADIUS)

          // ---- 三个大入口卡片（1×3 垂直布局） ----
          Column() {
            this.entryCard('状态', '内在时间、醒睡与这一刻的心境', '◌', 1)
            Text('').height(14)
            this.entryCard('神经图谱', '可视化大脑网络与情绪链接', '◉', 0)
            Text('').height(14)
            this.entryCard('智能体', '自主执行目标与决策工作台', '⚙', 2)
          }
          .width('100%')
          .margin({ top: AppTheme.GAP_SECTION })

          // ---- 她的世界：全功能二级页入口（2026-12-01 接入内核）----
          this.groupTitle('她的世界')

          Column() {
            Row() {
              this.miniCell('本子', '◌', 'pages/notebook/Page')
              Text('').width(10)
              this.miniCell('画作', '◉', 'pages/drawings/Page')
              Text('').width(10)
              this.miniCell('资料库', '▤', 'pages/library/Page')
            }
            .width('100%')
            .margin({ bottom: 14 })

            Row() {
              this.miniCell('她', '☺', 'pages/sessions/Page')
              Text('').width(10)
              this.miniCell('计划', '◷', 'pages/schedule/Page')
              Text('').width(10)
              this.miniCell('睡眠', '◐', 'pages/sleep/Page')
            }
            .width('100%')
          }
          .width('100%')

          // ---- 底部说明（只说会留下记忆，不解释连接状态）----
          Text('聊过的内容会自动留下来，下次打开还在。')
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_SUB)
            .lineHeight(20)
            .width('100%')
            .margin({ top: 26 })

          Text('基于 HarmonyOS 的智能伙伴应用「宥枢」 · ArkTS / ArkUI')
            .fontSize(12)
            .fontColor(AppTheme.TEXT_WEAK)
            .width('100%')
            .margin({ top: 10, bottom: 32 })
        }
        .width('100%')
        .padding({ left: AppTheme.PAD_PAGE, right: AppTheme.PAD_PAGE })
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.BG)
  }
}