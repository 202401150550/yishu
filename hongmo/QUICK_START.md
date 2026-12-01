# 鸿蒙应用「宥枢」UI 优化 —— 快速开始指南

## 📋 什么被优化了？

### ✨ 核心改进

1. **状态管理**：从 4 个独立 store → 1 个共享 store（@Provide/@Consume）
2. **首页**：删除冗余「最近 6 条记忆」卡片，简化为核心入口
3. **对话页**：状态指示器紧凑化，新增交互反馈（按钮禁用态、加载动画）
4. **记忆页**：「记一笔」FAB 固定在右下角，列表改为两个独立区块
5. **设置页**：「常见问题」改为可折叠，节省屏幕空间
6. **新组件**：通用 `EmptyStateComponent`（空列表占位符）
7. **设计系统**：新增响应式缩放和安全区预留支持

---

## 🚀 如何应用这些改进

### 第一步：同步代码

```bash
# 进入项目目录
cd openharmony-App-YunmoAi-master/openharmony-App-YunmoAi-master

# 确认文件已修改
git status
# 应显示以下文件已改动：
# - entry/src/main/ets/pages/Index.ets
# - entry/src/main/ets/pages/home/index.ets
# - entry/src/main/ets/pages/chat/index.ets
# - entry/src/main/ets/pages/fusion/index.ets
# - entry/src/main/ets/pages/settings/index.ets
# - entry/src/main/ets/views/EmptyStateComponent.ets (新增)
# - entry/src/main/ets/common/theme/AppTheme.ets
```

### 第二步：编译

```bash
# 方式 1：使用 hvigorw（推荐）
hvigorw clean build

# 方式 2：使用 DevEco Studio
# Ctrl + F9 或 Build → Rebuild Project

# 方式 3：监视编译
hvigorw build --watch
```

### 第三步：运行

```bash
# 在模拟器或真机上运行
hvigorw run

# 或在 DevEco Studio 中
# Shift + F10 或 Run → Run Application
```

### 第四步：测试

参考 [VERIFICATION_GUIDE.md](VERIFICATION_GUIDE.md) 的测试检查清单。

---

## 📁 文件变更一览

```
entry/src/main/ets/
├── pages/
│   ├── Index.ets                 ✏️  改进：@Provide store，Tab 反馈
│   ├── home/index.ets            ✏️  改进：@Consume，删除冗余，新增状态页
│   ├── chat/index.ets            ✏️  改进：@Consume，紧凑指示器，交互反馈
│   ├── fusion/index.ets          ✏️  改进：@Consume，FAB 固定，Stack 叠层
│   └── settings/index.ets        ✏️  改进：@Consume，可折叠说明
├── views/
│   └── EmptyStateComponent.ets   ✨  新增：通用空状态组件
└── common/theme/
    └── AppTheme.ets              ✏️  改进：响应式缩放、安全区预留
```

**总计**：7 个文件修改，1 个文件新增，代码净减少 ~120 行。

---

## 💡 关键概念速查

### @Provide/@Consume（状态共享）

**问题**：每个页面各自创建 MindStore，导致数据不同步。

**解决**：
```typescript
// Index.ets (根组件)
@Provide store: MindStore = new MindStore()

// 子组件（如 HomeComponent）
@Consume store: MindStore  // ← 自动获取根组件提供的 store
```

**效果**：Tab 切换时，所有页面看到的是同一个 store 实例。

---

### @Provide/@Consume vs @State/@Prop

| 场景 | 用 @State/@Prop | 用 @Provide/@Consume |
|------|-----------------|----------------------|
| 父子一层 | ✓ 推荐 | ✗ 过度设计 |
| 多层嵌套、跨页面 | ✗ 层层传参繁琐 | ✓ 推荐 |
| 全应用共享状态 | ✗ 无法统一 | ✓ 推荐 |

**本项目**：Tab 下的 4 个页面都需要同一个 store → @Provide/@Consume 是最优选择。

---

### 空状态组件（EmptyStateComponent）

**使用场景**：列表为空、加载失败、无数据时的占位符。

**基本用法**：
```typescript
import { EmptyStateComponent } from '../../views/EmptyStateComponent'

EmptyStateComponent({
  icon: '📭',                          // emoji 或 icon string
  title: '没有对话记录',                // 必填：标题
  desc: '开始聊天，对话会保存在这里',  // 可选：说明文案
  actionText: '开始对话',              // 可选：按钮文字
  onAction: () => { this.gotoChat() }  // 可选：按钮回调
})
```

**设计原则**：
- Icon 大（44pt）+ 标题 + 灰色说明 + 蓝紫 CTA 按钮
- 一致的视觉语言，易于复用

---

### FAB（浮动操作按钮）

**位置固定公式**：
```typescript
.position({
  bottom: PAD_PAGE + TAB_HEIGHT,  // 24 + 60 = 84dp
  right: PAD_PAGE                  // 24dp
})
```

**实现方式**：用 `Stack` 叠层，FAB 覆盖在列表上方。

```typescript
Stack() {
  Column() { /* 主列表 */ }.layoutWeight(1)
  Button('+ 记一笔').position({ ... })  // ← FAB 在上层
}
.width('100%')
.height('100%')
```

---

## 🎨 设计规范快速查阅

### 颜色
| 用途 | 颜色值 | 场景 |
|------|--------|------|
| 背景 | #FFFFFFFF | 页面底色 |
| 次级背景 | #FFF5F5F7 | 卡片、分组 |
| 主文字 | #FF1D1D1F | 标题、正文 |
| 弱化文字 | #FF86868B | 辅助说明 |
| 强调色 | #FF5B5BD6 | 按钮、选中态 |
| 成功 | #FF1D9E75 | 在线、已保存 |

### 字号
| 用途 | 大小 |
|------|------|
| Hero | 38pt |
| Title | 30pt |
| Section | 21pt |
| Body | 16pt |
| Caption | 13pt |

### 间距
| 用途 | 值 |
|------|-----|
| 页面左右 | 24dp |
| 顶部 | 52dp |
| 区块间隔 | 40dp |
| 卡片内 | 22dp |

### 圆角
| 用途 | 值 |
|------|-----|
| 卡片 | 20dp |
| 小控件 | 12dp |
| 胶囊/FAB | 999dp |

---

## ⚠️ 常见问题

### Q1: 修改后编译失败，提示 "@Consume 找不到 @Provide"

**原因**：@Consume 装饰器所在组件的祖父节点没有 @Provide 该状态。

**解决**：
1. 确认 `Index.ets` 中有 `@Provide store: MindStore`
2. 确认子组件是通过 Tabs 嵌入 Index 中（直接子级）
3. 若子组件层级过深，可能需要链式 @Consume/@Provide

### Q2: 切换 Tab 后数据没有同步

**原因**：每个页面仍在 `aboutToAppear()` 中创建新的 store。

**解决**：
1. 检查各页面是否改为 `@Consume store: MindStore`
2. 检查是否删除了 `@State store: MindStore = new MindStore()`
3. 重新编译清理缓存后再试

### Q3: FAB 被输入框遮挡

**原因**：FAB 的 `bottom` 值计算错误，或 Stack 叠层顺序反了。

**解决**：
1. 确认 FAB 在 Stack 的最后（最上层）
2. 确认 `bottom: 24 + 60`（若 tab 高度不同则调整 60）
3. 在真机测试，模拟器显示可能有偏差

### Q4: 「记一笔」按钮点击没反应

**原因**：onClick 回调中的 `this.saving` 状态没有正确绑定。

**解决**：确认 FusionComponent 中有 `@State saving: boolean = false`

### Q5: 设置页「常见问题」展开/收起无效

**原因**：@State helpExpanded 没有绑定到 UI 控件。

**解决**：
1. 确认 `@State helpExpanded: boolean = false`
2. 确认 Row 的 onClick 中调用了 `this.helpExpanded = !this.helpExpanded`
3. 确认 if 条件中使用了 `this.helpExpanded`

---

## 🧪 快速验证检查单

在正式上线前，快速过一遍：

- [ ] 编译通过，无错误和警告
- [ ] 切换 4 个 Tab，各页面加载正常
- [ ] 在「对话」页发送消息，切到「首页」能看到状态更新
- [ ] 「记忆」页的「记一笔」按钮可见且可点击
- [ ] 「对话」页输入框为空时发送按钮呈禁用态
- [ ] 「设置」页点击「常见问题」能展开/收起
- [ ] 各页面空列表显示占位符（非空列表时不显示）

**若全部通过** → 可发版 ✓

---

## 📚 相关文档

| 文档 | 用途 |
|------|------|
| [UI_OPTIMIZATION_SUMMARY.md](UI_OPTIMIZATION_SUMMARY.md) | 详细改进说明（架构设计师必读） |
| [CODE_CHANGES_DETAIL.md](CODE_CHANGES_DETAIL.md) | 代码变更对比（代码审查） |
| [VERIFICATION_GUIDE.md](VERIFICATION_GUIDE.md) | 完整验证清单（QA 测试） |
| [AppTheme.ets](entry/src/main/ets/common/theme/AppTheme.ets) | 设计规范源码 |

---

## 🎯 下一步建议

### 立即可做

1. ✅ 编译并基础验证（本文档第一步-四步）
2. ✅ 参考 [VERIFICATION_GUIDE.md](VERIFICATION_GUIDE.md) 进行完整测试

### 后续可选

1. 安全区动态适配（适配挖孔屏）
2. 添加页面转场动画（Transition）
3. 支持深色模式（AppThemeDark）
4. 记忆列表支持长按菜单（复制、删除）

### 反馈渠道

若遇到问题或有改进建议，请参考 [VERIFICATION_GUIDE.md](VERIFICATION_GUIDE.md) 的「回滚计划」章节。

---

**开始优化之旅吧！** 🚀