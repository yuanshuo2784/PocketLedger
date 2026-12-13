# PocketLedger · 记账

一个给自己用的 iOS 记账 App。SwiftUI，纯本地，无账号无网络，iOS 17+。

## 界面与交互

底部四个入口 + 中央悬浮「记一笔」：

| 页 | 内容 |
|---|---|
| **总览** | 本月结余（数字滚动动画）、收入/支出双指标、今日支出、本月笔数、预算进度环、最近 5 笔 |
| **明细** | 按日分组的流水，日期分组头带当日净额；左右滑动删除；点条目编辑；顶部搜索 |
| **统计** | 环形图（可点分类高亮、扇区加粗）、分类排行带占比条、总支出与占比 |
| **我的** | 净资产、账户余额、本月总预算、分类管理（可新建）、导出 CSV、隐私说明 |

## 动效与视觉

- **AmbientBackground**：两团 26 秒周期的呼吸色团，模拟液态流动背景
- **LiquidGlass**：`.ultraThinMaterial` + 白色高光描边 + 大半径投影，统一卡片质感
- **AnimatedNumber**：`.contentTransition(.numericText())` 滚动数字
- **ProgressRing / 环形图**：spring 缓动填充，点选时扇区线宽变化
- **按压回弹**：所有按钮 `spring(response: 0.28, dampingFraction: 0.7)` 缩放
- **触感反馈**：`UIImpactFeedbackGenerator(.soft)` 轻点、`UINotificationFeedbackGenerator` 保存成功

## 数据

`Application Support/PocketLedger/ledger.json`

- 金额全部以 **分** 存整数，避免浮点误差
- 三种流水：支出 / 收入 / 转账（转账不计入收支统计，只影响账户余额）
- 账户余额 = 期初 + 收入 − 支出 ± 转账
- 首次启动写入 9 个分类、3 个账户、4 笔示例、2 条预算

## 目录

```
PocketLedger/
├── PocketLedger/
│   ├── PocketLedgerApp.swift
│   ├── Info.plist
│   ├── Models/Models.swift        模型 + 金额/日期工具 + DayGroup
│   ├── Store/LedgerStore.swift    状态、聚合、持久化
│   ├── Design/Theme.swift         配色、背景、触感
│   ├── Design/LiquidGlass.swift   玻璃卡片、按钮、数字动画、进度环
│   └── Views/                     Root / Overview / List / Stats / Editor / Settings
├── project.yml
└── .github/workflows/build.yml
```

## 构建

有 Mac：

```bash
brew install xcodegen
cd PocketLedger && xcodegen generate && open PocketLedger.xcodeproj
```

无 Mac：推到 GitHub，Actions 出 unsigned ipa（流程同 PocketTodo）。

## 想加就改这里

| 需求 | 位置 |
|---|---|
| 改主题色 | `Theme.accent` |
| 改卡片圆角/描边 | `LiquidGlass` modifier |
| 加月度趋势折线 | `StatsView` 里新增 Section，用 `store.monthEntries` 按天聚合 |
| 加固定支出/周期性账单 | `Models.swift` 加 `RecurringRule`，Store 里按规则展开 |
| 加 iCloud 同步 | 把 `persist/load` 换成 SwiftData 或 CloudKit |
