/**
 * 智能体工具注册表 —— 对应 DSH 的 dsh-tools 这一层。
 *
 * 工具（v1，全部原生实现，不需要电脑端）：
 *   goal_set / goal_status / todo_add / todo_list / todo_remove
 *   workspace_list / workspace_read / workspace_write
 *   web_fetch / skill_view / ask_user
 *
 * 安全分级（approval）：
 *   自动执行：goal / todo / 列目录 / 读文件 / 看技能
 *   需要确认：写文件 / 抓网页 / 询问用户 —— 在界面上等用户点「允许 / 拒绝」
 *
 * 参照 Claude Code / Codex 的做法：工具描述写得直白，参数用 JSON Schema，
 * 由 AgentLoop 原样塞给模型的 tools 参数。
 */
import { http } from '@kit.NetworkKit';
import { AgentStore } from '../../store/AgentStore';
import { AgentToolDef } from '../model/AgentModels';

/** 内置技能（skill_view 读它，给模型更专业的操作说明） */
const SKILLS: Record<string, string> = {
  '代码审阅': '审查工作区里的文件：先列目录了解结构，再逐个读文件。'
    + '找问题（拼写/结构/逻辑/遗漏），每条给出「文件:行号 → 问题 → 建议」，最后总结优先级。',
  '文件梳理': '把工作区里的文件整理成要点：读文件 → 提取标题与小节 → 按结构输出摘要。'
    + '长文件只读前 8000 字，说清楚截断了哪里。',
  '待办规划': '把目标拆成可执行的待办：每一条用「动词 + 对象 + 验收标准」写，'
    + '先 todo_list 看已有项，避免重复，然后逐条 todo_add。',
  '目标推进': '用户给了目标后：先 goal_status 确认目标，再看已有待办，'
    + '挑一条能立刻动手的做（读文件 → 写文件），做完更新待办。',
};

export class ToolRegistry {
  private static readonly DEFS: AgentToolDef[] = [
    ToolRegistry.def('goal_set', '设定当前目标：一句话说清用户想完成的事，会自动记住。',
      '{"type":"object","properties":{"title":{"type":"string","description":"目标描述，要具体可验收"}},"required":["title"]}'),
    ToolRegistry.def('goal_status', '查看当前目标。', '{"type":"object","properties":{}}'),
    ToolRegistry.def('todo_add', '往待办清单加一条。', '{"type":"object","properties":{"item":{"type":"string","description":"待办内容"}},"required":["item"]}'),
    ToolRegistry.def('todo_list', '列出所有待办。', '{"type":"object","properties":{}}'),
    ToolRegistry.def('todo_remove', '从待办清单删掉一条（内容要完全一致）。', '{"type":"object","properties":{"item":{"type":"string","description":"和列表里完全一致的待办内容"}},"required":["item"]}'),
    ToolRegistry.def('workspace_list', '列出工作区目录里的文件（参数省略 = 根目录）。', '{"type":"object","properties":{"path":{"type":"string","description":"相对工作区根的目录，如 notes"}}}'),
    ToolRegistry.def('workspace_read', '读取工作区里的一个文件。', '{"type":"object","properties":{"path":{"type":"string","description":"相对路径，如 README.md"}},"required":["path"]}'),
    ToolRegistry.def('workspace_write', '写/覆盖工作区里的一个文件（会等用户确认）。', '{"type":"object","properties":{"path":{"type":"string","description":"相对路径，如 notes/今天.md"},"content":{"type":"string","description":"要写入的完整内容"}},"required":["path","content"]}'),
    ToolRegistry.def('web_fetch', '抓取一个网页的正文（只允许 https，会等用户确认）。', '{"type":"object","properties":{"url":{"type":"string","description":"https 开头的完整网址"}},"required":["url"]}'),
    ToolRegistry.def('skill_view', '查看某个技能的操作说明，做对应任务前先看。', '{"type":"object","properties":{"name":{"type":"string","description":"技能名：代码审阅/文件梳理/待办规划/目标推进"}},"required":["name"]}'),
    ToolRegistry.def('lexicon', '查本地业务词库：产品名词、脑区、心境、记忆机制等术语，帮助用对词。', '{"type":"object","properties":{"term":{"type":"string","description":"想查的词，如：记忆生长 / 脑区 / 心境 / 宥枢"}},"required":["term"]}'),
    ToolRegistry.def('ask_user', '有拿不准的事先问用户（会在界面弹问题，等用户确认）。', '{"type":"object","properties":{"question":{"type":"string","description":"想请用户确认的问题"}},"required":["question"]}'),
  ];

  private static def(name: string, description: string, parametersJson: string): AgentToolDef {
    const d = new AgentToolDef()
    d.name = name
    d.description = description
    d.parametersJson = parametersJson
    return d
  }

  /** 暴露给模型的工具定义 */
  static defs(): AgentToolDef[] {
    return ToolRegistry.DEFS
  }

  /** 该工具是否属于危险操作（需要用户在界面批准） */
  static needsApproval(name: string): boolean {
    return name === 'workspace_write' || name === 'web_fetch' || name === 'ask_user'
  }

  static skillNames(): string {
    const keys: string[] = Object.keys(SKILLS)
    let out = ''
    for (const k of keys) {
      out += out.length > 0 ? '、' + k : k
    }
    return out
  }

  private static str(v: Object | undefined, fallback: string = ''): string {
    if (v === undefined || v === null) {
      return fallback
    }
    return v as string
  }

  /** 执行一个工具调用；返回值直接作为 tool 结果喂回给模型 */
  static async execute(name: string, args: Record<string, Object>, store: AgentStore): Promise<string> {
    switch (name) {
      case 'goal_set':
        store.setGoal(ToolRegistry.str(args['title']))
        return '已设定目标：' + store.getGoal()
      case 'goal_status':
        return store.getGoal().length > 0
          ? '当前目标：' + store.getGoal()
          : '还没有目标。可以用 goal_set 先定一个。'
      case 'todo_add':
        store.addTodo(ToolRegistry.str(args['item']))
        return '已加入待办：' + ToolRegistry.str(args['item']) + '（现有 ' + store.getTodos().length.toString() + ' 条）'
      case 'todo_list':
        return ToolRegistry.listTodos(store.getTodos())
      case 'todo_remove':
        store.removeTodo(ToolRegistry.str(args['item']))
        return '已删除待办：' + ToolRegistry.str(args['item'])
      case 'workspace_list':
        return store.workspaceList(ToolRegistry.str(args['path']))
      case 'workspace_read':
        return await store.workspaceRead(ToolRegistry.str(args['path']))
      case 'workspace_write':
        return await store.workspaceWrite(ToolRegistry.str(args['path']), ToolRegistry.str(args['content']))
      case 'web_fetch':
        return await ToolRegistry.fetch(ToolRegistry.str(args['url']))
      case 'skill_view':
        return ToolRegistry.skill(ToolRegistry.str(args['name']))
      case 'lexicon':
        return ToolRegistry.lexiconLookup(store, ToolRegistry.str(args['term']))
      case 'ask_user':
        return '（用户已在界面确认「' + ToolRegistry.str(args['question']) + '」，可以继续）'
      default:
        return '没有这个工具：' + name
    }
  }

  private static listTodos(todos: string[]): string {
    if (todos.length === 0) {
      return '待办清单是空的。'
    }
    let out = '待办清单（' + todos.length.toString() + ' 条）：'
    let i = 1
    for (const t of todos) {
      out += '\n' + i.toString() + '. ' + t
      i += 1
    }
    return out
  }

  private static skill(name: string): string {
    const key = ToolRegistry.str(name).trim()
    if (SKILLS[key] && SKILLS[key].length > 0) {
      return '技能「' + key + '」的操作说明：\n' + SKILLS[key]
    }
    return '没有这个技能：「' + key + '」。可用技能：' + ToolRegistry.skillNames()
  }

  /** 查本地业务词库；命中返回解释，未命中给出词库概况 */
  private static lexiconLookup(store: AgentStore, term: string): string {
    const hit = store.lookupLexicon(ToolRegistry.str(term))
    if (hit.length > 0) {
      return '词条「' + ToolRegistry.str(term) + '」：' + hit
    }
    return '词库没查到「' + ToolRegistry.str(term) + '」。' + store.lexiconBrief()
  }

  /** 只允许 https，正文截断后返回（读网页是只读操作，但先要用户确认） */
  private static async fetch(url: string): Promise<string> {
    const u = ToolRegistry.str(url).trim()
    if (u.length > 2048 || u.indexOf('https://') !== 0) {
      return '只允许 https:// 开头的网址（长度不超过 2048），请换个网址。'
    }
    const req = http.createHttp()
    try {
      const res = await req.request(u, {
        method: http.RequestMethod.GET,
        readTimeout: 20000,
        connectTimeout: 10000,
      })
      const code = res.responseCode
      const raw = res.result as string
      if (code < 200 || code >= 300) {
        return '抓取失败：HTTP ' + code.toString()
      }
      const cap: number = 2000
      const text = raw.length > cap ? raw.slice(0, cap) + '\n…（正文较长，截断前 2000 字）' : raw
      return '网页内容（' + raw.length.toString() + ' 字符）：\n' + text
    } catch (e) {
      const msg = e instanceof Error ? e.message : '网络异常'
      return '抓取失败：' + msg
    } finally {
      req.destroy()
    }
  }
}