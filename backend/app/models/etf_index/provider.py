"""从通达信读取指数与 ETF 的日线收盘价。"""

from datetime import date, datetime
from math import isfinite

from easy_tdx import MacClient, Period
from easy_tdx.mac.enums import Adjust

from app.core.exceptions import ProviderUnavailable
from app.core.market_connection import MAC_SERVERS, fetch_market_data
from app.core.market_time import CHINA

from .model import EtfPoint


class EtfIndexProvider:
    def get_closes(self, symbol: str, start: date, end: date) -> list[EtfPoint]:
        code, exchange = symbol.split(".")
        market = 1 if exchange == "SH" else 0
        precision = 3 if code.startswith(("5", "15")) else 2

        def read(client: MacClient, _deadline: float) -> list[EtfPoint]:
            # 通达信按最新向前分页，用自然日数覆盖包含节假日的查询区间。
            count = (datetime.now(CHINA).date() - start).days + 1
            frame = client.get_stock_kline(market, code, Period.DAILY, count=count, adjust=Adjust.NONE)
            if frame.empty:
                raise ProviderUnavailable("通达信未返回日线")
            closes = {}
            for row in frame.to_dict("records"):
                day = row["datetime"].date()
                close = float(row["close"])
                if start <= day <= end and isfinite(close) and close > 0:
                    closes[day] = round(close, precision)
            return [EtfPoint(day, close) for day, close in sorted(closes.items())]

        return fetch_market_data(MacClient, MAC_SERVERS, "ETF 指数日线", read)
