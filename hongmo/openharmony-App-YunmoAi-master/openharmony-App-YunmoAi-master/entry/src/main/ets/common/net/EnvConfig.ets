import preferences from '@ohos.data.preferences';
import { Constants } from '../Constants';
import Global from '../../manager/Global';

/**
 * 后端服务地址配置。
 *
 * 背景：本作品的内核是「宥枢」仿生记忆神经网络（Node 服务，端口 7788）。
 * 原 YunMoAi 的地址硬编码成 'http://192.168.2.49:8081'（原作者自己电脑的局域网 IP），
 * 而且网络层假设的是另一套 {status,data} 包装协议，与本内核完全不兼容。
 * 融合后改为三级优先级：
 *
 *   1. 运行时覆盖（preferences 里的 user_config_base_url）—— 在 App「设置」页改，不用重新编译；
 *   2. 编译期默认地址（下方 DEFAULT_BASE_URL）；
 *   3. 默认走 localhost，配合 ECHO 的端口反向映射（reverse tcp:7788 tcp:7788）访问 PC 上的内核。
 *
 * 第 3 种方式是推荐用法：真机 / 模拟器上的 App 访问 127.0.0.1:7788，
 * 由 ECHO（HDC 图形界面）把设备的 7788 端口转回电脑上的宥枢服务，
 * 这样不用关心电脑的局域网 IP，也不用在同一个 Wi-Fi 下。
 */
export class EnvConfig {
  /**
   * 自动联动模式（默认）：App 一打开就探测电脑上的宥枢内核与融合链路中枢。
   * 通 → 用真实神经网络数据，并把「鸿蒙端在线」注册进三端共享状态；
   * 断 → 自动降级到 App 本地数据，四个功能页照常可用，不白屏。
   * 这是「鸿蒙是主体、其余技术栈为它服务」的落点：主体不依赖支撑，但默认与支撑联动。
   */
  public static readonly RUN_MODE_AUTO: string = 'auto';
  /** 独立演示模式：App 自带数据，完全不连电脑、不参与融合链路 */
  public static readonly RUN_MODE_DEMO: string = 'demo';
  /** 内核优先：等同 auto，保留以兼容早期配置值 */
  public static readonly RUN_MODE_KERNEL: string = 'kernel';

  /**
   * 编译期默认后端地址。
   * 2026-12-01 改为阿里云服务器：鸿蒙 App「装好即连」云端记忆体，
   * 打开就用、无需任何手动配置（后端无感体验）。
   * 本机联调仍可在「设置」页改回 http://127.0.0.1:7788。
   */
  public static readonly DEFAULT_BASE_URL: string = 'http://8.148.15.231/yoshu';

  /**
   * 编译期默认访问令牌（与服务器 kernel.env 的 FUSION_TOKEN 一致）。
   * 服务器未设 FUSION_TOKEN 时留空；服务器设了而这里不匹配，请求会被 403。
   * 可在「设置」页覆盖。
   *
   * ⚠️ 公开仓库安全：真实的 FUSION_TOKEN 已从默认值中移除（见提交记录），
   * 需要联调时在 App「设置」页填入服务器 kernel.env 里配置的令牌即可。
   */
  public static readonly DEFAULT_FUSION_TOKEN: string = '';

  /**
   * 读取运行模式（同步，供网关工厂调用）。
   * 默认 auto —— 自动联动：三个项目默认处在同一条数据链上。
   * 只有在设置页主动切到「独立演示」时才完全离线。
   */
  public static getRunMode(): string {
    try {
      const ctx = Global.getContext().context;
      if (!ctx) {
        return EnvConfig.RUN_MODE_AUTO;
      }
      const store = preferences.getPreferencesSync(ctx, { name: Constants.GLOBAL_SP });
      const mode = store.getSync(Constants.RUN_MODE_KEY, EnvConfig.RUN_MODE_AUTO) as string;
      return mode === EnvConfig.RUN_MODE_DEMO
        ? EnvConfig.RUN_MODE_DEMO : EnvConfig.RUN_MODE_AUTO;
    } catch (error) {
      console.log('读取运行模式失败，使用自动联动模式');
      return EnvConfig.RUN_MODE_AUTO;
    }
  }

  /** 写入运行模式（同步，设置页切换时调用） */
  public static setRunMode(mode: string): void {
    try {
      const ctx = Global.getContext().context;
      if (!ctx) {
        return;
      }
      const store = preferences.getPreferencesSync(ctx, { name: Constants.GLOBAL_SP });
      store.putSync(Constants.RUN_MODE_KEY, mode);
      store.flush();
    } catch (error) {
      console.log('保存运行模式失败');
    }
  }

  /**
   * 运行时可覆盖的地址。返回空字符串表示没有覆盖，走默认地址。
   */
  public static async getBaseUrl(): Promise<string> {
    try {
      const ctx = Global.getContext().context;
      if (!ctx) {
        return EnvConfig.DEFAULT_BASE_URL;
      }
      const store = preferences.getPreferencesSync(ctx, { name: Constants.GLOBAL_SP });
      const custom = store.getSync(Constants.BASE_URL_KEY, '') as string;
      return custom && custom.trim().length > 0 ? custom.trim() : EnvConfig.DEFAULT_BASE_URL;
    } catch (error) {
      // 配置读取失败不应该让整个请求流程崩掉，退回默认地址
      console.log('读取后端地址配置失败，使用默认地址: ' + EnvConfig.DEFAULT_BASE_URL)
      return EnvConfig.DEFAULT_BASE_URL;
    }
  }

  /**
   * 写入运行时覆盖地址。传空字符串可以清除覆盖、恢复默认。
   */
  public static async setBaseUrl(baseUrl: string): Promise<void> {
    const ctx = Global.getContext().context;
    if (!ctx) {
      return;
    }
    const store = preferences.getPreferencesSync(ctx, { name: Constants.GLOBAL_SP });
    store.putSync(Constants.BASE_URL_KEY, baseUrl.trim());
    store.flush();
  }

  /** 读取内核访问令牌（设置页填写的，留空 = 用编译期默认令牌） */
  public static getFusionToken(): string {
    try {
      const ctx = Global.getContext().context;
      if (!ctx) {
        return EnvConfig.DEFAULT_FUSION_TOKEN;
      }
      const store = preferences.getPreferencesSync(ctx, { name: Constants.GLOBAL_SP });
      const token = store.getSync(Constants.FUSION_TOKEN_KEY, EnvConfig.DEFAULT_FUSION_TOKEN) as string;
      return token ? token.trim() : '';
    } catch (error) {
      return EnvConfig.DEFAULT_FUSION_TOKEN;
    }
  }

  /** 写入内核访问令牌（传空清除） */
  public static setFusionToken(token: string): void {
    try {
      const ctx = Global.getContext().context;
      if (!ctx) {
        return;
      }
      const store = preferences.getPreferencesSync(ctx, { name: Constants.GLOBAL_SP });
      store.putSync(Constants.FUSION_TOKEN_KEY, token.trim());
      store.flush();
    } catch (error) {
      console.log('保存访问令牌失败');
    }
  }
}
