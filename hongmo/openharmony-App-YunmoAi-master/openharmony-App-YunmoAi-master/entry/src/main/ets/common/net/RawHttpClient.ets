import { http } from '@kit.NetworkKit'
import { BusinessError } from '@kit.BasicServicesKit'
import { MindError, MindErrorKind } from '../../core/model/MindModels'

/**
 * 裸 JSON HTTP 客户端。
 *
 * 与旧 RequestUtils 的区别：
 *   1. 不假设 {status, message, data} 包装 —— 后端返回什么就是什么；
 *   2. 不带 token / Authorization —— 本机内核无账号体系；
 *   3. 不弹 toast、不跳登录 —— 错误统一抛标准 Error（带可读文案），由上层决定怎么展示；
 *   4. 唯一的职责：发请求、拿 JSON、归一化错误。
 *
 * ArkTS 适配说明：ArkTS 比 TypeScript 严格，
 *   - 对象字面量必须有显式声明的类型（不能写裸 {}）；
 *   - throw 只接受标准 Error 类型，不接受任意值；
 *   - 泛型方法不能用箭头函数。
 * 因此这里所有中间对象都用具名 interface 声明，错误统一用 new Error(...) 抛出。
 */

interface IEmptyBody {}

interface IErrorBody {
  error?: string
}

export class RawHttpClient {
  private baseUrl: string
  /** 可选内核访问令牌：非空时每次请求带 x-fusion-token 头（服务器部署用） */
  private token: string

  constructor(baseUrl: string, token: string = '') {
    this.baseUrl = baseUrl.endsWith('/') ? baseUrl.slice(0, -1) : baseUrl
    this.token = token.trim()
  }

  async get<T>(path: string): Promise<T> {
    return this.request<T>(path, http.RequestMethod.GET)
  }

  async post<T>(path: string, body: Record<string, Object>): Promise<T> {
    return this.request<T>(path, http.RequestMethod.POST, body)
  }

  private async request<T>(
    path: string,
    method: http.RequestMethod,
    body?: Record<string, Object>
  ): Promise<T> {
    const httpRequest = http.createHttp()
    const url = this.baseUrl + path
    const emptyBody: IEmptyBody = {}
    const header: Record<string, string> = { 'Content-Type': 'application/json' }
    if (this.token.length > 0) {
      header['x-fusion-token'] = this.token
    }
    const options: http.HttpRequestOptions = {
      method: method,
      readTimeout: 30000, // 大模型推理可能较慢
      connectTimeout: 5000,
      header: header,
      extraData: method === http.RequestMethod.POST
        ? (body !== undefined ? body : emptyBody)
        : '',
    }

    try {
      const res = await httpRequest.request(url, options)
      const code = res.responseCode
      const raw = res.result as string

      let parsed: Record<string, Object>
      try {
        parsed = JSON.parse(raw) as Record<string, Object>
      } catch (_e) {
        const fallback: IEmptyBody = {}
        parsed = fallback as Record<string, Object>
      }

      if (code >= 200 && code < 300) {
        return parsed as T
      }

      const errBody = parsed as IErrorBody
      const serverMsg: string = errBody.error ?? ''
      const mindErr = this.describe(code, serverMsg)
      throw new Error(mindErr.hint)
    } catch (error) {
      // 我们主动抛出的标准 Error（已带可读文案）直接透传
      if (error instanceof Error) {
        throw error
      }
      const biz = error as BusinessError
      const msg: string = biz?.message ?? '网络异常'
      const mindErr = new MindError(
        'unreachable',
        msg,
        '连不上宥枢内核，请确认电脑上的宥枢服务已启动，且端口映射已配置'
      )
      throw new Error(mindErr.hint)
    } finally {
      httpRequest.destroy()
    }
  }

  /** 把 HTTP 状态 + 后端错误文案翻译成可读引导 */
  private describe(code: number, serverMsg: string): MindError {
    let kind: MindErrorKind = 'unknown'
    let hint = serverMsg.length > 0 ? serverMsg : `请求失败（${code}）`

    if (serverMsg.includes('API 设置') || serverMsg.includes('API Key')) {
      kind = 'unconfigured'
      hint = '还没配置大模型 API Key，请在宥枢的网页设置里填写后重试'
    } else if (serverMsg.includes('不能为空')) {
      kind = 'empty'
      hint = '消息不能为空'
    } else if (code === 409 || serverMsg.includes('上一轮')) {
      kind = 'busy'
      hint = '她还在想上一句，稍等一下再发'
    } else if (code === 401 || code === 403) {
      kind = 'unreachable'
      hint = '内核拒绝了请求，请检查是否从本机访问（只允许 localhost）'
    }
    return new MindError(kind, serverMsg, hint)
  }
}
