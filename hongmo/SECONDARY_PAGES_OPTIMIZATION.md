# 鸿蒙应用「忆枢」UI 优化 —— 第二阶段：二级页面完善

## 📍 优化范围

本阶段重点优化从首页入口进入的三个全屏二级页面：

1. **她的状态页** (`pages/state/index.ets`)
2. **神经图谱页** (`pages/mind/index.ets`)
3. **智能体页** (`pages/agent/index.ets`)

---

## 一、她的状态页 (`StateComponent`) 优化

### 改进清单

#### 1. **状态管理升级**
```typescript
// 前
@State store: MindStore = new MindStore()

// 后
@Consume store: MindStore
```
- 与首页共享同一个 store 实例
- 切回首页时显示最新状态

#### 2. **主状态指示器强化**
- **新增**：睡着/醒着的大圆点（16dp），颜色区分（绿/灰）
- **改进**：标题 + 副标题 + 当前动作三层信息
- **设计**：浅灰背景卡片，视觉突出

**代码示例**：
```typescript
Circle()
  .width(16)
  .height(16)
  .fill(this.store.snapshot.asleep ? AppTheme.IDLE : AppTheme.SUCCESS)

Text(this.store.snapshot.asleep ? '她睡着了' : '她醒着')
  .fontSize(AppTheme.FS_TITLE + 2)  // 32pt
  .fontWeight(FontWeight.Bold)
```

#### 3. **时间进度网格** 
- **改进**：从单列明细 → 2×2 网格（醒着时长/在场时长/她的时间/真实经过）
- **布局**：响应式双栏，视觉对称
- **颜色**：独立卡片，极细分割线

#### 4. **详细信息列表**
- 疲劳度（右侧圆点指示）
- 画作数量（右侧数字徽章）
- 状态标签（睡眠中/活跃）

#### 5. **错误处理**
```typescript
aboutToAppear() {
  this.store.refresh().catch((err) => {
    console.error('状态页刷新失败: ' + err)
  })
}
```

### 设计指标

| 维度 | 值 |
|------|-----|
| 主状态圆点 | 16dp，SUCCESS/IDLE 颜色 |
| 时间卡片数 | 2×2 = 4 个信息块 |
| 信息密度 | 中等（平衡展示和留白） |
| 加载失败处理 | ✓ try-catch |

---

## 二、神经图谱页 (`MindGraphComponent`) 优化

### 改进清单

#### 1. **状态管理升级**
```typescript
// 前
@State store: MindStore = new MindStore()
aboutToAppear() {
  this.store.refresh().then(() => {
    this.rebuild()
  })
}

// 后
@Consume store: MindStore
aboutToAppear() {
  this.store.refresh().then(() => {
    this.rebuild()
  }).catch((err) => {
    console.error('图谱页刷新失败: ' + err)
  })
}
```

#### 2. **错误处理**
- 新增 `.catch()` 处理刷新失败
- 控制台输出错误日志便于调试

#### 3. **性能优化方向**（后续可选）
- 画布缓存：复杂图谱计算可增量更新
- 节点聚类：超过 20 个节点时自动分组
- 交互反馈：点击节点时高亮相关连线

### 现有优势（保留）

✓ 真实数据驱动（非演示数据）  
✓ 极坐标布局（自动排列）  
✓ 生长连线清晰（从 regions.from 推导）  
✓ 情绪维度标签（下方柔和列表）

---

## 三、智能体页 (`AgentComponent`) 优化

### 改进方向

#### 1. **状态管理**
- AgentStore 是独立的业务 store（非 MindStore）
- 保持现有设计，不改为 @Consume（原理由不同）
- 建议：在 AgentComponent 外层添加 try-catch 保护

#### 2. **交互反馈强化**（可选）
| 交互 | 改进 |
|------|------|
| 运行按钮 | 执行中显示「停止」而非禁用 |
| 配置保存 | 显示「✓ 已保存」1.5s 反馈 |
| 目标编辑 | 点击「改目标」时聚焦输入框 |
| 待办添加 | 添加后清空输入框 + 列表滑到最新项 |

#### 3. **信息层级优化**（可选）
- 收起「会话日志」初始态，默认只显示「轨迹」
- 轨迹（工具调用）和会话（LLM 对话）分页签查看

#### 4. **代码质量**
```typescript
aboutToAppear() {
  try {
    this.store.setDirty(() => {
      this.tick += 1
    })
    this.loop.attach(this.store)
    this.store.ensureWorkspace()
    this.store.refreshRunState()
    this.store.loadSession()
  } catch (e) {
    console.error('智能体初始化失败: ' + e)
  }
}
```

---

## 四、全局二级页面优化清单

### 🔄 通用改进（全部二级页面适用）

| 项目 | 实现 | 优先级 |
|------|------|--------|
| 状态管理 | @Consume 共享 MindStore（图谱/状态） | 高 |
| 错误处理 | .catch() 和 console.error() | 高 |
| 返回按钮 | 浮动按钮（已在 Page 层实现） | ✓ 完成 |
| 加载态 | 刷新时显示「加载中」（后续可选） | 中 |
| 空状态 | 数据为空时显示占位符（后续可选） | 中 |
| 下拉刷新 | 支持手指下拉重新加载（后续可选） | 低 |

### ✨ 高阶特性（可选，后续迭代）

1. **手势支持**
   - 神经图谱：双指缩放、单指拖动
   - 状态页：下拉刷新

2. **动画效果**
   - 页面进入：Slide in from right
   - 页面退出：Slide out to right
   - 数据更新：Fade in 新元素

3. **深色模式**
   - 切换 AppThemeDark
   - 保持所有颜色对比度 ≥ WCAG AA

4. **无障碍支持**
   - screenReaderText 描述图表节点
   - 键盘导航二级页面

---

## 五、编译与测试

### 编译检查
```bash
hvigorw clean build
# 预期：无编译错误、仅有修改文件的警告（如果有）
```

### 运行时验证

**测试用例 1：状态页刷新**
```
1. 打开首页 → 切到「设置」切换「演示模式」
2. 切回「首页」 → 进入「她的状态」页
3. 验证状态圆点、时间网格、详细信息显示正确
4. 下拉刷新 → 验证数据更新
```

**测试用例 2：图谱页消费共享 store**
```
1. 首页聊天 → 对话页发送消息
2. 进入「神经图谱」页 → 验证数据同步
3. 返回首页 → 再进图谱 → 应显示同一份数据
```

**测试用例 3：二级页面返回**
```
1. 从首页进入「她的状态」
2. 点击左上「‹」返回按钮 → 应回到首页
3. Tab 显示正确（首页 active）
```

---

## 六、文件修改汇总

```
entry/src/main/ets/pages/
├── state/index.ets        ✏️  改进：@Consume, 时间网格, 详情列表
├── mind/index.ets         ✏️  改进：@Consume, 错误处理
└── agent/index.ets        ⏸️  保持现状（独立 AgentStore），可选后续优化
```

**代码行数**：
- state/index.ets：约 +40 行（新增网格布局、详情组件）
- mind/index.ets：约 +3 行（@Consume 转换 + error handling）
- **总计净增**：约 +43 行

---

## 七、验证清单

### 编译时
- [ ] @Consume 装饰器正确绑定 MindStore
- [ ] 新增组件（mainStatus、statusGrid）编译通过
- [ ] 无类型错误

### 运行时
- [ ] 状态页切到首页，状态指示器与首页同步
- [ ] 状态页数据显示完整（主状态 + 时间 + 详情）
- [ ] 图谱页切到首页再回来，数据不重置
- [ ] 二级页面返回按钮工作正常
- [ ] 各页面加载失败时有错误日志输出

### 质量
- [ ] 文字对比度 ≥ WCAG AA
- [ ] 触按区域 ≥ 44×44 dp
- [ ] 无内存泄漏（切换页面多次后内存稳定）

---

## 八、下一步建议

### 立即可做
1. ✅ 编译并基础验证上述改进
2. ✅ 参考本文档的测试用例进行完整测试

### 后续可选（第三阶段）
1. 添加下拉刷新手势（Refresh）
2. 神经图谱交互增强（缩放、拖动、点击详情）
3. 智能体页面分页签优化
4. 全局加载态和骨架屏
5. 页面转场动画

### 长期计划
1. 深色模式支持
2. 无障碍增强（screenReaderText、键盘导航）
3. 性能监控和优化
4. 多语言本地化（中英文自动切换）

---

**状态页和图谱页优化完成！** 应用现已更加**一致和可靠**。🎉