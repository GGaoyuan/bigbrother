"""返回指数 ETF 份额及日线收盘走势。"""

from calendar import monthrange
from concurrent.futures import ThreadPoolExecutor
from contextvars import copy_context
from datetime import date, datetime, timedelta
from typing import Literal

from fastapi import APIRouter
from pydantic import BaseModel

from app.core.exceptions import MarketDataError, UnsupportedMarketData
from app.core.logger import observe_provider
from app.core.market_time import CHINA
from app.core.response import ApiResponse, success_response
from app.models.calendar.provider import TradingCalendarProvider
from app.models.etf_index.model import EtfPoint
from app.models.etf_index.provider import EtfIndexProvider
from app.models.etf_shares.provider import EtfSharesProvider


router = APIRouter()
provider = EtfIndexProvider()
shares_provider = EtfSharesProvider()
calendar_provider = TradingCalendarProvider()

# 创业板、红利低波走势选用对应 ETF 的收盘价。
INDEXES = (
    ("csi300", "沪深300", "000300.SH", "点"),
    ("chinext", "创业板", "159915.SZ", "元"),
    ("star50", "科创50", "000688.SH", "点"),
    ("dividend", "红利低波", "512890.SH", "元"),
    ("csi500", "中证500", "000905.SH", "点"),
)

# 按标的指数收录场内普通 ETF。创业板 50、红利低波 100 和增强产品单独跟踪。
ETF_CODES = {
    "csi300": frozenset("""
        510300 510310 510320 510330 510350 510360 510370 510380 510390
        515130 515310 515330 515350 515360 515380 515390 515660 561930 563520
        159300 159330 159393 159673 159919 159925
    """.split()),
    "chinext": frozenset("""
        159205 159247 159808 159810 159821 159908 159915 159948 159952 159956 159957
        159958 159964 159971 159977
    """.split()),
    "star50": frozenset("""
        588000 588040 588050 588060 588080 588090 588150 588180 588280
        588720 588840 588870 588940 588950 589150 589360 589850
    """.split()),
    "dividend": frozenset("""
        512890 560150 560730 563020 563690 158076 159525 159547
    """.split()),
    "csi500": frozenset("""
        510500 510510 510530 510550 510560 510570 510580 510590 512500 512510
        515190 515530 515550 561350 563750
        159337 159500 159820 159922 159935 159968 159982
    """.split()),
}


class EtfSeries(BaseModel):
    id: str
    name: str
    unit: Literal["亿份", "点", "元"]
    source: str
    symbol: str | None = None
    points: list[EtfPoint]
    notice: str | None = None


class EtfIndexResponse(BaseModel):
    start: date
    end: date
    series: list[EtfSeries]


def _close_series(start: date, end: date) -> list[EtfSeries]:
    series = []
    for key, label, symbol, unit in INDEXES:
        line = EtfSeries(
            id=key, name=f"{label}{'ETF' if unit == '元' else ''}走势",
            unit=unit, source="通达信", symbol=symbol, points=[],
        )
        try:
            with observe_provider("easy-tdx", "etf_close", symbol=symbol, start=start, end=end):
                line.points = provider.get_closes(symbol, start, end)
        except MarketDataError as exc:
            line.notice = str(exc)
        if not line.points and not line.notice:
            line.notice = "所选日期没有收盘数据"
        series.append(line)
    return series


def _share_series(start: date, end: date) -> list[EtfSeries]:
    calendar = calendar_provider.get_calendar()
    days = tuple(day for day in calendar.sessions if start <= day <= end)
    with observe_provider("AKShare", "etf_shares", start=start, end=end, sessions=len(days)):
        with ThreadPoolExecutor(max_workers=1) as executor:
            shanghai_request = executor.submit(copy_context().run, shares_provider.get_daily_shares, "SH", days)
            shenzhen = shares_provider.get_daily_shares("SZ", days)
            shanghai = shanghai_request.result()

    series = []
    for key, label, _, _ in INDEXES:
        codes = ETF_CODES[key]
        includes_shanghai = any(code.startswith("5") for code in codes)
        includes_shenzhen = any(code.startswith("15") for code in codes)
        points = []
        for day in days:
            sh = shanghai.get(day, {})
            sz = shenzhen.get(day, {})
            if (includes_shanghai and not sh) or (includes_shenzhen and not sz):
                points.append(EtfPoint(day, None))
                continue
            values = [value for market in (sh, sz) for code, value in market.items() if code in codes]
            total = sum(values) / 100_000_000 if values and None not in values else None
            points.append(EtfPoint(day, total))
        missing = sum(point.value is None for point in points)
        notice = None
        if not points:
            notice = "区间内暂无已确认的交易日份额"
        elif missing:
            notice = f"{label}ETF 在本区间有 {missing} 个交易日的份额缺失，图上以断点显示"
        series.append(EtfSeries(
            id=key, name=f"{label}ETF总份额", unit="亿份",
            source="沪深交易所（AKShare）", points=points, notice=notice,
        ))
    return series


@router.get("/etf-index", response_model=ApiResponse[EtfIndexResponse], summary="指数 ETF 份额与收盘走势")
def etf_index(
    kind: Literal["close", "shares"] = "close", start: date | None = None, end: date | None = None,
) -> ApiResponse[EtfIndexResponse]:
    now = datetime.now(CHINA)
    today = now.date()
    end = min(end or today, today)
    if start is None:
        year = end.year - 3
        start = date(year, end.month, min(end.day, monthrange(year, end.month)[1]))
    if start > end:
        raise UnsupportedMarketData("查询开始日期不能晚于结束日期")

    if kind == "close":
        last_close = today if now.hour >= 15 else today - timedelta(days=1)
        series = _close_series(start, min(end, last_close))
    else:
        # 当日份额可能尚未确认，等下一天再纳入历史线。
        series = _share_series(start, min(end, today - timedelta(days=1)))
    return success_response(EtfIndexResponse(start=start, end=end, series=series))
