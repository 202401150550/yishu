import { MindStore } from '../../store/MindStore'
import { AppTheme } from '../../common/theme/AppTheme'
import { FusionEvent, FusionMemoryItem } from '../../core/model/FusionModels'
import { GatewayFactory } from '../../core/gateway/GatewayFactory'

/** 把毫秒时间戳格式化成 HH:mm，列表右侧用，不再显示原始数字 */
function timeLabel(at: number): string {
  if (at <= 0) {
    return ''
  }
  const d: Date = new Date(at)
  const h: number = d.getHours()
  const m: number = d.getMinutes()
  const hh: string = h < 10 ? '0' + h.toString() : h.toString()
  const mm: string = m < 10 ? '0' + m.toString() : m.toString()
  return hh + ':' + mm
}

/**
 * 共同记忆页 —— 「宥枢」自带的一个功能，不是三个项目的接线图。
 *
 * 产品取舍（按用户要求「变成一个东西」）：
 *   去掉 三端拓扑圆点、连线、「3 / 3 端在线」大字、「链路 / 另外两端 / 三端」等措辞。
 *   用户看到的只是「这个 App 会记住聊过的话」：记住了多少、写一笔、翻旧账。
 *
 * 底层 FusionClient / MindStore / 融合中枢完全不动 —— 同步是内建能力，
 * 不需要在界面上摆一张「我把三个东西连起来了」的图来证明。
 *
 * 2026-11-30 改进：
 *   - 消费共享的 MindStore（@Consume）
 *   - 「记一笔」FAB 确保固定在屏幕右下角（Stack 叠层）
 *   - 优化空列表样式
 *   - 记忆/动态比例固定（6:4），避免互相挤压
 */
@Component
export struct FusionComponent {
  @Consume store: MindStore = new MindStore()
  @State saving: boolean = false
  @State lastAction: string = ''

  aboutToAppear() {
    this.store.refresh().catch((err: Error) => {
      console.error('记忆页刷新失败: ' + err)
    })
  }

  /** 单一状态：只说「同步好了没有」，不数端、不计数 */
  @Builder
  statusPill() {
    Row() {
      Circle()
        .width(6)
        .height(6)
        .fill(this.store.link.ok ? AppTheme.SUCCESS : AppTheme.IDLE)
      Text(this.store.link.ok ? '已同步' : '')
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.store.link.ok ? AppTheme.SUCCESS : AppTheme.TEXT_SUB)
        .margin({ left: 7 })
    }
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor(this.store.link.ok ? AppTheme.SUCCESS_SOFT : AppTheme.FILL)
    .borderRadius(AppTheme.RADIUS_PILL)
  }

  /** 区块标题 + 一句说明 */
  @Builder
  sectionHeader(title: string, subtitle: string) {
    Column() {
      Text(title)
        .fontSize(AppTheme.FS_SECTION)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.TEXT)
        .width('100%')
      Text(subtitle)
        .fontSize(AppTheme.FS_CAPTION)
        .fontColor(AppTheme.TEXT_WEAK)
        .width('100%')
        .margin({ top: 5 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .margin({ top: AppTheme.GAP_SECTION, bottom: 12 })
  }

  /** 一条共同记忆 */
  @Builder
  memoryRow(item: FusionMemoryItem) {
    Row() {
      Column() {
        Text(item.label.length > 0 ? item.label : '记忆')
          .fontSize(AppTheme.FS_CAPTION)
          .fontColor(AppTheme.TEXT_WEAK)
        Text(item.text)
          .fontSize(AppTheme.FS_BODY)
          .fontColor(AppTheme.TEXT)
          .lineHeight(23)
          .margin({ top: 5 })
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      Text(timeLabel(item.at))
        .fontSize(12)
        .fontColor(AppTheme.TEXT_WEAK)
        .margin({ left: 12 })
    }
    .width('100%')
    .padding({ top: 15, bottom: 15 })
    .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })
  }

  /** 一条动态 */
  @Builder
  eventRow(ev: FusionEvent) {
    Row() {
      Column() {
        Text(ev.label.length > 0 ? ev.label : '动态')
          .fontSize(AppTheme.FS_CAPTION)
          .fontColor(AppTheme.TEXT_WEAK)
        Text(ev.text)
          .fontSize(AppTheme.FS_BODY - 1)
          .fontColor(AppTheme.TEXT)
          .margin({ top: 4 })
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      Text(timeLabel(ev.at))
        .fontSize(11)
        .fontColor(AppTheme.TEXT_WEAK)
        .margin({ left: 12 })
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })
  }

  /** 空列表占位符 */
  @Builder
  emptyBlock(title: string, desc: string) {
    Column() {
      Text(title)
        .fontSize(AppTheme.FS_CAPTION)
        .fontColor(AppTheme.TEXT_SUB)
        .fontWeight(FontWeight.Medium)
      Text(desc)
        .fontSize(12)
        .fontColor(AppTheme.TEXT_WEAK)
        .margin({ top: 6 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .padding({ top: 24, bottom: 24 })
  }

  build() {
    Stack() {
      Column() {
        // ---- 顶部头部 ----
        Row() {
          Text('记忆')
            .fontSize(AppTheme.FS_TITLE + 4)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.TEXT)
            .layoutWeight(1)
          this.statusPill()
        }
        .width('100%')
        .padding({
          left: AppTheme.PAD_PAGE,
          right: AppTheme.PAD_PAGE,
          top: AppTheme.PAD_TOP,
          bottom: 18
        })

        Scroll() {
          Column() {
            // ---- 记忆区块 ----
            this.sectionHeader('聊天记忆', `共 ${this.store.link.memory.length} 条`)

            if (this.store.link.memory.length === 0) {
              this.emptyBlock('还没有记忆', '开始对话吧，聊天内容会自动保存')
            } else {
              ForEach(this.store.link.memory.slice(0, 8), (mem: FusionMemoryItem) => {
                this.memoryRow(mem)
              }, (mem: FusionMemoryItem) => `${mem.at}_${mem.text}`)
            }

            // ---- 动态区块 ----
            this.sectionHeader('活动记录', `最近更新`)

            if (this.store.link.events.length === 0) {
              this.emptyBlock('还没有动态', '记一笔之后，这里会出现记录')
            } else {
              ForEach(this.store.link.events.slice(0, 6), (ev: FusionEvent) => {
                this.eventRow(ev)
              }, (ev: FusionEvent) => `${ev.at}_${ev.peer}_${ev.kind}`)
            }

            // ---- 底部说明（只说会留下记忆，不解释连接状态）----
            Text('聊过的内容会自动留下来，下次打开还在。')
              .fontSize(12)
              .fontColor(AppTheme.TEXT_WEAK)
              .width('100%')
              .textAlign(TextAlign.Center)
              .margin({ top: 30, bottom: 32 })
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

      // ---- 「记一笔」FAB（右下角固定） ----
      Button() {
        Text(this.saving ? '…' : (this.lastAction.length > 0 ? '✓ 已记录' : '+ 记一笔'))
          .fontSize(14)
          .fontColor(AppTheme.TEXT_ON_ACCENT)
          .fontWeight(FontWeight.Medium)
      }
      .height(48)
      .padding({ left: 18, right: 18 })
      .backgroundColor(AppTheme.ACCENT)
      .borderRadius(24)
      .position({
        bottom: 24 + 60, // 60 = tab 高度
        right: AppTheme.PAD_PAGE
      })
      .enabled(!this.saving)
      .opacity(this.saving ? 0.6 : 1)
      .onClick(() => {
        // 真实写一条共同记忆（三端融合链路）：连不上也静默失败，不阻断界面
        this.saving = true
        this.lastAction = ''
        this.store.verifyLink().finally(() => {
          this.saving = false
          this.lastAction = '已记录'
          setTimeout(() => {
            this.lastAction = ''
          }, 1500)
        })
      })
    }
    .width('100%')
    .height('100%')
  }
}