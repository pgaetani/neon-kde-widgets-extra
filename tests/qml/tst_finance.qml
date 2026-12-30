// SPDX-FileCopyrightText: 2026 pgaetani <https://github.com/pgaetani/neon-kde-widgets-extra>
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtTest
import "../../neon-forex/contents/ui/pairs.js" as Pairs
import "../../neon-stocks/contents/ui/stocks.js" as Stocks

Root {
    TestCase {
        name: "Pairs"
        function test_parse_data() {
            return [{ tag: "plain", text: "EUR/USD", key: "EUR/USD" }, { tag: "loose", text: " eur / usd ", key: "EUR/USD" },
                    { tag: "no slash", text: "EURUSD", key: undefined }, { tag: "digits", text: "E1R/USD", key: undefined },
                    { tag: "injection", text: "EUR/USD&base=X", key: undefined }, { tag: "empty", text: "", key: undefined }];
        }
        function test_parse(d) { compare(Pairs.parse(d.text)?.key, d.key); }
        function test_parseAll() {
            compare(Pairs.parseAll(["EUR/USD", "x", "eur/usd", "USD/CNY"]).map(p => p.key).join(), "EUR/USD,USD/CNY");
            compare(Pairs.parseAll(undefined).length, 0);
        }
        function test_format_data() {
            return [{ tag: "tiny", rate: 0.0114081, want: "0.011408" }, { tag: "one", rate: 1.08412, want: "1.0841" },
                    { tag: "tens", rate: 97.123, want: "97.12" }, { tag: "large", rate: 17312.4, want: "17312" },
                    { tag: "none", rate: NaN, want: "--" }, { tag: "zero", rate: 0, want: "--" }];
        }
        function test_format(d) { compare(Pairs.format(d.rate), d.want); }
    }

    TestCase {
        name: "Stocks"
        function test_parse_data() {
            return [{ tag: "symbol", text: "aapl", want: "AAPL||" }, { tag: "all", text: "AAPL|Apple|120.5", want: "AAPL|Apple|120.5" },
                    { tag: "index", text: "^GSPC", want: "^GSPC||" }, { tag: "future", text: "GC=F", want: "GC=F||" },
                    { tag: "path", text: "../x", want: null }, { tag: "query", text: "A?b=c", want: null },
                    { tag: "empty", text: "", want: null }];
        }
        function test_parse(d) {
            const s = Stocks.parse(d.text);
            compare(s ? [s.symbol, s.name, s.breakEven].join("|") : null, d.want);
        }
        function test_linesSurviveARoundTrip() {
            compare(Stocks.toLine("AAPL", "", ""), "AAPL");
            compare(Stocks.toLine("AAPL", "", "12"), "AAPL||12");
            compare(Stocks.toLine("AAPL", "a|b", ""), "AAPL|a b");
        }
        function test_priceOf() {
            compare(Stocks.priceOf("12,5"), 12.5);
            verify(isNaN(Stocks.priceOf("")));
            verify(isNaN(Stocks.priceOf("-3")));
        }
        function test_format() {
            compare(Stocks.format(12345.6, 2), "12346");
            compare(Stocks.format(140.114, 2), "140.11");
            compare(Stocks.format(0.00001234, 2), "0.0000123");
        }
        function test_step() {
            compare(Stocks.stepOf(Stocks.rangeOf("ytd"), new Date(2026, 0, 5)), "60m");
            compare(Stocks.stepOf(Stocks.rangeOf("ytd"), new Date(2026, 5, 5)), "1d");
            compare(Stocks.rangeOf("nonsense").key, "ytd");
        }
        function chart(meta, close) { return { chart: { result: [{ meta: meta, indicators: { quote: [{ close: close }] } }] } }; }
        function test_readChart() {
            const q = Stocks.readChart(chart({ regularMarketPrice: 110, previousClose: 100, chartPreviousClose: 88, currency: "USD",
                                               fullExchangeName: "NasdaqGS", instrumentType: "EQUITY" }, [90, null, 105, 108]));
            fuzzyCompare(q.dayChange, 10, 0.001);
            fuzzyCompare(q.rangeChange, 25, 0.001);
            compare(q.samples.join(), "90,105,110");
            compare(q.exchange, "NASDAQ");
            compare(q.currency, "USD");
        }
        function test_unusableReplies_data() {
            return [{ tag: "null", body: null }, { tag: "error", body: { chart: { result: null, error: {} } } },
                    { tag: "no price", body: chart({}, []) }, { tag: "list", body: [] }];
        }
        function test_unusableReplies(d) { compare(Stocks.readChart(d.body), null); }
    }
}
