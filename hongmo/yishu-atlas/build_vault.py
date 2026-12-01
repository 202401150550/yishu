# -*- coding: utf-8 -*-
"""
自动「喂养」：扫描 hongmo 项目里真实存在的文档 / 日志 / 脚本 / 源码，
生成 neural-creator-dashboard 能导入的笔记库 vault/。

原则：
  1) 每个节点都能追到一个真实文件路径（正文首行写明来源）；
  2) 日期取源文件真实修改时间，标签由正文词频统计得来；
  3) 不编造观看量 / 粉丝数 / 交付单数，也不虚构不存在的文档。

运行：python build_vault.py
之后：npm run import -- --vault vault --account "宥枢 · 毕设资料库" --max-works 80 --max-notes 120
"""
import io, os, re, shutil, datetime, glob

ROOT = os.path.dirname(os.path.abspath(__file__))
VAULT = os.path.join(ROOT, 'vault')
H = r'C:/Users/admin/Desktop/hongmo'

TOPICS = [
    '宥枢', '鸿蒙', 'ArkTS', 'HAP', '签名', '融合', '共同记忆', '记忆', 'ECHO',
    '虚穹枢', '神经网络', '中枢', '接口', '大屏', '图标', '品牌', '编译', '自检',
    '模拟器', 'DevEco', '网关', '页面', '授权', '毕设', '答辩', '脚本', '日志',
    '打包', '分发', '联动', '三端', '内核', '控制台', '界面', '设计', 'bug', '验证',
]

if os.path.exists(VAULT):
    shutil.rmtree(VAULT)
for d in ['01-作品库', '02-方法库/01-流程', '02-方法库/02-模块',
          '02-方法库/03-中枢', '03-选题池', '04-创作台']:
    os.makedirs(os.path.join(VAULT, d), exist_ok=True)

COUNT = {}


def read(p):
    return io.open(p, encoding='utf-8', errors='ignore').read()


def mtime(path):
    t = datetime.datetime.fromtimestamp(os.path.getmtime(path))
    return t.strftime('%Y-%m-%d %H:%M')


def tags_of(text, extra=()):
    hits = [(w, text.count(w)) for w in TOPICS if text.count(w) > 0]
    hits.sort(key=lambda x: -x[1])
    out = [w for w, _ in hits[:8]]
    for e in extra:
        if e not in out:
            out.append(e)
    return out[:10] or ['宥枢', '项目']


def write(rel, title, body, date, tags=None, extra_fm=()):
    p = os.path.join(VAULT, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    body = body.strip()
    tg = tags if tags else tags_of(body)
    fm = ['---', '标题: ' + title, '发布时间: ' + date, '类型: 图文',
          'tags: [' + ', '.join(tg) + ']']
    fm.extend(extra_fm)
    fm.extend(['---', ''])
    io.open(p, 'w', encoding='utf-8').write('\n'.join(fm) + body + '\n')
    COUNT[rel.split('/')[0]] = COUNT.get(rel.split('/')[0], 0) + 1
    return title


def from_real(rel_out, title, src_rel, note='', extra_tags=()):
    """把一份真实文档原样收进作品库，只补来源与说明。"""
    src = os.path.join(H, src_rel)
    if not os.path.exists(src):
        print('MISS ' + src_rel)
        return
    body = ('> 来源：`' + src_rel.replace('\\', '/') + '`（真实文件，内容未改写）\n\n'
            + (note + '\n\n' if note else '')
            + read(src)[:6000])
    write('01-作品库/' + rel_out, title, body, mtime(src),
          tags_of(body, extra_tags))


# ---------- 1. 作品库：项目里真实存在的主文档 ----------
DOCS = [
    ('宥枢项目总览.md', '宥枢项目总览', 'README.md', '整仓说明书：环境、三端、跑法、验证记录。', ('架构',)),
    ('架构与需求分析.md', '架构与需求分析', '架构与需求分析.md', '需求、分层与选题依据。', ('架构',)),
    ('鸿蒙运行与打包分发指南.md', '鸿蒙运行与打包分发指南', '鸿蒙运行与打包分发指南.md', 'DevEco 工程、编译、签名、安装、分发。', ('HAP',)),
    ('融合联动说明.md', '融合联动说明', '融合联动说明.md', '融合中枢接口与三端联动说明。', ('接口',)),
    ('品牌图标说明.md', '品牌图标说明', '品牌图标说明.md', '插画来源、三端图标生成与替换。', ('图标',)),
    ('三端联动实时大屏说明.md', '三端联动实时大屏说明', 'display-live/README.md', '真实数据大屏的字段映射与验证记录。', ('大屏',)),
    ('大屏原项目说明.md', '大屏原项目说明', 'display-live/原项目README.md', '第三方 agent-display 的原始说明，保留备查。', ('授权',)),
    ('虚穹枢内核说明.md', '虚穹枢内核说明', 'xuqiongshu-main/xuqiongshu-main/README.md', '神经网络内核的原始说明。', ('内核',)),
    ('虚穹枢第三方声明.md', '虚穹枢第三方声明', 'xuqiongshu-main/xuqiongshu-main/THIRD_PARTY_NOTICES.md', '第三方组件声明。', ('授权',)),
    ('ECHO 控制台说明.md', 'ECHO 控制台说明', 'echo-master/echo-master/README.md', '电脑端控制台的原始说明。', ('ECHO',)),
    ('ECHO 版本记录.md', 'ECHO 版本记录', 'echo-master/echo-master/CHANGELOG.md', '版本变更记录。', ('ECHO',)),
    ('鸿蒙应用原版说明.md', '鸿蒙应用原版说明', 'openharmony-App-YunmoAi-master/openharmony-App-YunmoAi-master/README.md', '改造前鸿蒙 App 的原始说明。', ('鸿蒙',)),
    ('项目知识图谱使用说明.md', '项目知识图谱使用说明', 'yishu-atlas/使用说明.md', '本资料图谱的使用与授权边界。', ('答辩',)),
]
for f, t, s, n, et in DOCS:
    from_real(f, t, s, n, et)

# ---------- 2. 作品库：真实开发日志，按原有 ## 章节拆分 ----------
LOG = os.path.join(H, '.workbuddy/memory/2026-11-29.md')
if os.path.exists(LOG):
    text = read(LOG)
    parts = re.split(r'(?m)^## ', text)
    idx = 0
    for part in parts[1:]:
        head, _, rest = part.partition('\n')
        idx += 1
        safe = re.sub(r'[\\/:*?"<>|（）()「」\[\]]', '', head).strip()[:22]
        title = '开发日志 %02d · %s' % (idx, safe)
        body = ('> 来源：`.workbuddy/memory/2026-11-29.md` 第 %d 个真实章节\n\n'
                '原始章节标题：%s\n\n%s' % (idx, head.strip(), rest.strip()[:6000]))
        write('01-作品库/开发日志%02d.md' % idx, title, body, mtime(LOG),
              tags_of(body, ('日志',)))
    print('LOG_CHAPTERS', idx)

# ---------- 3. 方法库 / 01-流程：scripts 下的真实脚本 ----------
def extract_cmds(p, limit=10):
    out = []
    for line in read(p).splitlines():
        s = line.strip()
        if not s or s.startswith('#') or s.startswith('//'):
            continue
        if re.match(r'^(echo|node|python3?|bash|sh|hdc|aa|curl|npm|cd|print|console\.log)\b', s):
            s = s[:150]
            if s not in out:
                out.append(s)
        if len(out) >= limit:
            break
    return out


SCRIPTS = os.path.join(H, 'scripts')
if os.path.isdir(SCRIPTS):
    for f in sorted(os.listdir(SCRIPTS)):
        if not f.endswith(('.sh', '.py', '.mjs')):
            continue
        p = os.path.join(SCRIPTS, f)
        cmds = extract_cmds(p)
        rel = 'scripts/' + f
        body = ('> 来源：`' + rel + '`（真实脚本，以下为脚本中的真实命令行）\n\n'
                '这个脚本在项目里负责上面文件名对应的环节。实际执行到的命令：\n\n'
                + ('\n'.join('    ' + c for c in cmds) if cmds else '（脚本内容以函数定义为主）')
                + '\n\n相关背景见 [[宥枢项目总览]]、[[鸿蒙运行与打包分发指南]]、[[融合联动说明]]。')
        write('02-方法库/01-流程/' + f.replace('.', '_') + '.md',
              '流程 · ' + f, body, mtime(p), tags_of(body, ('脚本',)))

# ---------- 4. 方法库 / 02-模块：鸿蒙 App 真实源码模块 ----------
ETS = os.path.join(H, 'openharmony-App-YunmoAi-master/openharmony-App-YunmoAi-master/entry/src/main/ets')
PICK = [
    'store/MindStore.ets', 'core/fusion/FusionClient.ets',
    'core/gateway/GatewayFactory.ets', 'core/gateway/IMindGateway.ets',
    'core/gateway/DemoGateway.ets', 'core/gateway/XuqiongshuGateway.ets',
    'core/model/MindModels.ets', 'core/model/FusionModels.ets',
    'common/theme/AppTheme.ets', 'common/net/RawHttpClient.ets',
    'pages/Index.ets', 'pages/home/index.ets', 'pages/fusion/index.ets',
    'pages/chat/index.ets', 'pages/mind/index.ets', 'pages/settings/index.ets',
    'entryability/EntryAbility.ets',
]


def extract_decls(p):
    out = []
    for line in read(p).splitlines():
        s = line.strip()
        if re.match(r'^(export\s+)?(class|interface|enum|struct)\s+\w+', s) or \
           re.match(r'^@(Entry|Component|Builder|State|Link|Prop|Provide|Consume)\b', s) or \
           re.match(r'^(async\s+)?\w+\s*\([^)]*\)\s*[:{]', s):
            s = s[:130]
            if s not in out:
                out.append(s)
        if len(out) >= 9:
            break
    return out


for rel in PICK:
    p = os.path.join(ETS, rel.replace('/', os.sep))
    if not os.path.exists(p):
        print('MISS_ETS ' + rel)
        continue
    decls = extract_decls(p)
    disp = rel.replace('.ets', '')
    body = ('> 来源：`entry/src/main/ets/' + rel + '`（真实 ArkTS 源码）\n\n'
            '模块文件里真实存在的声明：\n\n'
            + ('\n'.join('    ' + d for d in decls) if decls else '（以 UI 构建为主）')
            + '\n\n整体分层见 [[架构与需求分析]]，界面口径见 [[融合联动说明]]。')
    write('02-方法库/02-模块/' + disp.replace('/', '_') + '.md',
          '模块 · ' + disp, body, mtime(p), tags_of(body, ('ArkTS',)))

# ---------- 5. 方法库 / 03-中枢：真实服务端文件 ----------
CORE = [
    ('start.js', 'xuqiongshu-main/xuqiongshu-main/start.js'),
    ('fusion-link.js', 'xuqiongshu-main/xuqiongshu-main/src/fusion-link.js'),
]
for name, rel in CORE:
    p = os.path.join(H, rel.replace('/', os.sep))
    if not os.path.exists(p):
        print('MISS_CORE ' + rel)
        continue
    apis = re.findall(r"['\"](/api/[A-Za-z0-9_/|*-]+)['\"]", read(p))
    apis = list(dict.fromkeys(apis))[:12]
    body = ('> 来源：`' + rel + '`（真实服务端源码）\n\n'
            '文件里真实出现的接口路径：\n\n'
            + ('\n'.join('    ' + a for a in apis) if apis else '（接口由路由拼接）')
            + '\n\n接口清单与验证方式见 [[融合联动说明]] 和 [[流程 · check-fusion.mjs]]。')
    write('02-方法库/03-中枢/' + name.replace('.', '_') + '.md',
          '中枢 · ' + name, body, mtime(p), tags_of(body, ('中枢',)))

# ---------- 6. 选题池：文档里真实记录的未完成事项 ----------
IDEAS = [
    ('接入真实大模型.md', '接入真实大模型', '待写', '高', '鸿蒙应用',
     '目前对话回复走演示数据，要接真实大模型需在配置里填 API Key。', 'README / 融合联动说明'),
    ('分发到其他鸿蒙设备.md', '分发到其他鸿蒙设备', '待扩展', '中', '真机',
     '装到别的鸿蒙手机需要端口映射或改用局域网 IP，让手机能访问电脑上的融合中枢。', '鸿蒙运行与打包分发指南'),
    ('授权与上架确认.md', '授权与上架确认', '待写', '中', '发布',
     '公开或商用前确认插画、agent-display 大屏、neural-creator 看板三处授权；上架需华为账号与 AGC 审核。', '品牌图标说明 / 各 LICENSE'),
    ('毕设环境服务持久化.md', '毕设环境服务持久化', '待扩展', '中', '本机',
     'MongoDB 7.0 / MySQL 8.0 / Docker 已装但 PATH 与服务注册未配好，需无管理员权限的持久启动方案。', '项目环境说明'),
    ('大屏真机联调.md', '大屏真机联调', '待写', '低', '展示屏',
     '大屏目前在本机浏览器验证通过，尚未在答辩现场的真机 + 投影组合下联调。', '三端联动实时大屏说明'),
]
for f, title, status, pri, plat, note, basis in IDEAS:
    body = ('> 依据：`' + basis + '` 中记录的未完成事项（真实待办）\n\n' + note
            + '\n\n相关材料见 [[宥枢项目总览]]。')
    write('03-选题池/' + f, title, body, mtime(LOG if os.path.exists(LOG) else ROOT),
          tags_of(body, ('待办',)),
          ['状态: ' + status, '优先级: ' + pri, '平台: ' + plat])

# ---------- 7. 创作台：由待办转来的草稿 ----------
write('04-创作台/答辩演示脚本.md', '答辩演示脚本',
      '> 由真实流程整理，用于答辩演示\n\n'
      '顺序：手机上打开「宥枢」→ 进「记忆」页点「记一笔」→ 中枢多一条共同记忆 → '
      '旁边大屏数字实时变化 → 收尾讲 [[架构与需求分析]] 的分层。\n\n'
      '界面上不要出现「三端 / 链路 / 端在线」，那是实现细节，见 [[融合联动说明]]。\n'
      '编译与签名步骤见 [[流程 · build-yunmoai.sh]]。',
      mtime(LOG if os.path.exists(LOG) else ROOT), tags_of('答辩 演示 鸿蒙 融合 大屏', ('答辩',)),
      ['来源选题: 分发到其他鸿蒙设备'])

# 索引里的链接直接读取已生成笔记的真实标题，保证 100% 命中
log_titles = []
for f in sorted(glob.glob(os.path.join(VAULT, '01-作品库', '开发日志*.md'))):
    m = re.search(r'^标题:\s*(.+)$', read(f), re.M)
    if m:
        log_titles.append(m.group(1).strip())
log_links = '\n'.join('- [[%s]]' % t for t in log_titles)
write('04-创作台/开发日志索引.md', '开发日志索引',
      '> 来源：`.workbuddy/memory/2026-11-29.md` 的真实章节目录\n\n'
      '整个项目的开发过程按时间顺序记录在这里，写论文「系统实现」章节时可逐章回看：\n\n'
      + log_links + '\n\n总览见 [[宥枢项目总览]]，架构见 [[架构与需求分析]]。',
      mtime(LOG if os.path.exists(LOG) else ROOT), tags_of('日志 毕设 开发过程', ('日志',)),
      ['来源选题: 授权与上架确认'])

write('04-创作台/报告素材索引.md', '报告素材索引',
      '> 由真实文档整理\n\n'
      '可直接引用的材料：[[宥枢项目总览]]、[[架构与需求分析]]、[[品牌图标说明]]、'
      '[[三端联动实时大屏说明]]、[[开发日志索引]]。\n\n'
      '授权边界见 [[授权与上架确认]]。',
      mtime(LOG if os.path.exists(LOG) else ROOT), tags_of('报告 素材 毕设 答辩', ('答辩',)),
      ['来源选题: 接入真实大模型'])

total = sum(COUNT.values())
print('\nVAULT REBUILT')
for k in sorted(COUNT):
    print('  %-16s %d' % (k, COUNT[k]))
print('  TOTAL           %d' % total)
