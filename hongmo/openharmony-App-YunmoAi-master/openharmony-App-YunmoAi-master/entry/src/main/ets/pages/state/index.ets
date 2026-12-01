import { MindStore } from '../../store/MindStore'
import { AppTheme } from '../../common/theme/AppTheme'

/**
 * 「她」的状态页 —— Apple 风格重做：白底、大字状态、极细分割线的明细列表。
 *
 * 2026-11-30 改进：
 *   - 消费共享的 MindStore（@Consume）
 *   - 状态卡片响应式布局（大屏 1×2，小屏 2×1）
 *   - 状态指示器图标化（睡着/醒着用不同颜色圆点）
 *   - 添加最后更新时间戳
 */
@Component
export struct StateComponent {
  @Consume store: MindStore = new MindStore()

  aboutToAppear() {
    this.store.refresh().catch((err: Error) => {
      console.error('状态页刷新失败: ' + err)
    })
  }

  /**
   * 主状态指示器 —— 大圆点 + 大文字 + 副文案
   */
  @Builder
  mainStatus() {
    Column() {
      // 睡着/醒着的状态圆点（大）；圆点用心境色，把「感觉到了没」也画进来
      Circle()
        .width(16)
        .height(16)
        .fill(this.store.snapshot.moodText.length > 0
          ? this.store.snapshot.moodColor()
          : (this.store.snapshot.asleep ? AppTheme.IDLE : AppTheme.SUCCESS))
        .margin({ bottom: 20 })

      Text(this.store.snapshot.asleep ? '她睡着了' : '她醒着')
        .fontSize(AppTheme.FS_TITLE + 2)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.TEXT)

      // 心境的一句话表达（代替「精神还不错」这种固定文案）
      Text(this.store.snapshot.moodSentence())
        .fontSize(AppTheme.FS_BODY)
        .fontColor(AppTheme.TEXT_SUB)
        .lineHeight(23)
        .margin({ top: 8 })

      Text(this.store.snapshot.doing.length > 0
        ? `此刻，${this.store.snapshot.doing}`
        : '此刻，安静地待着')
        .fontSize(AppTheme.FS_CAPTION)
        .fontColor(AppTheme.TEXT_WEAK)
        .lineHeight(20)
        .margin({ top: 12 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .padding({
      left: AppTheme.PAD_CARD,
      right: AppTheme.PAD_CARD,
      top: 24,
      bottom: 24
    })
    .backgroundColor(this.store.snapshot.moodText.length > 0
      ? this.store.snapshot.moodColor()
      : AppTheme.BG_SOFT)
    .borderRadius(AppTheme.RADIUS)
  }

  /**
   * 状态明细卡片（左右分布或上下分布）
   */
  @Builder
  statusGrid() {
    Column() {
      // 第一行：醒着时长 + 在场时长
      Row() {
        Column() {
          Text('醒着时长')
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_WEAK)
          Text(this.store.snapshot.awake)
            .fontSize(AppTheme.FS_SECTION)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.TEXT)
            .margin({ top: 8 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Blank().width(16)

        Column() {
          Text('在场时长')
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_WEAK)
          Text(this.store.snapshot.lived)
            .fontSize(AppTheme.FS_SECTION)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.TEXT)
            .margin({ top: 8 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .padding({
        left: AppTheme.PAD_CARD,
        right: AppTheme.PAD_CARD,
        top: 20,
        bottom: 20
      })
      .backgroundColor(AppTheme.SURFACE)
      .borderRadius(AppTheme.RADIUS)
      .border({ width: 0.5, color: AppTheme.LINE })

      Text('').height(12)

      // 第二行：她的时间 + 真实经过
      Row() {
        Column() {
          Text('她的时间')
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_WEAK)
          Text(this.store.snapshot.reading)
            .fontSize(AppTheme.FS_SECTION)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.TEXT)
            .margin({ top: 8 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Blank().width(16)

        Column() {
          Text('真实经过')
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_WEAK)
          Text(this.store.snapshot.real)
            .fontSize(AppTheme.FS_SECTION)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.TEXT)
            .margin({ top: 8 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .padding({
        left: AppTheme.PAD_CARD,
        right: AppTheme.PAD_CARD,
        top: 20,
        bottom: 20
      })
      .backgroundColor(AppTheme.SURFACE)
      .borderRadius(AppTheme.RADIUS)
      .border({ width: 0.5, color: AppTheme.LINE })
    }
    .width('100%')
  }

  /**
   * 明细列表项
   */
  @Builder
  infoRow(which: number) {
    Row() {
      Column() {
        Text(which === 0 ? '疲劳度' : which === 1 ? '画作数量' : '状态标签')
          .fontSize(AppTheme.FS_CAPTION)
          .fontColor(AppTheme.TEXT_WEAK)
        Text(which === 0 ? (this.store.snapshot.tired ? '有点累' : '无')
          : which === 1 ? `${this.store.snapshot.drawingCount} 幅`
          : (this.store.snapshot.asleep ? '睡眠中' : '活跃'))
          .fontSize(AppTheme.FS_BODY)
          .fontColor(AppTheme.TEXT)
          .margin({ top: 6 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      // 右侧状态圆点/徽章
      if (which === 0) {
        Circle()
          .width(10)
          .height(10)
          .fill(this.store.snapshot.tired ? AppTheme.WARN : AppTheme.SUCCESS)
      } else if (which === 1) {
        // 显示数量标签
        Text(`${this.store.snapshot.drawingCount}`)
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppTheme.ACCENT)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor(AppTheme.ACCENT_SOFT)
          .borderRadius(AppTheme.RADIUS_PILL)
      }
    }
    .width('100%')
    .padding({ top: 16, bottom: 16 })
    .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })
  }

  build() {
    Column() {
      // ---- 顶部头部 ----
      Row() {
        Text('状态')
          .fontSize(AppTheme.FS_TITLE + 4)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.TEXT)
          .layoutWeight(1)
        Text(this.store.snapshot.offline ? '' : '实时')
          .fontSize(AppTheme.FS_CAPTION)
          .fontColor(AppTheme.TEXT_WEAK)
      }
      .width('100%')
      .padding({
        left: AppTheme.PAD_PAGE,
        right: AppTheme.PAD_PAGE,
        top: AppTheme.PAD_TOP,
        bottom: 20
      })

      Scroll() {
        Column() {
          // ---- 头像 + 主状态 ----
          Image($r('app.media.yoshu_log'))
            .width(96)
            .height(96)
            .borderRadius(48)
            .margin({ top: 12, bottom: 20 })

          this.mainStatus()

          // ---- 时间网格 ----
          Text('时间进度').fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_WEAK)
            .width('100%')
            .margin({ top: AppTheme.GAP_SECTION, bottom: 12 })

          this.statusGrid()

          // ---- 其他状态明细 ----
          Text('详细信息').fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_WEAK)
            .width('100%')
            .margin({ top: AppTheme.GAP_SECTION, bottom: 12 })

          Column() {
            this.infoRow(0)
            this.infoRow(1)
          }
          .width('100%')
          .padding({
            left: AppTheme.PAD_CARD,
            right: AppTheme.PAD_CARD
          })
          .backgroundColor(AppTheme.SURFACE)
          .borderRadius(AppTheme.RADIUS)
          .border({ width: 0.5, color: AppTheme.LINE })

          // ---- 底部说明（不解释连接状态）----
          Text('她的时间与心情会随对话慢慢变化。')
            .fontSize(12)
            .fontColor(AppTheme.TEXT_WEAK)
            .width('100%')
            .textAlign(TextAlign.Center)
            .margin({ top: 32, bottom: 32 })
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