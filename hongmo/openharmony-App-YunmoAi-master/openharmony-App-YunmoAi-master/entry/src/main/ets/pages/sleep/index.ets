import { AppTheme } from '../../common/theme/AppTheme'
import { KernelClient } from '../../core/kernel/KernelClient'

/**
 * 睡眠 —— 控制她的醒睡（POST /api/sleep / wake / muse/now）。
 * 连不上内核时按钮置灰并提示，不白屏。
 */
@Component
export struct SleepComponent {
  @State busy: boolean = false
  @State hint: string = ''

  private async run(action: number): Promise<void> {
    // 0 = 哄睡 1 = 唤醒 2 = 此刻想想
    if (this.busy) {
      return
    }
    this.busy = true
    this.hint = ''
    let ok: boolean = false
    if (action === 0) {
      ok = await KernelClient.sleep()
    } else if (action === 1) {
      ok = await KernelClient.wake()
    } else {
      ok = await KernelClient.museNow()
    }
    if (!ok) {
      this.hint = '连不上内核，这次没做成。请确认电脑上的宥枢已启动。'
    } else {
      this.hint = action === 0 ? '哄她睡下了。' : action === 1 ? '把她唤醒了。' : '她开始此刻想想。'
    }
    this.busy = false
  }

  @Builder
  actionCard(title: string, desc: string, icon: string, action: number) {
    Column() {
      Text(icon)
        .fontSize(30)
        .fontColor(AppTheme.ACCENT)
        .width('100%')
        .alignSelf(ItemAlign.Start)
      Text(title)
        .fontSize(AppTheme.FS_SECTION - 4)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.TEXT)
        .width('100%')
        .margin({ top: 14 })
      Text(desc)
        .fontSize(AppTheme.FS_CAPTION)
        .fontColor(AppTheme.TEXT_SUB)
        .lineHeight(19)
        .width('100%')
        .margin({ top: 5 })
    }
    .layoutWeight(1)
    .padding(AppTheme.PAD_CARD)
    .backgroundColor(AppTheme.SURFACE)
    .borderRadius(AppTheme.RADIUS)
    .border({ width: 0.5, color: AppTheme.LINE })
    .onClick(() => {
      this.run(action)
    })
  }

  build() {
    Column() {
      Text('睡眠')
        .fontSize(AppTheme.FS_TITLE + 4)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppTheme.TEXT)
        .width('100%')
        .padding({
          left: AppTheme.PAD_PAGE,
          right: AppTheme.PAD_PAGE,
          top: AppTheme.PAD_TOP,
          bottom: 20
        })

      Scroll() {
        Column() {
          Text('她的醒睡由真实时间推动：困了会睡，睡觉时把白天的事整理定型。')
            .fontSize(AppTheme.FS_BODY - 1)
            .fontColor(AppTheme.TEXT_SUB)
            .lineHeight(23)
            .width('100%')
            .margin({ bottom: AppTheme.GAP_SECTION })

          Row() {
            this.actionCard('哄睡', '让她提前睡下，醒来时记忆已整理', '◐', 0)
            Text('').width(12)
            this.actionCard('唤醒', '把她叫醒，继续白天的事', '☀', 1)
          }
          .width('100%')

          Row() {
            this.actionCard('此刻想想', '不弹出对话，让她静默沉淀一会儿', '✎', 2)
            Text('').width(12)
            // 占位，保持两列对称
            Column() {}
              .layoutWeight(1)
          }
          .width('100%')
          .margin({ top: 14 })

          if (this.hint.length > 0) {
            Text(this.hint)
              .fontSize(AppTheme.FS_CAPTION)
              .fontColor(this.hint.indexOf('连不上') >= 0 ? AppTheme.WARN : AppTheme.SUCCESS)
              .width('100%')
              .margin({ top: 24 })
          }

          Text('另：在设置页打开「永不疲劳」，她就不再需要睡觉')
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_WEAK)
            .width('100%')
            .margin({ top: 26, bottom: 32 })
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