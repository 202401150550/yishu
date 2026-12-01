export class Constants {
  /**
   * 全局Sp
   */
  public static GLOBAL_SP: string = "global_sp";

  public static AI_HOME_APPLICATION: string = "ai_home_application";

  /**
   * 后端地址的运行时覆盖键（存放在 GLOBAL_SP 里）。
   */
  public static BASE_URL_KEY: string = "user_config_base_url";

  /**
   * 运行模式键（存放在 GLOBAL_SP 里）。
   * 值：'auto'   = 自动联动（默认）—— 打开就探测电脑上的宥枢内核，
   *                 通则用真实神经网络数据并把本端注册进融合链路，断则自动降级本地；
   *     'kernel' = 内核优先（等同 auto，保留用于兼容旧配置）；
   *     'demo'   = 独立演示 —— 完全用 App 本地数据，不参与融合链路。
   * 默认 auto：三个项目默认在同一条数据链上，而不是各跑各的。
   */
  public static RUN_MODE_KEY: string = "user_config_run_mode";

  /**
   * 内核访问令牌键（存放在 GLOBAL_SP 里）。
   * 服务器部署且设了 FUSION_TOKEN 时填写；App 请求会带上 x-fusion-token 头。
   * 留空 = 不带令牌（默认本机/内网无需令牌）。
   */
  public static FUSION_TOKEN_KEY: string = "user_config_fusion_token";
}