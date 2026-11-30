# BigBrother Backend 产品需求文档

> 更新日期为 2026-11-30。`[x]` 表示当前代码已有实现，`[ ]` 表示待完成。

FastAPI 后端由 API、Models 和 Core 组成，向前端提供市场数据接口。

## 当前实现

- [x] 股票资料和各周期 K 线使用 easy_tdx MAC。成交量分布以同源前复权日线对账，交易日使用 XSHG 离线日历。
- [x] Backend 按请求取数并重新计算成交量分布。开发约定维护在 [AGENTS.md](../../AGENTS.md)。

## 当前接口

接口参数和数据口径详见[行情 API](backend-stocks-api.md)。

- [x] Backend 默认监听 `127.0.0.1:8000`，允许本地 Webfront 开发端口请求，接口无需登录。
- [x] 所有 API 成功及错误响应统一采用 `{ "code": ..., "message": "...", "data": ... }` 结构；由共享 response 模块构造，并统一包装 HTTP、参数校验和未处理异常。
- [x] `GET /api/v1/stocks/{symbol}` 查询真实个股信息。
- [x] `POST /api/v1/stocks/{symbol}/klines` 查询前复权日线、60 分钟和 5 分钟 K 线，请求体支持周期、区间和分页参数。API 和 Provider 统一使用 `1d`、`60m`、`5m`。
- [x] `POST /api/v1/stocks/{symbol}/volume-profile` 以通过校验的原生前复权 1 分钟 K 线估算成交量分布，返回实际分钟区间、来源和数据质量。盘中选择当天时统计截至取数时已结束的整分钟。图表和分布使用同一通达信前复权口径。
- [x] `GET /api/v1/etf-index` 用 `kind=close` 查询通达信日线收盘，用 `kind=shares` 查询并汇总沪深交易所披露的场内 ETF 份额。
- [x] Backend 在控制台输出带请求 ID 的 JSON 日志，记录请求路径、参数、Provider 尝试和失败原因、选中来源、状态码、耗时和完整响应，敏感字段脱敏。

变更历史见[项目沿革](../common/archive/project-history.md)。
