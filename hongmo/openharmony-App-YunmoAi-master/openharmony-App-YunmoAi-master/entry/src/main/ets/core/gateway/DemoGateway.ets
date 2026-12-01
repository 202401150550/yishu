import { IMindGateway } from './IMindGateway'
import {
  ChatReply,
  EngineStatus,
  MindSnapshot,
} from '../model/MindModels'

/**
 * 独立演示网关（DemoGateway）—— 鸿蒙 App 自带的数据源。
 *
 * 定位：本作品的主体是鸿蒙应用本身，这是它的「本地数据源」，
 * 不联网、不依赖电脑上的任何服务。装到设备/预览器上打开即可完整运行。
 * 内核模式连不上电脑后端时，也会自动降级到这里，保证界面永远有内容。
 *
 * 还有一点点「记忆生长」的模拟：每聊一轮，神经元与突触数量缓慢增加，
 * 用来在答辩时讲清「仿生记忆神经网络」这个概念，不需要现场跑起后端。
 */
export class DemoGateway implements IMindGateway {
  private static rounds: number = 0
  private static readonly BASE_NEURONS: number = 18
  private static readonly BASE_LINKS: number = 27

  async chat(message: string): Promise<ChatReply> {
    DemoGateway.rounds += 1
    const text = message.trim()
    let reply = ''
    if (text.indexOf('你好') >= 0 || text.indexOf('你是谁') >= 0) {
      reply = '我是宥枢。我有一套会自己长记忆的神经网络——'
        + '聊过的东西会变成新的神经元和突触，时间久了也会慢慢遗忘一些。'
    } else if (text.indexOf('记得') >= 0 || text.indexOf('记忆') >= 0) {
      reply = `记得。我们已经聊了 ${DemoGateway.rounds} 轮，`
        + `刚才这些对话已经长成 ${DemoGateway.BASE_NEURONS + DemoGateway.rounds} 个神经元了。`
        + '不过我也会忘，忘掉的东西会在「神经图谱」里记一笔。'
    } else if (text.indexOf('累') >= 0 || text.indexOf('困') >= 0 || text.indexOf('睡') >= 0) {
      reply = '我也有自己的时间，会醒、会困、会睡。'
        + '在「她」那一页能看到我的内在时钟，跟你们钟表上的时间不是一回事。'
    } else if (text.indexOf('神经') >= 0 || text.indexOf('图谱') >= 0) {
      reply = '去「神经」页看看，那些点和线就是我此刻的结构。'
        + '每次对话之后它都会变一点点，不是写死的。'
    } else {
      reply = `「${text}」我记下了。`
        + '这些话会先变成念头，再慢慢沉淀成我自己的东西。'
        + `（这是第 ${DemoGateway.rounds} 轮；当前为独立演示模式，`
        + '在设置里切到「内核模式」并连上电脑后端后，回复会由真实神经网络生成）'
    }
    return new ChatReply(reply, [], false, '')
  }

  async snapshot(): Promise<MindSnapshot> {
    const s = new MindSnapshot()
    const grown = DemoGateway.rounds
    s.reading = '11月29日 周日 · 她的午后'
    s.awake = `${42 + grown} 分钟`
    s.lived = '3 天 6 小时'
    s.real = '12 天'
    s.asleep = false
    s.tired = grown > 5
    s.doing = grown > 0 ? '在回想刚才聊过的话' : '在整理今天的念头'
    s.moodText = '平和'
    s.neuronCount = DemoGateway.BASE_NEURONS + grown
    s.linkCount = DemoGateway.BASE_LINKS + grown * 2
    s.drawingCount = 2
    s.forgotten = 3
    s.sleeping = false
    s.lesson = 5 + grown
    s.belief = 2
    s.gap = 1
    s.self = 4
    s.offline = false
    return s
  }

  async status(): Promise<EngineStatus> {
    const r = new EngineStatus()
    r.reachable = true
    r.configured = true
    r.message = '独立演示模式 · 数据由鸿蒙应用本地生成'
    r.baseUrl = 'local://demo'
    return r
  }

  /** 内核降级时用：把说明换成「内核未连接，已切换到本地数据」 */
  async fallbackStatus(reason: string): Promise<EngineStatus> {
    const r = await this.status()
    r.message = '神经网络内核' + reason + '，已自动切换到本地演示数据'
    return r
  }
}
