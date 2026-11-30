# Richman 架构

Richman 是支持 Windows 和 macOS 的 Flutter 原生桌面应用。图表按原生 Flutter 方案评估，每个业务功能只增加当前需要的文件。

## 当前结构

```text
richman/
├── assets/
│   └── cat.png                 # 猫猫菜单图标
├── data/
│   └── workspace_items.json    # 工作区侧栏条目
├── lib/
│   ├── main.dart               # 应用入口与 Riverpod 根作用域
│   ├── workspace/
│   │   ├── workspace_body.dart # 单个标签的侧栏和内容区
│   │   ├── workspace_body_provider.dart # 配置读取和单标签页面状态
│   │   ├── workspace_page_model.dart # 侧栏和工作区共用的页面模型
│   │   ├── workspace_area.dart # 组装标签栏和各标签工作区
│   │   ├── workspace_area_provider.dart # 标签列表和当前标签
│   │   └── workspace_tab_bar.dart # 顶部标签栏
│   ├── component/
│   │   └── sidebar/
│   │       ├── sidebar.dart
│   │       └── sidebar_enter_button.dart
│   └── page/
│       ├── empty/
│       │   └── empty_page.dart
│       └── national_team_etf/
│           └── national_team_etf_page.dart
├── macos/                     # macOS 窗口与构建
├── windows/                   # Windows 窗口与构建
├── python/
│   ├── requirements.txt       # 行情依赖
│   └── requirements-build.txt # 打包依赖
├── test/
│   └── widget_test.dart       # 工作区交互测试
├── pubspec.yaml               # Flutter 依赖与随包资源
└── pubspec.lock               # Flutter 依赖锁
```

`data/` 存放项目配置和数据。工作区启动时读取随应用打包的 [workspace_items.json](../../richman/data/workspace_items.json)。每项有一个唯一的 `id` 和显示名称 `name`，数组顺序就是侧栏顺序，首项是启动页。

## 运行时层级

```text
WorkspaceArea
├── WorkspaceTabBar
├── 标签 A → WorkspaceBody → 当前页面
└── 标签 B → WorkspaceBody → 当前页面
```

`WorkspaceArea` 管理标签列表和当前选中项。每个标签的 `WorkspaceBody` 持有自己的侧栏和当前页面状态。切换标签时保留各自的工作区实例，关闭标签时释放对应实例。关闭最后一个标签时保留一个空白页。

## 页面、组件与切换规则

- `lib/workspace/` 存放标签区域、标签栏和单标签工作区主体。
- `lib/page/` 存放完整页面。国家队ETF 使用 `national_team_etf/` 中的独立页面。新标签和待接入功能共用 `empty/empty_page.dart`。
- 界面与 Riverpod Provider 放在同一目录的两个文件中，Provider 文件使用同名加 `_provider.dart`，例如 `workspace_area.dart` 和 `workspace_area_provider.dart`。标签栏读取标签区域和工作区主体已有的 Provider。
- `lib/component/` 存放可复用的界面组件。侧栏和猫猫按钮一起放在 `component/sidebar/`。
- 顶部栏读取各标签的当前页标题。侧栏选择只更新所属工作区的页面状态。`WorkspaceBody` 按配置的 `id` 选择页面，`name` 用于显示。
- 新增业务页时，在 `page/` 添加页面，在 `workspace_body.dart` 对应配置 ID。需要侧栏入口时，将同一个 ID 和显示名称添加到 `data/workspace_items.json`。

## 后续接入业务

- 页面使用原生 Widget，涉及共享状态或异步取数时再加该功能的 Provider。多个页面实际共用的组件留在共享位置。
- 需要行情数据时，Flutter 用 `Process.start` 启动一个常驻本地 Python 子进程。行情请求与结果在标准输入输出中逐行传 JSON，按请求 ID 对应，日志走标准错误。取数的 Python 代码及依赖放在 `python/`，沿用项目现有的数据源规则。
- 先让第一个行情页面跑通取数、加载和错误重试，再根据复用需求拆分。实际发布时再验证 Python 打包和目标操作系统兼容性。

实现进度见 [Richman PRD](PRD.md)，开发与检查命令见 [Richman README](../../richman/README.md)。
