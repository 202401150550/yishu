# -*- coding: utf-8 -*-
"""
Make "记忆同步" a built-in feature of 宥枢 instead of a diagram of
"three separate projects wired together".

Only user-facing wording / layout is changed. FusionClient, MindStore,
FusionModels and the fusion hub are untouched -> the capability stays real.

Run: python scripts/apply_memory_ui.py
"""
import io
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ETS = os.path.join(
    ROOT,
    "openharmony-App-YunmoAi-master",
    "openharmony-App-YunmoAi-master",
    "entry", "src", "main", "ets",
)


def patch(rel, pairs):
    path = os.path.join(ETS, rel)
    with io.open(path, "r", encoding="utf-8") as f:
        s = f.read()
    s = s.replace("\r\n", "\n")
    for i, (old, new) in enumerate(pairs, 1):
        n = s.count(old)
        if n == 0:
            print("SKIP %s #%d (already applied)" % (rel, i))
            continue
        if n != 1:
            raise SystemExit("FAIL %s #%d: expected 1 occurrence, got %d" % (rel, i, n))
        s = s.replace(old, new, 1)
        print("OK   %s #%d" % (rel, i))
    with io.open(path, "w", encoding="utf-8") as f:
        f.write(s)


# ------------------------------------------------------------------ Tab 名
patch("pages/Index.ets", [
    (" *   首页 / 融合 / 对话 / 神经 / 她 / 设置",
     " *   首页 / 记忆 / 对话 / 神经 / 她 / 设置"),
    ("}.tabBar(this.TabBuilder('融合', 1))",
     "}.tabBar(this.TabBuilder('记忆', 1))"),
])

# -------------------------------------------------------------------- 首页
patch("pages/home/index.ets", [
    ("""        Text(this.store.link.ok
          ? `${this.store.link.online} / ${this.store.link.total} 端在线`
          : (GatewayFactory.isFusionEnabled() ? '本地演示' : '独立演示'))""",
     """        Text(this.store.link.ok
          ? '已同步'
          : (GatewayFactory.isFusionEnabled() ? '本机' : '独立演示'))"""),

    ("""          // ---- 融合链路概览 ----
          Column() {
            Row() {
              Text('融合链路')
                .fontSize(AppTheme.FS_SECTION)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.TEXT)
                .layoutWeight(1)
              Text(`${this.store.link.online} / ${this.store.link.total}`)
                .fontSize(AppTheme.FS_SECTION)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.store.link.ok ? AppTheme.ACCENT : AppTheme.TEXT_WEAK)
            }
            .width('100%')
            Text(this.store.link.ok
              ? '鸿蒙应用、ECHO 控制台与虚穹枢内核共享同一份状态。'
              : '启动电脑上的虚穹枢，三端就会连成一条链。')
              .fontSize(AppTheme.FS_CAPTION)
              .fontColor(AppTheme.TEXT_SUB)
              .lineHeight(20)
              .width('100%')
              .margin({ top: 10 })
          }""",
     """          // ---- 共同记忆概览：App 自带功能，不展示「三个端」 ----
          Column() {
            Row() {
              Text('共同记忆')
                .fontSize(AppTheme.FS_SECTION)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppTheme.TEXT)
                .layoutWeight(1)
              Text(`${this.store.link.memory.length} 条`)
                .fontSize(AppTheme.FS_SECTION)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.store.link.ok ? AppTheme.ACCENT : AppTheme.TEXT_WEAK)
            }
            .width('100%')
            Text(this.store.link.ok
              ? '聊过的内容会自动留下来，下次打开还在。'
              : '当前使用本机数据，记忆仍会保存在本机。')
              .fontSize(AppTheme.FS_CAPTION)
              .fontColor(AppTheme.TEXT_SUB)
              .lineHeight(20)
              .width('100%')
              .margin({ top: 10 })
          }"""),
])

# ------------------------------------------------------------------ 设置页
patch("pages/settings/index.ets", [
    (": '当前：自动联动，已接入三端融合链路')",
     ": '当前：自动保存，内容会同步保留')"),

    ("? '完全不连电脑，四个功能页仍可完整演示，但不会出现在融合链路里。'",
     "? '完全不连电脑，四个功能页仍可完整演示，但不会自动保存。'"),

    ("""              : 'App 打开即探测电脑上的虚穹枢内核，通则用真实数据并把本端注册进链路，'
                + '断则自动降级本地数据，不白屏。')""",
     """              : 'App 打开即自动保存记忆，连得上就用真实数据，'
                + '断则自动使用本机数据，不白屏。')"""),

    ("""          // ---- 融合链路 ----
          this.groupTitle('融合链路')""",
     """          // ---- 记忆同步 ----
          this.groupTitle('记忆同步')"""),

    ("""              Text(this.store.link.ok
                ? `已接入 · ${this.store.link.online} / ${this.store.link.total} 端在线`
                : '未接入')""",
     """              Text(this.store.link.ok
                ? '已同步 · 内容自动保存'
                : '未同步')"""),

    ("""            Text(this.store.link.ok
              ? '在「融合」页点「验证联动」写一条记录，另外两端立刻可见。'
              : '启动电脑上的虚穹枢并配好端口映射，这里会显示三端在线状态。')""",
     """            Text(this.store.link.ok
              ? '在「记忆」页点「记一笔」，写下的内容会自动保存。'
              : '连上电脑上的内核后，记忆会自动同步保存。')"""),

    ("Text('融合演示本身不需要大模型 API Key')",
     "Text('记忆功能本身不需要大模型 API Key')"),
])

# ------------------------------------------------- 开发者注释（名实一致）
patch("core/model/FusionModels.ets", [
    (" * 融合链路数据模型 —— 三个项目共享的那份状态，在鸿蒙端的表现层类型。",
     " * 共同记忆数据模型 —— 应用内建同步状态在鸿蒙端的表现层类型。"),
])

# ------------------------------------------------- 文本清洗兜底与离线提示
patch("core/fusion/FusionClient.ets", [
    ("      return '链路自检'", "      return '一条记录'"),
    ("return s.substring(3).trim().length > 0 ? s.substring(3).trim() : '链路自检'",
     "return s.substring(3).trim().length > 0 ? s.substring(3).trim() : '一条记录'"),
    (" * 融合链路客户端 —— 鸿蒙端与三端共享中枢对话的唯一出口。",
     " * 记忆同步客户端 —— 鸿蒙端读写共享记忆的唯一出口。"),
    ("""      result.hint = '融合链路中枢未连接：请在电脑上启动虚穹枢（node start.js --no-open），'
        + '并配好 ECHO 端口映射或局域网地址。App 其余功能不受影响。'""",
     """      result.hint = '当前使用本机数据：连上电脑上的内核后，记忆会自动同步，'
        + 'App 其余功能不受影响。'"""),
])

print("DONE")
