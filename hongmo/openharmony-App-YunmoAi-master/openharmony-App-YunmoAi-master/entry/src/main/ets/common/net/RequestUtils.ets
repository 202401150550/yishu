import { http } from '@kit.NetworkKit'
import { promptAction, router } from '@kit.ArkUI'
import { BusinessError } from '@kit.BasicServicesKit'
import { EnvConfig } from './EnvConfig'

//传输参数token
export const TOKEN_KEY: string = 'token'

// 最外层数据封装类的
export class ResponsesData<T> {
  status: number = 0
  message: string = ""
  data: T | null = null
}
interface EmptyInterface {}

/**
 * 把任意异常转成可读文本。
 * ArkTS 严格模式下 catch 里的 error 不能直接塞进 toast 的 message 字段（要求 string）。
 * 这里沿用项目里 AssetUtils 的处理方式：转成 BusinessError 后取 message。
 */
function toErrorMessage(error: Error | BusinessError): string {
  if (error instanceof Error) {
    return error.message
  }
  const bizErr = error as BusinessError
  return bizErr.message ? bizErr.message : '网络异常，请稍后重试'
}

/**
 * 请求完成后统一处理 HTTP 层面的异常状态。
 * 返回 true 表示请求已被处理完毕，调用方应当直接返回。
 */
async function handleErrorStatus(responseCode: number, result: string): Promise<boolean> {
  if (responseCode === 401) {
    //401 token超时
    //删除持久化数据token
    AppStorage.set<string>(TOKEN_KEY, '')
    promptAction.showToast({ message: 'token超时！' })
    //回登录。注意：原先跳的 'pages/Login/LoginPage' 这个页面并不存在，
    // 真跳过去会直接报错白屏，这里改成跳实际存在的登录弹窗页。
    router.replaceUrl({
      url: 'pages/login/LoginTypesDialog'
    })
    return true
  }
  if (responseCode === 404) {
    promptAction.showToast({ message: '请求地址不正确！' })
    return true
  }
  return false
}

//Next版本不支持在箭头函数上写纯泛型,
// function requestHttp(url: url地址, method: 请求方法类型,默认为get, data?: 参数类型) : 返回类型是: Promise里面的T类型的数据
async function requestHttp<T>(url: string = '', method: http.RequestMethod = http.RequestMethod.GET, data?: object): Promise<T> {
  //创建一个网络请求
  const httpRequest = http.createHttp()
  //拼接地址。后端地址从 EnvConfig 取，支持运行时覆盖，不再硬编码某台机器的 IP。
  const baseUrl = await EnvConfig.getBaseUrl()
  let urlStr = baseUrl + url
  //get方法需要自己拼接
  if (method === http.RequestMethod.GET) {
    //如果data里面有值并且里面有对象的时候
    if (data && Object.keys(data).length) {
      urlStr += "?" + Object.keys(data).map(key => {
        if (data[key]) {
          return `${key}=${data[key]}` // a=1 =>
        }
        return ""
      }).join('&') //['a=1','b=2','c=3']
    }
  }
  //设置请求对象
  let config: http.HttpRequestOptions = {
    //method同名方法赋值，参数名和属性名相同时只需要写一个method等价于method:method
    method,
    //超时时间
    readTimeout: 10000,
    //get的extraData参数在上面处理过了 在这儿不需要再传一遍
    extraData: method === http.RequestMethod.GET ? '' : data || {} as EmptyInterface,
    //响应参数的类型,指定为对象后有BUG，当结果有问题时，项目会直接瘫痪
    // expectDataType: http.HttpDataType.OBJECT,
    //请求头
    header: {
      'Content-Type': 'application/json',
      "Authorization": AppStorage.get(TOKEN_KEY) as string || '' ,
      "Language": "zh"
    }
  }
  //发请求
  try {
    console.log('请求url地址', urlStr)
    const res = await httpRequest.request(urlStr, config)
    //先处理 HTTP 层面的错误状态码（401/404），这些情况下不该再去解析业务数据
    if (await handleErrorStatus(res.responseCode, res.result as string)) {
      return Promise.reject(new Error(`请求失败，状态码 ${res.responseCode}`))
    }
    //指定为字符串，然后再转成一个对象，类型是不明确的要使用泛型,返回第一层+泛型,泛型的定义是一个类和之前的有所差距
    const result = JSON.parse(res.result as string) as ResponsesData<T>
    //再判断返回的状态码进行处理，不是200都是失败
    if (result.status === 200) {
      return result.data as T
    } else {
      promptAction.showToast({ message: '服务器异常！' })
      return Promise.reject(new Error(result.message))
    }
  } catch (error) {
    //这里只提示网络/解析层面的异常；业务异常（上面 reject 的）已经各自提示过了，不要重复弹窗
    const message = toErrorMessage(error)
    if (!message.startsWith('请求失败，状态码')) {
      promptAction.showToast({ message: message })
    }
    return Promise.reject(error)
  }
  //执行最后销毁请求
  finally {
    //销毁请求请求结束
    httpRequest.destroy()
  }
}

//封装一个静态类的方法出来使用
export class Request {
  static get<T>(url: string, data?: object): Promise<T> {
    return requestHttp<T>(url, http.RequestMethod.GET, data)
  }

  static post<T>(url: string, data?: object): Promise<T> {
    return requestHttp<T>(url, http.RequestMethod.POST, data)
  }

  static put<T>(url: string, data?: object): Promise<T> {
    return requestHttp<T>(url, http.RequestMethod.PUT, data)
  }

  static delete<T>(url: string, data?: object): Promise<T> {
    return requestHttp<T>(url, http.RequestMethod.DELETE, data)
  }
}
