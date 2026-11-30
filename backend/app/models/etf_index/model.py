"""定义 ETF 指数图表的数据点。"""

from dataclasses import dataclass
from datetime import date


@dataclass(frozen=True, slots=True)
class EtfPoint:
    date: date
    value: float | None
