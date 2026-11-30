"""通过 AKShare 读取沪深交易所披露的场内 ETF 份额。"""

from concurrent.futures import ThreadPoolExecutor
from datetime import date, timedelta
from math import isfinite

from akshare import fund_etf_scale_sse, fund_scale_daily_szse
from pandas import DataFrame
from requests.exceptions import RequestException

from app.core.logger import log_provider

from .model import DailyEtfShares, Exchange


# 多个区间共用并发上限，避免同时堆积过多上交所请求。
_SHANGHAI_CONCURRENCY = 6
_shanghai_workers = ThreadPoolExecutor(max_workers=_SHANGHAI_CONCURRENCY)


def _read_rows(frame: DataFrame, date_column: str, dates: set[date], result: DailyEtfShares) -> None:
    columns = [date_column, "基金代码", "基金份额"]
    for day, code, shares in frame[columns].itertuples(index=False, name=None):
        if day not in dates or not isinstance(code, str) or len(code) != 6 or not code.isdigit():
            continue
        value = None
        if isinstance(shares, (float, int)) and isfinite(shares) and shares >= 0:
            # AKShare 已把上交所的万份转换为份，允许浮点乘法的尾差。
            nearest = round(shares)
            if abs(shares - nearest) < 0.001:
                value = nearest
        daily = result.setdefault(day, {})
        daily[code] = value if daily.get(code, value) == value else None


class EtfSharesProvider:
    def get_daily_shares(self, exchange: Exchange, days: tuple[date, ...]) -> DailyEtfShares:
        result: DailyEtfShares = {}
        if not days:
            return result

        if exchange == "SH":
            def load(day: date):
                try:
                    return day, fund_etf_scale_sse(date=day.strftime("%Y%m%d")), None
                except (RequestException, OSError, KeyError, ValueError, TypeError) as exc:
                    return day, None, str(exc)

            # 每个交易日只下载一张全量表，五组指数共用。
            # 分小批提交，避免一个长区间把其他区间的请求全部挡在队列后面。
            for offset in range(0, len(days), _SHANGHAI_CONCURRENCY):
                batch = days[offset:offset + _SHANGHAI_CONCURRENCY]
                for day, frame, error in _shanghai_workers.map(load, batch):
                    if frame is None:
                        log_provider("failed", "AKShare", "etf_shares_sh", date=day, reason=error)
                    elif not frame.empty:
                        _read_rows(frame, "统计日期", {day}, result)
        else:
            start, last = days[0], days[-1]
            trading_days = set(days)
            while start <= last:
                # 深交所单次最多六个月，以较短区间降低文件大小和超时概率。
                end = min(start + timedelta(days=83), last)
                try:
                    frame = fund_scale_daily_szse(
                        start_date=start.strftime("%Y%m%d"), end_date=end.strftime("%Y%m%d"), symbol="ETF",
                    )
                    if not frame.empty:
                        _read_rows(frame, "日期", trading_days, result)
                except (RequestException, OSError, KeyError, ValueError, TypeError) as exc:
                    log_provider("failed", "AKShare", "etf_shares_sz", start=start, end=end, reason=str(exc))
                start = end + timedelta(days=1)
        return result
