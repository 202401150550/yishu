import { MindStore } from '../../store/MindStore'
import { AppTheme } from '../../common/theme/AppTheme'
import { MindRegion, MindEmotion } from '../../core/model/MindModels'

/**
 * 神经图谱页 —— 真实数据驱动版（2026-11-29 重做）。
 *
 * 上一版的问题（用户当场指出）：中心是纯色圆、外围是写死的
 * ForEach([0,60,120,180,240,300]) 六个灰点，18/27/3 也是演示数值 ——
 * 整页从图到数字都是模拟的，还标着「结构示意」。
 *
 * 现在这一版全部来自内核 GET /api/graph 的真实字段：
 *   - 每个节点  = regions 里一个真实脑区（name / role / innate / from）
 *   - 每条连线  = regions.from 形成的真实生长关系（如 海马 → 杏仁核）
 *   - 三个数字  = 真实脑区数 / 真实连接数 / 真实情绪维度数
 *   - 下方清单  = 逐个脑区的真实名字、职责、由谁生长而来
 *   - 如实标注  = 神经元 0、隧道 0（内核尚未学习，不再拿演示数补齐）
 *
 * 这是手机 App 里的 ArkUI 原生页面，编译进 HAP，不是电脑网页。
 *
 * 注意：ArkUI 的 @Builder 对基本类型是「按值传参」，
 * 布局数据一律放在 @State 数组里、在 @Builder 内部读，避免异步刷新后停在 0。
 */

/** 一个画在画布上的真实脑区节点（坐标由 regions 数量算出来） */
interface GraphNode {
  key: string
  name: string
  role: string
  innate: boolean
  fromName: string
  x: number
  y: number
}

/** 一条真实生长连线（由 regions.from 推出） */
interface GraphLink {
  key: string
  mx: number
  my: number
  len: number
  angle: number
}

/** 一个漂浮粒子（固定散点位置，随 particleOn 轻微移动 + 明暗呼吸；数量设上限防掉帧） */
interface GraphParticle {
  key: string
  x: number
  y: number
}

/** 粒子散点：围绕图谱中心、避开核心位置，共 10 个（轻量，动画仅 translate+opacity） */
const PARTICLES: GraphParticle[] = [
  { key: 'p1', x: -108, y: -44 },
  { key: 'p2', x: -72, y: 96 },
  { key: 'p3', x: 30, y: -120 },
  { key: 'p4', x: 112, y: 40 },
  { key: 'p5', x: 78, y: -86 },
  { key: 'p6', x: -128, y: 20 },
  { key: 'p7', x: 50, y: 118 },
  { key: 'p8', x: -35, y: -104 },
  { key: 'p9', x: 118, y: -22 },
  { key: 'p10', x: -92, y: 60 },
]

@Component
export struct MindGraphComponent {
  @Consume store: MindStore = new MindStore()
  @State nodes: GraphNode[] = []
  @State links: GraphLink[] = []
  /** 全局呼吸相位：光核 + 节点脉冲共用（由 interval 周期翻转，每次翻转触发过渡动画） */
  @State pulseOn: boolean = false
  /** 连线传导光相位：光点沿隧道/from 连线滑动 */
  @State dotOn: boolean = false
  /** 粒子漂浮相位：轻微偏移 + 明暗呼吸 */
  @State particleOn: boolean = false
  /** 最近点按的节点 key（用于涟漪反馈） */
  @State tapped: string = ''
  /** 动效开关：关 = 静态降级（减少动态效果） */
  @State motion: boolean = true
  private breatheTimer: number = -1
  private dotTimer: number = -1
  private particleTimer: number = -1
  private tapTimer: number = -1

  aboutToAppear() {
    this.store.refresh().then(() => {
      this.rebuild()
    }).catch((err: Error) => {
      console.error('图谱页刷新失败: ' + err)
    })
    this.startAnim()
  }

  aboutToDisappear() {
    this.stopAnim()
    if (this.tapTimer >= 0) {
      clearTimeout(this.tapTimer)
      this.tapTimer = -1
    }
  }

  /** 启动循环动画：两个 interval 分别翻转呼吸相位与传导光相位 */
  private startAnim(): void {
    if (!this.motion) {
      return
    }
    this.breatheTimer = setInterval(() => {
      this.pulseOn = !this.pulseOn
    }, 1600)
    this.dotTimer = setInterval(() => {
      this.dotOn = !this.dotOn
    }, 2400)
    this.particleTimer = setInterval(() => {
      this.particleOn = !this.particleOn
    }, 2000)
  }

  private stopAnim(): void {
    if (this.breatheTimer >= 0) {
      clearInterval(this.breatheTimer)
      this.breatheTimer = -1
    }
    if (this.dotTimer >= 0) {
      clearInterval(this.dotTimer)
      this.dotTimer = -1
    }
    if (this.particleTimer >= 0) {
      clearInterval(this.particleTimer)
      this.particleTimer = -1
    }
    this.pulseOn = false
    this.dotOn = false
    this.particleOn = false
  }

  /** 动效开关：关掉时停表并复位相位，回到静态 */
  private toggleMotion(): void {
    this.motion = !this.motion
    if (this.motion) {
      this.startAnim()
    } else {
      this.stopAnim()
    }
  }

  /** 点按节点：记录涟漪目标，1.5s 后复位 */
  private tapNode(key: string): void {
    this.tapped = key
    if (this.tapTimer >= 0) {
      clearTimeout(this.tapTimer)
    }
    this.tapTimer = setTimeout(() => {
      this.tapped = ''
    }, 1500)
  }

  /** 真实脑区 → 极坐标布局；真实 from → 连线中点/长度/角度 */
  private rebuild(): void {
    const regions: MindRegion[] = this.store.snapshot.regions
    const nodes: GraphNode[] = []
    const links: GraphLink[] = []
    const radius: number = 100
    const count: number = regions.length

    for (let i = 0; i < count; i++) {
      const deg: number = -90 + i * 360 / count
      const rad: number = deg * Math.PI / 180
      let fromName: string = ''
      if (regions[i].fromKey.length > 0) {
        for (let j = 0; j < count; j++) {
          if (regions[j].key === regions[i].fromKey) {
            fromName = regions[j].name
            break
          }
        }
      }
      const node: GraphNode = {
        key: regions[i].key,
        name: regions[i].name,
        role: regions[i].role,
        innate: regions[i].innate,
        fromName: fromName,
        x: radius * Math.cos(rad),
        y: radius * Math.sin(rad),
      }
      nodes.push(node)
    }

    for (let i = 0; i < count; i++) {
      if (regions[i].fromKey.length === 0) {
        continue
      }
      for (let j = 0; j < count; j++) {
        if (regions[j].key !== regions[i].fromKey) {
          continue
        }
        const dx: number = nodes[i].x - nodes[j].x
        const dy: number = nodes[i].y - nodes[j].y
        const link: GraphLink = {
          key: regions[j].key + '_' + regions[i].key,
          mx: (nodes[i].x + nodes[j].x) / 2,
          my: (nodes[i].y + nodes[j].y) / 2,
          len: Math.sqrt(dx * dx + dy * dy),
          angle: Math.atan2(dy, dx) * 180 / Math.PI,
        }
        links.push(link)
        break
      }
    }

    this.nodes = nodes
    this.links = links
  }

  @Builder
  graphCanvas() {
    Column() {
      Stack() {
        // ---- 三层柔和光晕（纯视觉，不冒充数据；中心随呼吸相位缓慢缩放）----
        Circle().width(230).height(230).fill(AppTheme.GRAPH_GLOW_1)
          .scale({ x: this.pulseOn ? 1.08 : 1.0, y: this.pulseOn ? 1.08 : 1.0 })
          .animation({ duration: 900, curve: Curve.EaseInOut })
        Circle().width(186).height(186).fill(AppTheme.GRAPH_GLOW_2)
          .scale({ x: this.pulseOn ? 0.95 : 1.0, y: this.pulseOn ? 0.95 : 1.0 })
          .animation({ duration: 900, curve: Curve.EaseInOut })
        Circle().width(146).height(146).fill(AppTheme.GRAPH_GLOW_3)

        // ---- 漂浮粒子：轻量点缀（缓慢小幅度移动 + 明暗呼吸，数量固定防掉帧）----
        ForEach(PARTICLES, (pt: GraphParticle) => {
          Circle()
            .width(this.particleOn ? 7 : 5)
            .height(this.particleOn ? 7 : 5)
            .fill(AppTheme.GRAPH_DOT)
            .opacity(this.particleOn ? 0.55 : 0.18)
            .translate({ x: pt.x + (this.particleOn ? 5 : 0), y: pt.y - (this.particleOn ? 5 : 0) })
            .animation({ duration: 1000, curve: Curve.EaseInOut })
        }, (pt: GraphParticle) => pt.key)

        // ---- 真实生长连线：数量 = 内核 regions.from 的条数；传导光点沿连线滑动 ----
        ForEach(this.links, (linkItem: GraphLink) => {
          Row() {
            // 传导光点：从线的起点滑到终点（rotate/translate 已把整条线摆到位，盒内 x 方向即连线方向）
            Circle().width(7).height(7).fill(AppTheme.GRAPH_DOT)
              .translate({ x: this.dotOn ? Math.max(0, linkItem.len - 7) : 0, y: 0 })
              .animation({ duration: 1200, curve: Curve.EaseInOut })
          }
          .width(linkItem.len)
          .height(2)
          .borderRadius(1)
          .backgroundColor(AppTheme.GRAPH_LINK)
          .rotate({ angle: linkItem.angle })
          .translate({ x: linkItem.mx, y: linkItem.my })
        }, (linkItem: GraphLink) => linkItem.key)

        // ---- 真实脑区节点：一个点对应 regions 里一个脑区；点了有涟漪 ----
        ForEach(this.nodes, (nodeItem: GraphNode) => {
          Column() {
            Stack() {
              // 涟漪层：点按后短暂放大 + 变亮，1.5s 后回落
              Circle()
                .width(nodeItem.innate ? 42 : 34)
                .height(nodeItem.innate ? 42 : 34)
                .fill(this.tapped === nodeItem.key ? AppTheme.GRAPH_NODE_HALO : AppTheme.GRAPH_GLOW_1)
                .opacity(this.tapped === nodeItem.key ? 1 : 0)
                .scale({ x: this.tapped === nodeItem.key ? 1.15 : 1.0, y: this.tapped === nodeItem.key ? 1.15 : 1.0 })
                .animation({ duration: 480, curve: Curve.EaseOut, iterations: 1 })
              Circle()
                .width(nodeItem.innate ? 30 : 22)
                .height(nodeItem.innate ? 30 : 22)
                .fill(nodeItem.innate ? AppTheme.GRAPH_NODE_HALO : AppTheme.GRAPH_NODE_HALO_ALT)
                .scale({ x: this.pulseOn ? 1.14 : 1.0, y: this.pulseOn ? 1.14 : 1.0 })
                .animation({ duration: 900, curve: Curve.EaseInOut })
              Circle()
                .width(nodeItem.innate ? 14 : 9)
                .height(nodeItem.innate ? 14 : 9)
                .fill(nodeItem.innate ? AppTheme.ACCENT : AppTheme.SUCCESS)
            }
            .width(30)
            .height(30)
            Text(nodeItem.name)
              .fontSize(10)
              .fontColor(AppTheme.TEXT_SUB)
              .maxLines(1)
              .margin({ top: 3 })
          }
          .width(76)
          .alignItems(HorizontalAlign.Center)
          .translate({ x: nodeItem.x, y: nodeItem.y })
          .onClick(() => {
            this.tapNode(nodeItem.key)
          })
        }, (nodeItem: GraphNode) => nodeItem.key)

        // ---- 中心：我们自己的品牌插画 ----
        Stack() {
          Circle().width(94).height(94).fill(AppTheme.SURFACE)
          Image($r('app.media.yoshu_log'))
            .width(84)
            .height(84)
            .borderRadius(42)
        }
      }
      .width('100%')
      .height(290)

      // ---- 图例：说清楚颜色与连线分别代表内核里的什么 ----
      Row() {
        Row() {
          Circle().width(7).height(7).fill(AppTheme.ACCENT)
          Text('先天脑区')
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_SUB)
            .margin({ left: 6 })
        }
        Row() {
          Circle().width(7).height(7).fill(AppTheme.SUCCESS)
          Text('其他脑区')
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_SUB)
            .margin({ left: 6 })
        }
        .margin({ left: 18 })
        Text('连线 = 内核 from')
          .fontSize(AppTheme.FS_CAPTION)
          .fontColor(AppTheme.TEXT_WEAK)
          .margin({ left: 18 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Start)
      .padding({ left: AppTheme.PAD_CARD, right: AppTheme.PAD_CARD, bottom: 16 })

      // ---- 数据来源标注（连不上时安静降级，不解释）----
      if (this.store.snapshot.realGraph) {
        Text('数据来自内核 /api/graph · regions 与 psyche.emotions')
          .fontSize(AppTheme.FS_CAPTION)
          .fontColor(AppTheme.TEXT_WEAK)
          .width('100%')
          .padding({ left: AppTheme.PAD_CARD, right: AppTheme.PAD_CARD, bottom: 18 })
      }
    }
    .width('100%')
    .backgroundColor(AppTheme.BG_SOFT)
    .border({ width: 0.5, color: AppTheme.LINE })
    .borderRadius(AppTheme.RADIUS)
  }

  /** 三个真实读数：脑区 / 真实连接 / 情绪维度 */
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

  /** 一行真实脑区清单；数据在 @Builder 内部从 @State nodes 读，避免按值传参不刷新 */
  @Builder
  regionRow(which: number) {
    Row() {
      Column() {
        Text(this.nodes[which].name)
          .fontSize(AppTheme.FS_BODY)
          .fontColor(AppTheme.TEXT)
        Text(this.nodes[which].role)
          .fontSize(AppTheme.FS_CAPTION)
          .fontColor(AppTheme.TEXT_WEAK)
          .margin({ top: 3 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text(this.nodes[which].fromName.length > 0
        ? `由${this.nodes[which].fromName}生长`
        : (this.nodes[which].innate ? '先天' : '—'))
        .fontSize(AppTheme.FS_CAPTION)
        .fontColor(this.nodes[which].innate ? AppTheme.ACCENT : AppTheme.TEXT_WEAK)
    }
    .width('100%')
    .padding({ top: 13, bottom: 13 })
    .border({ width: { bottom: 0.5 }, color: AppTheme.LINE })
  }

  build() {
    Column() {
      Row() {
        Text('神经图谱')
          .fontSize(AppTheme.FS_TITLE + 4)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppTheme.TEXT)
          .layoutWeight(1)
        Row() {
          Circle()
            .width(6)
            .height(6)
            .fill(this.store.snapshot.realGraph ? AppTheme.SUCCESS : AppTheme.IDLE)
          Text(this.store.snapshot.realGraph ? '来自内核' : '')
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_SUB)
            .margin({ left: 6 })
        }
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .backgroundColor(AppTheme.FILL)
        .borderRadius(AppTheme.RADIUS_PILL)
        Text(this.motion ? '动效开' : '动效关')
          .fontSize(AppTheme.FS_CAPTION)
          .fontColor(this.motion ? AppTheme.ACCENT : AppTheme.TEXT_WEAK)
          .margin({ left: 10 })
          .onClick(() => {
            this.toggleMotion()
          })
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
          this.graphCanvas()

          Row() {
            this.metric(0)
            this.metric(1)
            this.metric(2)
          }
          .width('100%')
          .margin({ top: 26 })

          // 如实说明：内核还没学习，神经元/隧道是 0，不拿演示数冒充
          Text(`神经元 ${this.store.snapshot.sourceCount} · 隧道 ${this.store.snapshot.tunnelCount}`
            + '（内核尚未学习，如实显示，未用演示数值补齐）')
            .fontSize(AppTheme.FS_CAPTION)
            .fontColor(AppTheme.TEXT_WEAK)
            .width('100%')
            .margin({ top: 14 })

          Text('脑区与职责')
            .fontSize(AppTheme.FS_SECTION)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.TEXT)
            .width('100%')
            .margin({ top: AppTheme.GAP_SECTION, bottom: 6 })

          ForEach(this.nodes, (rowItem: GraphNode, idx: number) => {
            this.regionRow(idx)
          }, (rowItem: GraphNode) => rowItem.key)

          // 真实情绪维度：名字与当前值都来自 psyche.emotions
          Text('情绪维度')
            .fontSize(AppTheme.FS_SECTION)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppTheme.TEXT)
            .width('100%')
            .margin({ top: AppTheme.GAP_SECTION, bottom: 6 })

          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(this.store.snapshot.emotions, (emo: MindEmotion) => {
              Text(`${emo.name} ${emo.value.toFixed(2)}`)
                .fontSize(AppTheme.FS_CAPTION)
                .fontColor(AppTheme.TEXT_SUB)
                .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                .backgroundColor(AppTheme.FILL)
                .borderRadius(AppTheme.RADIUS_PILL)
                .margin({ right: 8, bottom: 8 })
            }, (emo: MindEmotion) => emo.name)
          }
          .width('100%')

          Row() {
            Text('刷新')
              .fontSize(14)
              .fontColor(AppTheme.ACCENT)
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .margin({ top: 22, bottom: 32 })
          .onClick(() => {
            this.store.refresh().then(() => {
              this.rebuild()
            })
          })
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
