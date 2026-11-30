"""交易日、基金代码及场内份额，单位为份，未知份额用 None。"""

from datetime import date
from typing import Literal


Exchange = Literal["SH", "SZ"]
DailyEtfShares = dict[date, dict[str, int | None]]
