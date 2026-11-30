---
name: bigbrother-backend
description: Use when developing or troubleshooting BigBrother's backend/ FastAPI routes, data providers, A-share and ETF market data, minute coverage, Volume Profile, request logs, or Python tests.
---

# BigBrother Backend

先读[根目录的后端与数据源规则](../../../../AGENTS.md)。在 `backend/` 使用装有 `requirements.txt` 中依赖的 Python 环境。[行情 API](../../../../docs/backend/backend-stocks-api.md)记录请求、响应和数据单位。

## 找到改动入口

- 从 `main.py` 查应用入口。`app/api/stock.py` 处理个股查询，`kline.py` 查 K 线，`volume_profile.py` 算成交量分布，`etf_index.py` 查 ETF 份额和收盘走势。
- 查 K 线时，先在 `app/api/kline.py` 核对请求与返回，再到 `app/models/kline/provider.py` 检查分页、字段解析和周期映射。核对分布与图表是否用同口径的 `Adjust.QFQ` 数据。
- 查分布覆盖不足时，从 `app/api/volume_profile.py` 的 `get_volume_profile()` 和 `validate_minutes()` 核对区间、交易日、分钟记录和日线对账，再对照 `profile_minutes` 取数日志中的实际覆盖。`app/api/errors.py` 将覆盖错误映射为 HTTP 409，并在 `data.data_quality` 返回质量详情。日志按请求 ID 串联，复用 `app/core/logger.py` 和 `app/core/request_logging.py`。

## 验证

- `python main.py` 在本机端口 8000 启动开发服务，接口文档在 `/docs`。
- `python -m unittest discover -s tests` 运行现有测试。可加 `-p 'test_stock_minute_profile.py'` 单独复现分钟缺失、重复或日线对账失败，测试用固定数据，不需要访问行情服务器。
- `python -m compileall -q app main.py` 检查语法。Provider 的真实连通性和覆盖与离线测试分别报告。
