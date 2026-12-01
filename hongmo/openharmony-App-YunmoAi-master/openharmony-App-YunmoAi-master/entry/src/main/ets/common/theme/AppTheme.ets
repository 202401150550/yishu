/**
 * 宥枢 · 统一设计系统（Apple 风格）
 * ---------------------------------------------------------------
 * 设计目标：白底、大标题、大留白、极细分割线、克制的单一强调色。
 * 所有页面只引用这里的令牌，不各写各的颜色和字号 —— 这样换风格只需改一处。
 *
 * 取舍说明（相对上一版「深紫仪表盘」）：
 *   放弃：满屏杂色小卡片、彩色数字、粗边框、字符箭头、原始计数堆砌、
 *         顶部贴边的大标题（挖孔屏区域没有留白，显得局促）。
 *   保留：品牌蓝紫作为唯一强调色，与「宥枢」插画头像的蓝发呼应。
 *
 * 颜色统一用 #AARRGGBB（ArkUI 要求带 alpha 通道）。
 */
export class AppTheme {
  // ---- 背景 ----
  /** 页面主背景：纯白 */
  static readonly BG: string = '#FFFFFFFF'
  /** 次级背景：Apple 经典浅灰，用于分区块 */
  static readonly BG_SOFT: string = '#FFF5F5F7'
  /** 卡片表面：纯白（靠极细描边与留白分区，不靠阴影和杂色） */
  static readonly SURFACE: string = '#FFFFFFFF'
  /** 输入框 / 助手气泡底 */
  static readonly FILL: string = '#FFF2F2F5'

  // ---- 文字 ----
  /** 主文字：近黑，不是纯黑，长时间看更柔和 */
  static readonly TEXT: string = '#FF1D1D1F'
  /** 次级文字 */
  static readonly TEXT_SUB: string = '#FF6E6E73'
  /** 弱化说明 */
  static readonly TEXT_WEAK: string = '#FF86868B'
  /** 强调色上的文字 */
  static readonly TEXT_ON_ACCENT: string = '#FFFFFFFF'

  // ---- 强调色（全 App 只用这一个彩色）----
  /** 品牌蓝紫：按钮、选中态、关键数字 */
  static readonly ACCENT: string = '#FF5B5BD6'
  /** 强调色淡底：标签、选中卡片 */
  static readonly ACCENT_SOFT: string = '#FFF1F0FF'
  /** 成功 / 在线：柔和绿 */
  static readonly SUCCESS: string = '#FF1D9E75'
  /** 成功淡底 */
  static readonly SUCCESS_SOFT: string = '#FFEAF7F2'
  /** 提示 / 离线：柔和橙（不用刺眼的亮黄） */
  static readonly WARN: string = '#FFB25E00'
  /** 离线灰点 */
  static readonly IDLE: string = '#FFD2D2D7'

  // ---- 神经图谱专用：品牌紫的透明度层级（不引入第二种彩色）----
  /** 最外层光晕 */
  static readonly GRAPH_GLOW_1: string = '#0F5B5BD6'
  /** 中层光晕 */
  static readonly GRAPH_GLOW_2: string = '#1A5B5BD6'
  /** 内层光晕 */
  static readonly GRAPH_GLOW_3: string = '#265B5BD6'
  /** 突触连线：比灰线柔和，但仍克制 */
  static readonly GRAPH_LINK: string = '#2E5B5BD6'
  /** 神经元外圈光晕（紫 / 青） */
  static readonly GRAPH_NODE_HALO: string = '#245B5BD6'
  static readonly GRAPH_NODE_HALO_ALT: string = '#1F1D9E75'
  /** 外圈小点 */
  static readonly GRAPH_DOT: string = '#665B5BD6'

  // ---- 线条 ----
  /** 极细分割线 */
  static readonly LINE: string = '#FFE8E8ED'
  /** 稍明显的分隔（区块之间） */
  static readonly LINE_STRONG: string = '#FFD2D2D7'

  // ---- 字号（层级拉开，是「不粗糙」的关键）----
  static readonly FS_HERO: number = 38
  static readonly FS_TITLE: number = 30
  static readonly FS_SECTION: number = 21
  static readonly FS_BODY: number = 16
  static readonly FS_CAPTION: number = 13
  static readonly FS_METRIC: number = 44
  static readonly FS_METRIC_SMALL: number = 30

  // ---- 间距 ----
  /** 页面左右留白 */
  static readonly PAD_PAGE: number = 24
  /** 顶部留白：避开挖孔屏 / 状态栏，给标题呼吸感 */
  static readonly PAD_TOP: number = 52
  /** 区块之间的大留白 */
  static readonly GAP_SECTION: number = 40
  /** 卡片内边距 */
  static readonly PAD_CARD: number = 22
  /** 卡片圆角 */
  static readonly RADIUS: number = 20
  /** 小元素圆角 / 胶囊 */
  static readonly RADIUS_SMALL: number = 12
  static readonly RADIUS_PILL: number = 999
}
