import io
from contextlib import redirect_stdout
from datetime import date, datetime
from threading import Event
from unittest import TestCase
from unittest.mock import patch

from easy_tdx import Period
from easy_tdx.mac.enums import Adjust
from fastapi.testclient import TestClient
from pandas import DataFrame

from main import app


class EtfIndexApiTests(TestCase):
    def test_closes_report_separate_units_and_symbols(self):
        with TestClient(app) as client:
            with patch("app.api.etf_index.provider.get_closes", return_value=[]):
                with redirect_stdout(io.StringIO()):
                    response = client.get("/api/v1/etf-index", params={"start": "2024-01-02", "end": "2024-01-03"})
        self.assertEqual(response.status_code, 200)
        series = response.json()["data"]["series"]
        self.assertEqual([(line["symbol"], line["unit"]) for line in series], [
            ("000300.SH", "点"), ("159915.SZ", "元"), ("000688.SH", "点"), ("512890.SH", "元"), ("000905.SH", "点"),
        ])

    @patch("app.api.etf_index.datetime", wraps=datetime)
    def test_default_range_is_three_calendar_years_through_today(self, clock):
        clock.now.return_value = datetime(2024, 2, 29, 11)
        with TestClient(app) as client:
            with patch("app.api.etf_index.provider.get_closes", return_value=[]) as closes:
                with redirect_stdout(io.StringIO()):
                    response = client.get("/api/v1/etf-index")
        data = response.json()["data"]
        self.assertEqual((data["start"], data["end"]), ("2021-02-28", "2024-02-29"))
        self.assertEqual(closes.call_args.args[1:], (date(2021, 2, 28), date(2024, 2, 28)))

    def test_share_history_sums_both_markets_by_trading_day(self):
        from app.api import etf_index
        from app.models.calendar.model import TradingCalendar

        first = date(2024, 1, 2)
        second = date(2024, 1, 3)
        shanghai = {
            first: {"510300": 200_000_000, "510310": 37_000_000, "512890": 22_000_000, "562070": 1_000_000_000},
            second: {"510300": 240_000_000, "512890": 25_000_000},
        }
        shenzhen = {
            first: {
                "159919": 150_000_000, "159915": 80_000_000, "159949": 85_000_000,
                "159307": 33_000_000, "159549": 90_000_000, "158023": 77_000_000,
            },
        }
        shenzhen_started = Event()

        def fetch(exchange, _days):
            if exchange == "SZ":
                shenzhen_started.set()
                return shenzhen
            self.assertTrue(shenzhen_started.wait(timeout=1))
            return shanghai

        with TestClient(app) as client:
            with (
                patch.object(etf_index.calendar_provider, "get_calendar",
                             return_value=TradingCalendar(first, second, (first, second))),
                patch.object(etf_index.shares_provider, "get_daily_shares", side_effect=fetch),
                redirect_stdout(io.StringIO()),
            ):
                response = client.get("/api/v1/etf-index", params={
                    "kind": "shares", "start": "2024-01-02", "end": "2024-01-03",
                })
        self.assertEqual(response.status_code, 200)
        lines = {line["id"]: line for line in response.json()["data"]["series"]}
        self.assertEqual(len(lines), 5)
        self.assertEqual(lines["csi300"]["points"], [
            {"date": "2024-01-02", "value": 3.87},
            {"date": "2024-01-03", "value": None},
        ])
        self.assertEqual(lines["chinext"]["points"][0]["value"], 0.8)
        self.assertEqual(lines["dividend"]["points"][0]["value"], 0.22)

    @patch("app.models.etf_shares.provider.fund_etf_scale_sse")
    def test_share_provider_keeps_units_and_marks_conflicts(self, fetch):
        from app.models.etf_shares.provider import EtfSharesProvider

        day = date(2024, 1, 2)
        fetch.return_value = DataFrame([
            {"统计日期": day, "基金代码": "510300", "基金份额": 199_999_999.99999997},
            {"统计日期": day, "基金代码": "510310", "基金份额": 37_000_000},
            {"统计日期": day, "基金代码": "510310", "基金份额": 38_000_000},
            {"统计日期": day, "基金代码": "512890", "基金份额": -1},
            {"统计日期": date(2024, 1, 3), "基金代码": "510330", "基金份额": 4_000_000},
        ])
        data = EtfSharesProvider().get_daily_shares("SH", (day,))

        fetch.assert_called_once_with(date="20240102")
        self.assertEqual(data, {day: {"510300": 200_000_000, "510310": None, "512890": None}})

    @patch("app.models.etf_index.provider.MacClient")
    def test_provider_returns_raw_etf_close_and_ignores_snapshot_shares(self, factory):
        from app.models.etf_index.model import EtfPoint
        from app.models.etf_index.provider import EtfIndexProvider

        day = date(2024, 1, 2)
        client = factory.return_value.__enter__.return_value
        client.get_stock_kline.return_value = DataFrame([
            {"datetime": datetime(2024, 1, 2), "close": 2.470999956, "float_shares": 5698745.5},
            {"datetime": datetime(2024, 1, 3), "close": 2.5, "float_shares": 5698745.5},
        ])
        rows = EtfIndexProvider().get_closes("159915.SZ", day, day)
        self.assertEqual(rows, [EtfPoint(day, 2.471)])
        args, kwargs = client.get_stock_kline.call_args
        self.assertEqual(args, (0, "159915", Period.DAILY))
        self.assertEqual(kwargs["adjust"], Adjust.NONE)
