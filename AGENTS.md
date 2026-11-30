# BigBrother 项目持久规则

本文件集中维护项目的长期开发规则。项目资料从[文档索引](docs/README.md)查找，跨会话背景记录在 [BigBrother 共用记忆](docs/common/MEM.md)。

## 项目资料组织

- 文档放在 `docs/{backend,webfront,richman,common}/`，设计和实施计划分别放在对应目录的 `specs/` 和 `plans/`。跨项目资料归入 `common`。
- 功能与交付状态分别维护在 [Backend PRD](docs/backend/PRD.md)、[Webfront PRD](docs/webfront/PRD.md) 和 [Richman PRD](docs/richman/PRD.md)。
- 项目技能按相同分组放在 `.agents/skills/` 下。需要记录跨会话事实时，更新唯一的共用记忆 `docs/common/MEM.md`。

## 数据获取优先级

本规则适用于整个项目的数据获取需求，也适用于后续新会话。

按以下顺序检查现成库的能力并选择数据来源：

1. `mootdx`。
2. 其他通达信相关 Python 库，例如 `easy_tdx`、`pytdx`。
3. `akshare`。
4. 其他提供所需数据接口的 Python 库。
5. 以上库均无法满足需求时，说明已检查的库及其限制，先向用户确认；获得明确同意后，才能自行编写爬虫。

- 禁止使用 Tushare 作为数据源。
- 同一种 Model 能由一个库满足需求时，只保留该库的取数实现。股票资料和各周期 K 线使用 `easy_tdx`。交易日历读取 XSHG 离线日历。
- 第三方库能通过参数直接返回所需数据时，在 Provider 直接传参取数。前复权 K 线各周期（含成交量分布用的 1 分钟）统一传 `Adjust.QFQ`。API 直接使用取得的价格进行校验和业务计算，禁止自行计算复权因子或调整行情价格。
- 业务数据和计算结果默认不缓存。每次请求重新取数和计算，只有用户明确要求时才引入缓存。
- 同一业务字段在 API 和 Provider 使用同一命名。K 线周期统一使用 `1d`、`60m`、`5m`，成交量分布另用 `1m`。第三方库的枚举映射只在 Provider 完成。
- 不得跳过现成库的排查，直接自行抓取网站数据。
- 自行请求官网/交易所网站的 JSON 接口、解析网页、模拟浏览器获取数据，也属于第 5 项；公开接口或官方来源不免除确认要求。
- 使用现成数据 Python 库的封装接口（即使该库内部通过 HTTP 获取数据）属于前四项。仅使用 `requests`、`httpx`、`urllib` 等通用 HTTP 库自行抓取，不算使用现成数据接口。
- 这是数据源选型顺序，不表示请求失败时自动切换数据源。未经另外约定，数据源调用失败仍按现有 API 错误约定返回。
- 历史数据源方案只作为记录。当前授权和数据源顺序以本文件为准。

## 后端分层

- `backend/app/api/` 每条业务路由独占一个文件，路由、业务校验和计算放在同一个文件。接口直接调用 Provider 或复用现有 API 模块的函数，取消独立 Service 层及对应的依赖注入。
- `backend/app/models/` 按数据类型分包，例如 `models/kline/`。每个有取数需求的分类包含两个业务文件。`model.py` 定义字段和类型，`provider.py` 提供该分类唯一的取数实现，调用第三方库并将结果解析为模型。应用计算产生的数据只需要对应的 `model.py`。
- `backend/app/core/` 提供通用日志、异常、时间及响应封装。
- `backend/main.py` 组装 FastAPI 应用、中间件和路由。请求沿 API → Provider 处理。
- 优先使用现有库和项目已有能力，只保留当前业务用到的文件与抽象。接口能力已满足需求时直接使用，避免额外包装和重复实现。

## 代码注释

- 项目代码的行内注释、块注释和 docstring 统一使用中文。
- 代码标识符、技术缩写、工具指令及许可证标识沿用原有格式。

## 测试

只有用户明确要求测试时，才运行自动化测试或启动应用验收。日常改动检查代码与配置即可。

## Webfront 约定

以下约定适用于 `webfront/`，包管理使用 npm。

- TypeScript 对象类型、接口字段、对象字面量的属性以及数组元素分别逐行书写。
- Vue 单文件组件保持多行 `script`、`template`、`style` 结构。CSS 选择器、花括号和每条声明分别占行。
- 按上述格式整理直接修改的代码，保留无关实现的现有格式。
- 侧栏配置只包含 `name` 和 `id`，其中 `id` 对应 Vue Router 的路由名。
- 新增模拟行情时，在对应页面标明数据来源。

## Richman 约定

Richman 是当前重点开发的 Flutter 桌面端。完整页面放 `lib/page/`，可复用界面组件放 `lib/component/`，标签区域、工作区容器与路由放 `lib/workspace/`。界面与 Riverpod Provider 分文件、放在同一目录，例如 `example.dart` 和 `example_provider.dart`。目录和路由约定见 [Richman 架构](docs/richman/architecture.md)，开发入口和 SDK 见 [Richman 技能](.agents/skills/richman/bigbrother-richman/SKILL.md)。
