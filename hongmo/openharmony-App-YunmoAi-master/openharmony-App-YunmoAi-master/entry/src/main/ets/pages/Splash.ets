import { router } from '@kit.ArkUI';
import { AppTheme } from '../common/theme/AppTheme';

/** 启动页 —— 白底、品牌头像、大字标题，与主体界面同一套设计语言 */
@Entry
@Component
struct SplashPage {

  pageTransition() {
    PageTransitionEnter({ type: RouteType.Push, duration: 1000 })
      .slide(SlideEffect.Right)
    PageTransitionEnter({ type: RouteType.Pop, duration: 1000 })
      .slide(SlideEffect.Left)
    PageTransitionExit({ type: RouteType.Push, duration: 1000 })
      .slide(SlideEffect.Left)
    PageTransitionExit({ type: RouteType.Pop, duration: 1000 })
      .slide(SlideEffect.Right)
  }

  @State message: string = '宥枢';

  aboutToAppear() {
    setTimeout(() => {
      router.replaceUrl({ url: 'pages/Index' });
    }, 0)
  }

  build() {
    RelativeContainer() {
      Column() {
        Image($r('app.media.ic_launcher'))
          .width(112)
          .height(112)
          .borderRadius(26)
        Text('宥枢')
          .fontSize(32)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.TEXT)
          .margin({ top: 26 })
        Text('会自己长记忆的 AI 伙伴')
          .fontSize(15)
          .fontColor(AppTheme.TEXT_SUB)
          .margin({ top: 8 })
        Text('基于 HarmonyOS')
          .fontSize(12)
          .fontColor(AppTheme.TEXT_WEAK)
          .margin({ top: 40 })
      }
      .alignSelf(ItemAlign.Center)
      .alignRules({
        center: { anchor: '__container__', align: VerticalAlign.Center },
        middle: { anchor: '__container__', align: HorizontalAlign.Center }
      })
    }
    .height('100%')
    .width('100%')
    .backgroundColor(AppTheme.BG)
  }
}
