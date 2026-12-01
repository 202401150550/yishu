import { MindStore } from '../../store/MindStore'
import { AppTheme } from '../../common/theme/AppTheme'
import { ChatMessage } from '../../core/model/MindModels'

/**
 * 对话页 —— Apple 风格重做：白底、浅灰助手气泡、品牌色用户气泡、
 * 胶囊输入框与圆形发送按钮。去掉原来的深紫背景和三色气泡。
 *
 * 2026-11-30 改进：
 *   - 消费共享的 MindStore（@Consume）
 *   - 状态指示器改为紧凑形式（圆点 + 文字缩小）
 *   - 添加加载态视觉反馈（发送中显示 "·" 且按钮 disabled）
 */
@Component
export struct ChatComponent {
  @Consume store: MindStore = new MindStore()
  private listScroller: Scroller = new Scroller()

  aboutToAppear() {
    this.store.refresh().catch((err: Error) => {
      console.error('对话页刷新失败: ' + err)
    })
    if (this.store.messages.length === 0) {
      this.store.messages.push(
        new ChatMessage('welcome', 'assistant',
          '你好，我是宥枢。我有一套会自己长记忆的神经网络，'
          + '会记得我们聊过什么，也有自己的时间——会醒、会困、会睡。')
      )
    }
  }

  @Builder
  messageItem(msg: ChatMessage) {
    Row() {
      if (msg.role === 'user') {
        Blank()
      }
      Text(msg.content)
        .fontSize(AppTheme.FS_BODY)
        .fontColor(msg.role === 'user'
          ? AppTheme.TEXT_ON_ACCENT
          : (msg.isError ? AppTheme.WARN : AppTheme.TEXT))
        .lineHeight(23)
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .backgroundColor(msg.role === 'user'
          ? AppTheme.ACCENT : AppTheme.FILL)
        .borderRadius(18)
        .constraintSize({ maxWidth: '80%' })
      if (msg.role === 'assistant') {
        Blank()
      }
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
  }

  private statusText(): string {
    if (!this.store.engine.configured) {
      return '未配置模型'
    }
    if (this.store.engine.reachable) {
      return '内核在线'
    }
    return ''
  }

  build() {
    Column() {
      // ---- 固定头部 ----
      Row() {
        Text('对话')
          .fontSize(AppTheme.FS_TITLE + 4)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.TEXT)
          .layoutWeight(1)
        Row() {
          Circle()
            .width(6)
            .height(6)
            .fill(this.store.engine.reachable ? AppTheme.SUCCESS : AppTheme.IDLE)
          Text(this.statusText())
            .fontSize(11)
            .fontColor(AppTheme.TEXT_SUB)
            .margin({ left: 6 })
        }
        .padding({ left: 10, right: 10, top: 7, bottom: 7 })
        .backgroundColor(AppTheme.FILL)
        .borderRadius(AppTheme.RADIUS_PILL)
      }
      .width('100%')
      .padding({
        left: AppTheme.PAD_PAGE,
        right: AppTheme.PAD_PAGE,
        top: AppTheme.PAD_TOP,
        bottom: 18
      })

      // ---- 消息列表 ----
      Scroll(this.listScroller) {
        Column() {
          if (this.store.messages.length === 0) {
            Text('开始对话')
              .fontSize(AppTheme.FS_CAPTION)
              .fontColor(AppTheme.TEXT_WEAK)
              .width('100%')
              .textAlign(TextAlign.Center)
              .margin({ top: 32 })
          } else {
            ForEach(this.store.messages, (msg: ChatMessage) => {
              this.messageItem(msg)
            }, (msg: ChatMessage) => msg.id)
          }
          if (this.store.sending) {
            Text('她正在想…')
              .fontSize(AppTheme.FS_CAPTION)
              .fontColor(AppTheme.TEXT_WEAK)
              .margin({ top: 12, left: 4 })
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .width('100%')
      .padding({ left: AppTheme.PAD_PAGE, right: AppTheme.PAD_PAGE })

      // ---- 输入区：胶囊 + 圆形按钮 ----
      Row() {
        TextInput({ text: this.store.input, placeholder: '和她说点什么…' })
          .layoutWeight(1)
          .height(48)
          .fontSize(AppTheme.FS_BODY)
          .fontColor(AppTheme.TEXT)
          .placeholderColor(AppTheme.TEXT_WEAK)
          .backgroundColor(AppTheme.FILL)
          .borderRadius(24)
          .padding({ left: 18, right: 18 })
          .onChange((value: string) => {
            this.store.input = value
          })
          .onSubmit((_enterKey: EnterKeyType) => {
            if (!this.store.sending && this.store.input.trim().length > 0) {
              this.store.send(this.store.input)
            }
          })

        Button() {
          Text(this.store.sending ? '·' : '↑')
            .fontSize(22)
            .fontColor(AppTheme.TEXT_ON_ACCENT)
        }
        .width(48)
        .height(48)
        .backgroundColor(AppTheme.ACCENT)
        .borderRadius(24)
        .margin({ left: 10 })
        .enabled(!this.store.sending && this.store.input.trim().length > 0)
        .opacity(this.store.sending || this.store.input.trim().length === 0 ? 0.5 : 1)
        .onClick(() => {
          if (!this.store.sending && this.store.input.trim().length > 0) {
            this.store.send(this.store.input)
          }
        })
      }
      .width('100%')
      .padding({
        left: AppTheme.PAD_PAGE,
        right: AppTheme.PAD_PAGE,
        top: 12,
        bottom: 24
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppTheme.BG)
  }
}