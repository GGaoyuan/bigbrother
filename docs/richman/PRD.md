# BigBrother Richman 产品需求文档

> 更新日期为 2026-11-30。`[x]` 表示当前代码已有实现，`[ ]` 表示待完成。

Richman 是 BigBrother 的 Flutter 桌面端，构建目标为 Windows 和 macOS。[架构](architecture.md) · [启动说明](../../richman/README.md)

## 当前状态

- [x] 已建立原生 Flutter 桌面工作区。应用启动时窗口最大化，保留系统窗口按钮。
- [x] 顶部标签是工作区入口，通过 `+` 新建标签，也可切换和关闭。每个标签有独立的工作区、侧栏和当前页面，切换后保留各自的页面状态。
- [x] 点击左下角猫猫按钮打开侧栏。应用从 `richman/data/workspace_items.json` 读取 21 个功能条目，按配置顺序展示，首项为启动页。选择后切换当前标签的页面。
- [x] 国家队ETF 使用独立页面，新标签和待接入功能共用 `EmptyPage`。标签区域与标签栏归入 `workspace/`，侧栏和猫猫入口归入 `component/`。工作区按配置 ID 显示当前标签的页面。
- [ ] 国家队ETF 行情数据和图表接入。
- [ ] 逐项接入原生 Flutter 功能页面和图表。

## 桌面端取数方案

- [ ] Flutter 启动并管理一个常驻的本地 Python 子进程。Python 负责行情取数和数据处理，Flutter 负责界面。
- [ ] Flutter 与 Python 通过标准输入和输出交换逐行 JSON 消息，按请求 ID 匹配结果。Python 日志写入标准错误，便于独立查看。
- [ ] 桌面端随应用分发 Python 运行时和取数依赖，验证安装后能在目标操作系统上启动进程并获取数据。

## 变更记录

### 2026-11-30

- 建立独立 PRD，记录 Flutter 项目现状和常驻 Python 方案。
- 添加 `flutter_riverpod`、`flutter_inappwebview`、ECharts、Lightweight Charts、`easy_tdx` 和 PyInstaller。
- 实现原生 Flutter 工作区、窗口最大化、猫猫侧栏和顶部标签，并记录原生优先的架构。
- 移除 Web 和 Linux 构建目标及 WebView 和 JavaScript 图表依赖。将工作区条目移入 `data/`，补充架构文件树。
- 拆分顶部栏、侧栏、新标签页与国家队ETF 模块，加入工作区路由并记录模块规则。
- 将猫猫菜单按钮封装为独立组件，切换标签时即时更新页面内容。
- 将顶部标签作为根组件，每个标签拥有独立的 Workspace 和 Router。
- 将顶部标签入口、工作区容器和 Router 集中在 `lib/workspace/`。
- 将完整页面与界面组件分别归入 `page/` 和 `component/`。
- 界面和 Riverpod Provider 改为同目录分文件，统一侧栏与猫猫按钮的命名。
- 新标签和待接入功能统一使用 `page/empty/empty_page.dart`。
- 将工作区根组件及其 Provider 统一命名为 `workspace_area`。
- 将单标签工作区改名为 `workspace_body`，在该组件中选择页面并移除独立 Router。
- 将侧栏和工作区共用的 `WorkspacePageModel` 模型提取到独立文件。
