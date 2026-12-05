const test = require("node:test")
const assert = require("node:assert/strict")
const Model = require("../Model.js")

test("normalizeSymbols: arrays are trimmed, upper-cased, de-duplicated", () => {
  assert.deepEqual(Model.normalizeSymbols([" aapl", "NVDA", "aapl", "", null]), ["AAPL", "NVDA"])
})

test("normalizeSymbols: comma/space separated strings work (omarchy bar set without --json)", () => {
  assert.deepEqual(Model.normalizeSymbols("aapl, nvda spcx;googl"), ["AAPL", "NVDA", "SPCX", "GOOGL"])
})

test("normalizeSymbol: Asian market shortcuts map to Yahoo Finance symbols", () => {
  assert.equal(Model.normalizeSymbol("TW:2330"), "2330.TW")
  assert.equal(Model.normalizeSymbol("tw2330"), "2330.TW")
  assert.equal(Model.normalizeSymbol("TWO:6488"), "6488.TWO")
  assert.equal(Model.normalizeSymbol("HK:0700"), "0700.HK")
  assert.equal(Model.normalizeSymbol("JP:7203"), "7203.T")
  assert.equal(Model.normalizeSymbol("KR:005930"), "005930.KS")
  assert.equal(Model.normalizeSymbol("SZ:000001"), "000001.SZ")
  assert.equal(Model.normalizeSymbol("2330.TW"), "2330.TW")
})

test("normalizeSymbols: empty or junk input falls back to the defaults", () => {
  assert.deepEqual(Model.normalizeSymbols(null), Model.DEFAULT_SYMBOLS)
  assert.deepEqual(Model.normalizeSymbols([]), Model.DEFAULT_SYMBOLS)
  assert.deepEqual(Model.normalizeSymbols("   "), Model.DEFAULT_SYMBOLS)
  assert.deepEqual(Model.normalizeSymbols(42), Model.DEFAULT_SYMBOLS)
  assert.deepEqual(Model.normalizeSymbols(null, ["SPY"]), ["SPY"])
})

test("normalizeSymbols: returns a copy, never the shared default array", () => {
  const a = Model.normalizeSymbols(null)
  a.push("X")
  assert.deepEqual(Model.normalizeSymbols(null), Model.DEFAULT_SYMBOLS)
})

test("normalizeWatchlists: supports multiple lists and falls back to legacy symbols", () => {
  assert.deepEqual(Model.normalizeWatchlists([{ name: "US", symbols: ["aapl"] }, { name: "TW", symbols: ["TW:2330", ""] }]), [
    { name: "US", symbols: ["AAPL"] },
    { name: "TW", symbols: ["2330.TW"] }
  ])
  assert.deepEqual(Model.normalizeWatchlists(null, ["msft"]), [{ name: "Main", symbols: ["MSFT"] }])
  assert.equal(Model.activeWatchlistIndex(1, [{}, {}]), 1)
  assert.equal(Model.activeWatchlistIndex(4, [{}, {}]), 0)
  const cloned = Model.cloneWatchlists([{ name: "TW", symbols: ["tw2330"] }])
  assert.deepEqual(cloned, [{ name: "TW", symbols: ["2330.TW"] }])
  assert.deepEqual(Model.normalizeWatchlists({ 0: { name: "QML", symbols: { 0: "TW:2330", length: 1 } }, length: 1 }), [
    { name: "QML", symbols: ["2330.TW"] }
  ])
})

test("refreshMinutes: clamps to >= 1, non-numeric falls back", () => {
  assert.equal(Model.refreshMinutes(15), 15)
  assert.equal(Model.refreshMinutes("3"), 3)
  assert.equal(Model.refreshMinutes(0), 1)
  assert.equal(Model.refreshMinutes(-4), 1)
  assert.equal(Model.refreshMinutes("abc"), 5)
  assert.equal(Model.refreshMinutes(undefined), 5)
  assert.equal(Model.refreshMinutes(null, 7), 7)
})

test("cycleSeconds: 0 is allowed (pinned), negatives and junk fall back", () => {
  assert.equal(Model.cycleSeconds(30), 30)
  assert.equal(Model.cycleSeconds("0"), 0)
  assert.equal(Model.cycleSeconds(-1), 10)
  assert.equal(Model.cycleSeconds("nope"), 10)
  assert.equal(Model.cycleSeconds(undefined, 4), 4)
})

// Trimmed real responses from query1.finance.yahoo.com/v8/finance/chart/<SYM>?range=1d&interval=1d
const AAPL_LINE = JSON.stringify({ chart: { result: [{ meta: {
  currency: "USD", symbol: "AAPL", exchangeName: "NMS", fullExchangeName: "NasdaqGS",
  regularMarketTime: 1786996801, regularMarketPrice: 305.59, fiftyTwoWeekHigh: 344.57,
  fiftyTwoWeekLow: 223.78, regularMarketDayHigh: 307.66, regularMarketDayLow: 302.939,
  regularMarketVolume: 32743947, longName: "Apple Inc.", shortName: "Apple Inc.",
  chartPreviousClose: 305.93, priceHint: 2
}, timestamp: [1786996800], indicators: { quote: [{ close: [305.59] }] } }], error: null } })

const GOOGL_LINE = JSON.stringify({ chart: { result: [{ meta: {
  currency: "USD", symbol: "GOOGL", fullExchangeName: "NasdaqGS", regularMarketPrice: 344.0,
  chartPreviousClose: 345.9, shortName: "Alphabet Inc.", regularMarketTime: 1786996801
} }], error: null } })

const NOT_FOUND_LINE = JSON.stringify({ chart: { result: null,
  error: { code: "Not Found", description: "No data found, symbol may be delisted" } } })

test("chartUrl: encodes the symbol into the v8 chart endpoint", () => {
  assert.equal(Model.chartUrl("AAPL"), "https://query1.finance.yahoo.com/v8/finance/chart/AAPL?range=1d&interval=5m")
  assert.equal(Model.chartUrl("^GSPC"), "https://query1.finance.yahoo.com/v8/finance/chart/%5EGSPC?range=1d&interval=5m")
  assert.equal(Model.chartUrl("AAPL", "1mo"), "https://query1.finance.yahoo.com/v8/finance/chart/AAPL?range=1mo&interval=1d")
})

test("curlCommand: symbols go to curl config on stdin, never argv", () => {
  const spec = Model.curlCommand(["AAPL", "BTC-USD"], "test-agent/1.0")
  const argv = spec.command.join("\u0000")
  assert.ok(!argv.includes("AAPL") && !argv.includes("BTC-USD") && !argv.includes("http"))
  const args = spec.command.slice(-4)
  assert.equal(args[1], "test-agent/1.0")
  assert.equal(args[0], String(Buffer.byteLength(spec.stdin)))
  assert.equal(spec.stdin, 'url = ' + JSON.stringify(Model.chartUrl("AAPL", "1d")) + '\nurl = ' + JSON.stringify(Model.chartUrl("BTC-USD", "1d")) + '\n')
  assert.ok(Model.curlCommand(["AAPL"], "ua", "6mo").stdin.includes(JSON.stringify(Model.chartUrl("AAPL", "6mo"))))
})

test("quoteUrl / shellQuote", () => {
  assert.equal(Model.quoteUrl("BTC-USD"), "https://finance.yahoo.com/quote/BTC-USD")
  assert.equal(Model.shellQuote("it's"), "'it'\\''s'")
})

test("parseChartResponse: successful line", () => {
  const q = Model.parseChartResponse(AAPL_LINE)
  assert.equal(q.error, "")
  assert.equal(q.symbol, "AAPL")
  assert.equal(q.name, "Apple Inc.")
  assert.equal(q.currency, "USD")
  assert.equal(q.exchange, "NasdaqGS")
  assert.equal(q.price, 305.59)
  assert.equal(q.prevClose, 305.93)
  assert.ok(Math.abs(q.change - -0.34) < 1e-9)
  assert.ok(Math.abs(q.changePct - (-0.34 / 305.93 * 100)) < 1e-9)
  assert.equal(q.dayLow, 302.939)
  assert.equal(q.dayHigh, 307.66)
  assert.equal(q.week52Low, 223.78)
  assert.equal(q.week52High, 344.57)
  assert.equal(q.marketTime, 1786996801)
})

test("parseChartResponse: missing optional fields become null, name falls back to symbol", () => {
  const q = Model.parseChartResponse(JSON.stringify({ chart: { result: [{ meta: { symbol: "X", regularMarketPrice: 2 } }] } }))
  assert.equal(q.error, "")
  assert.equal(q.name, "X")
  assert.equal(q.prevClose, null)
  assert.equal(q.change, null)
  assert.equal(q.changePct, null)
  assert.equal(q.dayLow, null)
})

test("parseChartResponse: error, empty and garbage lines", () => {
  assert.equal(Model.parseChartResponse(NOT_FOUND_LINE).error, "Not Found")
  assert.equal(Model.parseChartResponse("").error, "No data")
  assert.equal(Model.parseChartResponse("<html>429</html>").error, "Bad response")
  assert.equal(Model.parseChartResponse(JSON.stringify({ chart: { result: [{ meta: { symbol: "Y" } }] } })).error, "No data")
})

test("parseQuoteLines: one Quote per requested symbol, in request order, matched by symbol", () => {
  const quotes = Model.parseQuoteLines(GOOGL_LINE + "\n" + AAPL_LINE + "\n", ["AAPL", "GOOGL"])
  assert.deepEqual(quotes.map(q => q.symbol), ["AAPL", "GOOGL"])
  assert.equal(quotes[0].price, 305.59)
  assert.equal(quotes[1].price, 344.0)
})

test("parseQuoteLines: error lines are attributed positionally when the line count matches", () => {
  const quotes = Model.parseQuoteLines([AAPL_LINE, NOT_FOUND_LINE, GOOGL_LINE].join("\n") + "\n", ["AAPL", "NOPE", "GOOGL"])
  assert.equal(quotes[1].symbol, "NOPE")
  assert.equal(quotes[1].error, "Not Found")
  assert.equal(quotes[2].symbol, "GOOGL")
  assert.equal(quotes[2].error, "")
})

test("parseQuoteLines: missing lines yield 'No data' for the unmatched symbols", () => {
  const quotes = Model.parseQuoteLines(AAPL_LINE + "\n", ["AAPL", "GOOGL", "NVDA"])
  assert.equal(quotes[0].error, "")
  assert.equal(quotes[1].error, "No data")
  assert.equal(quotes[2].error, "No data")
  assert.equal(quotes[2].symbol, "NVDA")
})

test("parseQuoteLines: the requested symbol wins over Yahoo's casing", () => {
  const quotes = Model.parseQuoteLines(AAPL_LINE + "\n", ["AAPL"])
  assert.equal(quotes[0].symbol, "AAPL")
  assert.deepEqual(Model.parseQuoteLines("", []), [])
})

function quote(symbol, price, prev, error) {
  const q = Model.emptyQuote(symbol, error || "")
  q.price = price === undefined ? null : price
  q.prevClose = prev === undefined ? null : prev
  q.change = q.price !== null && q.prevClose !== null ? q.price - q.prevClose : null
  q.changePct = q.change !== null && q.prevClose ? q.change / q.prevClose * 100 : null
  return q
}

test("isValid / isDown / validCount / quoteRowsForSymbols", () => {
  assert.equal(Model.isValid(quote("AAPL", 305.59, 305.93)), true)
  assert.equal(Model.isValid(quote("NOPE", null, null, "Not Found")), false)
  assert.equal(Model.isValid(null), false)
  assert.equal(Model.isDown(quote("AAPL", 305.59, 305.93)), true)
  assert.equal(Model.isDown(quote("GOOGL", 346, 345.9)), false)
  assert.equal(Model.isDown(quote("FLAT", 10, 10)), false)
  assert.equal(Model.isDown(null), false)
  assert.equal(Model.validCount([quote("A", 1, 1), quote("B", null, null, "Not Found"), quote("C", 2, 1)]), 2)
  assert.equal(Model.validCount(null), 0)
  const rows = Model.quoteRowsForSymbols([quote("AAPL", 1, 1)], ["AAPL", "TW:2330"])
  assert.deepEqual(rows.map(q => q.symbol), ["AAPL", "2330.TW"])
  assert.equal(rows[1].error, "No cached data")
})

test("firstValidIndex / nextIndex skip invalid quotes and wrap", () => {
  const list = [quote("A", null, null, "Not Found"), quote("B", 1, 1), quote("C", 2, 1), quote("D", null, null, "No data")]
  assert.equal(Model.firstValidIndex(list), 1)
  assert.equal(Model.firstValidIndex([quote("X", null, null, "Not Found")]), -1)
  assert.equal(Model.firstValidIndex([]), -1)
  assert.equal(Model.nextIndex(1, list, 1), 2)
  assert.equal(Model.nextIndex(2, list, 1), 1)      // wraps past D and A
  assert.equal(Model.nextIndex(1, list, -1), 2)     // backwards wraps past A and D
  assert.equal(Model.nextIndex(-1, list, 1), 1)     // no current -> first valid
  assert.equal(Model.nextIndex(0, [quote("B", 1, 1)], 1), 0)
  assert.equal(Model.nextIndex(0, [quote("X", null, null, "Not Found")], 1), -1)
  assert.equal(Model.nextIndex(0, [], 1), -1)
})

test("shouldRetry: only when some failure is not a plain 'Not Found'", () => {
  assert.equal(Model.shouldRetry([quote("A", null, null, "Not Found")]), false)
  assert.equal(Model.shouldRetry([quote("A", null, null, "Not Found"), quote("B", null, null, "No data")]), true)
  assert.equal(Model.shouldRetry([quote("A", null, null, "Bad response")]), true)
  assert.equal(Model.shouldRetry([]), true)
})

test("formatPrice: 2 decimals, 4 below 1, thousands separators", () => {
  assert.equal(Model.formatPrice(305.59), "305.59")
  assert.equal(Model.formatPrice(344), "344.00")
  assert.equal(Model.formatPrice(65432.1), "65,432.10")
  assert.equal(Model.formatPrice(1234567.891), "1,234,567.89")
  assert.equal(Model.formatPrice(0.12345), "0.1235")
  assert.equal(Model.formatPrice(-2.5), "-2.50")
  assert.equal(Model.formatPrice(null), "")
  assert.equal(Model.formatPrice(NaN), "")
})

test("formatChange: arrow, signed absolute change, percent", () => {
  assert.equal(Model.formatChange(quote("A", 306.87, 305.59)), "▲ +1.28 (0.42%)")
  assert.equal(Model.formatChange(quote("B", 410.05, 412.10)), "▼ -2.05 (0.50%)")
  assert.equal(Model.formatChange(quote("C", 10, 10)), "• +0.00 (0.00%)")
  assert.equal(Model.formatChange(quote("D", 0.5, 0.4)), "▲ +0.1000 (25.00%)")
  assert.equal(Model.formatChange(quote("E", 5, null)), "")
  assert.equal(Model.formatChange(null), "")
})

test("barLabel: full, compact, error, no-change", () => {
  assert.equal(Model.barLabel(quote("AAPL", 306.87, 305.59), false), "AAPL 306.87 ▲0.42%")
  assert.equal(Model.barLabel(quote("AAPL", 306.87, 305.59), true), "AAPL ▲0.42%")
  assert.equal(Model.barLabel(quote("MSFT", 410.05, 412.10), false), "MSFT 410.05 ▼0.50%")
  assert.equal(Model.barLabel(quote("X", 5, null), false), "X 5.00")
  assert.equal(Model.barLabel(quote("NOPE", null, null, "Not Found"), false), "NOPE !")
  assert.equal(Model.barLabel(null, false), "")
})

test("verticalLabel / loadingLabel", () => {
  assert.equal(Model.verticalLabel(quote("AAPL", 306.87, 305.59)), "AAPL\n▲")
  assert.equal(Model.verticalLabel(quote("NOPE", null, null, "Not Found")), "NOPE\n!")
  assert.equal(Model.verticalLabel(null), "")
  assert.equal(Model.loadingLabel("AAPL"), "AAPL …")
  assert.equal(Model.loadingLabel(""), "…")
})

// ---- Revision 2: ranges, series, tape, chart geometry

test("chartRange / chartInterval: validated ranges map to Yahoo intervals", () => {
  assert.deepEqual(Model.CHART_RANGES, ["1d", "5d", "1mo", "6mo", "1y"])
  assert.equal(Model.chartRange("1mo"), "1mo")
  assert.equal(Model.chartRange(" 6MO "), "6mo")
  assert.equal(Model.chartRange("2y"), "1d")
  assert.equal(Model.chartRange(null), "1d")
  assert.equal(Model.chartRange(null, "5d"), "5d")
  assert.equal(Model.chartInterval("1d"), "5m")
  assert.equal(Model.chartInterval("5d"), "15m")
  assert.equal(Model.chartInterval("1mo"), "1d")
  assert.equal(Model.chartInterval("6mo"), "1d")
  assert.equal(Model.chartInterval("1y"), "1wk")
  assert.equal(Model.chartInterval("bogus"), "1d")
})

test("tickerWidth / scrollSpeed clamps", () => {
  assert.equal(Model.tickerWidth(500), 500)
  assert.equal(Model.tickerWidth("240"), 240)
  assert.equal(Model.tickerWidth(10), 80)
  assert.equal(Model.tickerWidth("x"), 180)
  assert.equal(Model.tickerWidth(undefined, 300), 300)
  assert.equal(Model.scrollSpeed(60), 60)
  assert.equal(Model.scrollSpeed("12.5"), 12.5)
  assert.equal(Model.scrollSpeed(0), 0)
  assert.equal(Model.scrollSpeed(-3), 20)
  assert.equal(Model.scrollSpeed("fast"), 20)
  assert.equal(Model.scrollSpeed(null, 25), 25)
})

const SERIES_LINE = JSON.stringify({ chart: { result: [{ meta: {
  currency: "USD", symbol: "AAPL", regularMarketPrice: 305.59, previousClose: 305.93,
  chartPreviousClose: 333.74, regularMarketVolume: 32743947, shortName: "Apple Inc.", regularMarketTime: 1786996801
}, timestamp: [100, 200, 300, 400], indicators: { quote: [{
  close: [305.76, null, 305.69, 305.59], open: [null, 305.8, 305.7, 305.6]
}] } }], error: null } })

test("parseChartResponse: series/candles skip nulls, reads open/volume, prefers previousClose", () => {
  const q = Model.parseChartResponse(SERIES_LINE)
  assert.deepEqual(q.series, [{ t: 100, c: 305.76 }, { t: 300, c: 305.69 }, { t: 400, c: 305.59 }])
  assert.deepEqual(q.candles.map(c => ({ t: c.t, c: c.c, o: c.o })), [
    { t: 100, c: 305.76, o: null },
    { t: 300, c: 305.69, o: 305.7 },
    { t: 400, c: 305.59, o: 305.6 }
  ])
  assert.equal(q.open, 305.8)
  assert.equal(q.volume, 32743947)
  assert.equal(q.prevClose, 305.93)
  const bare = Model.parseChartResponse(JSON.stringify({ chart: { result: [{ meta: { symbol: "X", regularMarketPrice: 2 } }] } }))
  assert.deepEqual(bare.series, [])
  assert.deepEqual(bare.candles, [])
  assert.equal(bare.open, null)
  assert.equal(bare.volume, null)
  assert.deepEqual(Model.emptyQuote("Z", "No data").series, [])
  assert.deepEqual(Model.emptyQuote("Z", "No data").candles, [])
})

test("parseSeriesLines: symbol -> series map, missing symbols get []", () => {
  const map = Model.parseSeriesLines(SERIES_LINE + "\n" + NOT_FOUND_LINE + "\n", ["AAPL", "NOPE"])
  assert.equal(map.AAPL.length, 3)
  assert.deepEqual(map.NOPE, [])
})

test("seriesBounds / seriesDirection", () => {
  const s = [{ t: 0, c: 10 }, { t: 5, c: 14 }, { t: 10, c: 12 }]
  assert.deepEqual(Model.seriesBounds(s), { min: 10, max: 14 })
  assert.equal(Model.seriesBounds([]), null)
  assert.equal(Model.seriesBounds(null), null)
  assert.equal(Model.seriesDirection(s), 2)
  assert.equal(Model.seriesDirection([{ t: 0, c: 3 }, { t: 1, c: 1 }]), -2)
  assert.equal(Model.seriesDirection([{ t: 0, c: 3 }]), 0)
  assert.equal(Model.seriesDirection([]), 0)
})

test("seriesPoints: time-proportional x, value-scaled y within padding", () => {
  const s = [{ t: 0, c: 10 }, { t: 5, c: 14 }, { t: 10, c: 12 }]
  const pts = Model.seriesPoints(s, 100, 40, 2)
  assert.equal(pts.length, 3)
  assert.deepEqual(pts[0], { x: 2, y: 38 })     // min value -> bottom
  assert.deepEqual(pts[1], { x: 50, y: 2 })     // max value -> top
  assert.deepEqual(pts[2], { x: 98, y: 20 })    // midway value -> middle
  assert.deepEqual(Model.seriesPoints([{ t: 3, c: 7 }], 100, 40, 2), [{ x: 2, y: 20 }])
  assert.deepEqual(Model.seriesPoints([{ t: 3, c: 7 }, { t: 9, c: 7 }], 100, 40, 2), [{ x: 2, y: 20 }, { x: 98, y: 20 }])
  assert.deepEqual(Model.seriesPoints([], 100, 40, 2), [])
})

test("valueToY: inside the bounds maps like seriesPoints, outside is null", () => {
  const b = { min: 10, max: 14 }
  assert.equal(Model.valueToY(10, b, 40, 2), 38)
  assert.equal(Model.valueToY(14, b, 40, 2), 2)
  assert.equal(Model.valueToY(12, b, 40, 2), 20)
  assert.equal(Model.valueToY(9, b, 40, 2), null)
  assert.equal(Model.valueToY(null, b, 40, 2), null)
  assert.equal(Model.valueToY(12, null, 40, 2), null)
})

test("technical analysis MVP: SMA, RSI, support/resistance, explanation", () => {
  const s = Array.from({ length: 30 }, (_, i) => ({ t: i, c: 100 + i }))
  const candles = s.map((p, i) => ({ t: p.t, o: p.c - 1, h: p.c + 1, l: p.c - 2, c: p.c, v: 1000 + i * 10 }))
  assert.equal(Model.smaValue(Model.closeValues(s), 20), 119.5)
  assert.equal(Model.smaSeries(s, 20).length, 11)
  assert.equal(Model.rsiValue(Model.closeValues(s), 14), 100)
  assert.deepEqual(Model.supportResistance(s, 30), { support: 100, resistance: 129 })
  assert.equal(Model.averageVolume(candles, 20), 1195)
  const q = quote("TEST", 129, 128)
  q.series = s; q.candles = candles
  const summary = Model.technicalSummary(q, s, candles)
  assert.equal(summary.available, true)
  assert.equal(summary.sma20, 119.5)
  assert.equal(summary.support, 100)
  assert.ok(summary.lines.join("\n").includes("TEST is in an uptrend"))
  assert.equal(Model.technicalSummary(q, [{ t: 1, c: 1 }], []).available, false)
})

test("tapeItems: valid quotes only, compact form, down flag", () => {
  const list = [quote("AAPL", 306.87, 305.59), quote("NOPE", null, null, "Not Found"), quote("MSFT", 410.05, 412.10)]
  assert.deepEqual(Model.tapeItems(list, false), [
    { symbol: "AAPL", text: "AAPL 306.87 ▲0.42%", up: true, down: false },
    { symbol: "MSFT", text: "MSFT 410.05 ▼0.50%", up: false, down: true }
  ])
  assert.deepEqual(Model.tapeItems([quote("FLAT", 10, 10)], false), [{ symbol: "FLAT", text: "FLAT 10.00 •0.00%", up: false, down: false }])
  assert.deepEqual(Model.tapeItems(list, true).map(i => i.text), ["AAPL ▲0.42%", "MSFT ▼0.50%"])
  assert.deepEqual(Model.tapeItems([], false), [])
  assert.deepEqual(Model.tapeItems(null, false), [])
})

test("formatVolume", () => {
  assert.equal(Model.formatVolume(950), "950")
  assert.equal(Model.formatVolume(114897), "114.9K")
  assert.equal(Model.formatVolume(32743947), "32.7M")
  assert.equal(Model.formatVolume(1234567890), "1.23B")
  assert.equal(Model.formatVolume(0), "0")
  assert.equal(Model.formatVolume(null), "")
})

test("normalizeColor: accepts #rgb/#rrggbb/#aarrggbb, rejects junk", () => {
  assert.equal(Model.normalizeColor("#a9b665"), "#a9b665")
  assert.equal(Model.normalizeColor(" #A9B665 "), "#a9b665")
  assert.equal(Model.normalizeColor("#fff"), "#fff")
  assert.equal(Model.normalizeColor("#80a9b665"), "#80a9b665")
  assert.equal(Model.normalizeColor("green"), "")
  assert.equal(Model.normalizeColor("#12345"), "")
  assert.equal(Model.normalizeColor(null), "")
})

test("theme palette prefers the config path and ignores empty files", () => {
  const toml = 'foreground = "#c0caf5"\nbackground = "#1a1b26"\naccent = "#7aa2f7"\ngreen = "#9ece6a"\nred = "#f7768e"\nmuted = "#565f89"\n'
  const pal = Model.parseThemePalette(toml)
  assert.equal(pal.found, true)
  assert.equal(pal.foreground, "#c0caf5")
  assert.equal(pal.background, "#1a1b26")
  assert.equal(Model.parseThemePalette("mode = \"dark\"\n").found, false)
  const home = "/home/u"
  assert.deepEqual(Model.themeColorPaths(home, home + "/.local/state/omarchy/current/theme"), [
    home + "/.config/omarchy/current/theme/colors.toml",
    home + "/.local/state/omarchy/current/theme/colors.toml"
  ])
  const chosen = Model.chooseThemeSource([
    { path: "/cfg/colors.toml", text: "" },
    { path: "/state/colors.toml", text: toml }
  ])
  assert.equal(chosen.path, "/state/colors.toml")
  assert.equal(chosen.palette.green, "#9ece6a")
  assert.equal(Model.chooseThemeSource([{ path: "/missing", text: "" }]).palette.found, false)
  assert.equal(Model.themeNamePath("/home/u/.config/omarchy/current/theme/colors.toml"),
    "/home/u/.config/omarchy/current/theme.name")
  assert.equal(Model.themeParentPath("/home/u/.local/state/omarchy/current/theme/colors.toml"),
    "/home/u/.local/state/omarchy/current")
})

test("theme directory replacement keeps the palette path and asks for a reread", () => {
  const fs = require("fs")
  const os = require("os")
  const path = require("path")
  const rootDir = fs.mkdtempSync(path.join(os.tmpdir(), "omarchy-theme-"))
  const current = path.join(rootDir, "current")
  fs.mkdirSync(current)
  function writeTheme(id, green) {
    const dir = path.join(rootDir, id)
    fs.mkdirSync(dir)
    fs.writeFileSync(path.join(dir, "colors.toml"),
      'foreground = "#c0caf5"\nbackground = "#1a1b26"\ngreen = "' + green + '"\nred = "#f7768e"\n')
    return dir
  }
  const latte = writeTheme("catppuccin-latte", "#40a02b")
  const gruvbox = writeTheme("gruvbox", "#98971a")
  const link = path.join(current, "theme")
  fs.symlinkSync(latte, link)
  fs.writeFileSync(path.join(current, "theme.name"), "catppuccin-latte\n")
  const colorsPath = Model.themeColorPaths(rootDir, "").find((p) => p.indexOf("/.config/") >= 0)
    ? path.join(current, "theme", "colors.toml")
    : path.join(current, "theme", "colors.toml")
  function snapshot() {
    return Model.chooseThemeSource([{ path: colorsPath, text: fs.readFileSync(colorsPath, "utf8") }])
  }
  assert.equal(snapshot().palette.green, "#40a02b")
  assert.equal(fs.readFileSync(path.join(current, "theme.name"), "utf8").trim(), "catppuccin-latte")
  // Wholesale replacement: the theme symlink (or directory) is swapped out.
  fs.unlinkSync(link)
  fs.symlinkSync(gruvbox, link)
  fs.writeFileSync(path.join(current, "theme.name"), "gruvbox\n")
  assert.equal(snapshot().palette.green, "#98971a")
  assert.equal(snapshot().palette.found, true)
  // The watch on the old inode fails; do not drop the palette until retries run out.
  assert.deepEqual(Model.themeWatchReaction({ signal: "loadFailed", retries: 0 }),
    { reread: true, clearText: false, resetRetries: false })
  assert.deepEqual(Model.themeWatchReaction({ signal: "parentChanged", retries: 1 }),
    { reread: true, clearText: false, resetRetries: false })
  assert.deepEqual(Model.themeWatchReaction({ signal: "loaded", retries: 4 }),
    { reread: false, clearText: false, resetRetries: true })
  assert.deepEqual(Model.themeWatchReaction({ signal: "loadFailed", retries: Model.THEME_REREAD_LIMIT }),
    { reread: false, clearText: true, resetRetries: false })
})

test("font family and size stay inside the panel limits", () => {
  assert.equal(Model.normalizeFontFamily("  "), "")
  assert.equal(Model.normalizeFontFamily("Theme"), "")
  assert.equal(Model.normalizeFontFamily(" Noto Sans "), "Noto Sans")
  assert.equal(Model.normalizeFontFamily("台積電 Sans"), "台積電 Sans")
  assert.equal(Model.normalizeFontFamily("bad\nname"), "")
  assert.equal(Model.normalizeFontFamily("x".repeat(90)).length, 80)
  assert.equal(Model.fontFamilyIsCustom(""), false)
  assert.equal(Model.fontFamilyIsCustom("serif"), false)
  assert.equal(Model.fontFamilyIsCustom("Noto Sans"), true)
  assert.equal(Model.customFontFieldLive(true, "settings", true), true)
  assert.equal(Model.customFontFieldLive(true, "settings", false), false)
  assert.equal(Model.customFontFieldLive(true, "list", true), false)
  assert.equal(Model.normalizeFontSize(null), 13)
  assert.equal(Model.normalizeFontSize(5), 8)
  assert.equal(Model.normalizeFontSize(8), 8)
  assert.equal(Model.normalizeFontSize(14), 14)
  assert.equal(Model.normalizeFontSize(32), 32)
  assert.equal(Model.normalizeFontSize(40), 32)
  assert.equal(Model.stepFontSize(13, 1), 14)
  assert.equal(Model.stepFontSize(13, -1), 12)
  assert.equal(Model.stepFontSize(8, -1), 8)
  assert.equal(Model.stepFontSize(32, 1), 32)
  assert.equal(Model.stepFontSize(13, "bad"), 13)
  assert.equal(Model.fontRoles(8).caption, 7)
  assert.equal(Model.fontRoles(8).bodySmall, 7)
  assert.equal(Model.fontRoles(8).body, 8)
  assert.equal(Model.fontRoles(11).caption, 9)
  assert.equal(Model.fontRoles(11).body, 11)
  assert.equal(Model.fontRoles(13).caption, 11)
  assert.equal(Model.fontRoles(14).display, 18)
  assert.equal(Model.fontRoles(32).display, 36)
  assert.equal(Model.FONT_SIZE_MIN, 8)
  assert.equal(Model.FONT_SIZE_MAX, 32)
})

test("parseThemeColor: reads a key from Omarchy's colors.toml", () => {
  const toml = 'mode = "dark"\n\naccent = "#7daea3"\n\nred = "#ea6962"\ngreen = "#a9b665"\nbright_green = "#a9b665"\n'
  assert.equal(Model.parseThemeColor(toml, "green"), "#a9b665")
  assert.equal(Model.parseThemeColor(toml, "red"), "#ea6962")
  assert.equal(Model.parseThemeColor(toml, "bright_green"), "#a9b665")
  assert.equal(Model.parseThemeColor(toml, "purple"), "")
  assert.equal(Model.parseThemeColor("green = 'not-a-color'", "green"), "")
  assert.equal(Model.parseThemeColor("", "green"), "")
  assert.equal(Model.parseThemeColor(null, "green"), "")
})

// ---- Revision 3: display currency

test("normalizeCurrency / normalizeCurrencies", () => {
  assert.equal(Model.normalizeCurrency(" eur "), "EUR")
  assert.equal(Model.normalizeCurrency("USD"), "USD")
  assert.equal(Model.normalizeCurrency("euro"), "")
  assert.equal(Model.normalizeCurrency(""), "")
  assert.equal(Model.normalizeCurrency(null), "")
  assert.deepEqual(Model.normalizeCurrencies(null), ["USD", "EUR", "GBP", "JPY", "CHF"])
  assert.deepEqual(Model.normalizeCurrencies(["eur", "usd", "EUR", "x"]), ["EUR", "USD"])
  assert.deepEqual(Model.normalizeCurrencies("gbp, jpy"), ["GBP", "JPY"])
  assert.deepEqual(Model.normalizeCurrencies([]), ["USD", "EUR", "GBP", "JPY", "CHF"])
})

test("currencyCycle: '' (native) sits before the list and wraps both ways", () => {
  const list = ["USD", "EUR"]
  assert.equal(Model.currencyCycle("", list, 1), "USD")
  assert.equal(Model.currencyCycle("USD", list, 1), "EUR")
  assert.equal(Model.currencyCycle("EUR", list, 1), "")
  assert.equal(Model.currencyCycle("", list, -1), "EUR")
  assert.equal(Model.currencyCycle("USD", list, -1), "")
  assert.equal(Model.currencyCycle("XXX", list, 1), "USD")   // unknown current -> first
  assert.equal(Model.currencyCycle("", [], 1), "")
})

test("quoteCurrency: minor units (GBp, ZAc) map to the major code with a factor", () => {
  assert.deepEqual(Model.quoteCurrency("USD"), { code: "USD", factor: 1 })
  assert.deepEqual(Model.quoteCurrency("GBp"), { code: "GBP", factor: 0.01 })
  assert.deepEqual(Model.quoteCurrency("ZAc"), { code: "ZAR", factor: 0.01 })
  assert.deepEqual(Model.quoteCurrency(""), { code: "", factor: 1 })
})

test("ratePairs: one Yahoo FX symbol per distinct quote currency that differs from the display one", () => {
  const list = [quote("AAPL", 1, 1), quote("SAP.DE", 2, 2), quote("VOD.L", 3, 3), quote("BAD", null, null, "Not Found")]
  list[0].currency = "USD"; list[1].currency = "EUR"; list[2].currency = "GBp"; list[3].currency = "USD"
  assert.deepEqual(Model.ratePairs(list, "EUR"), ["USDEUR=X", "GBPEUR=X"])
  assert.deepEqual(Model.ratePairs(list, "USD"), ["EURUSD=X", "GBPUSD=X"])
  assert.deepEqual(Model.ratePairs(list, ""), [])
  assert.deepEqual(Model.ratePairs([], "EUR"), [])
})

const RATE_LINE = JSON.stringify({ chart: { result: [{ meta: { currency: "EUR", symbol: "USDEUR=X", regularMarketPrice: 0.92, chartPreviousClose: 0.91 } }], error: null } })

test("parseRateLines / rateFor", () => {
  const rates = Model.parseRateLines(RATE_LINE + "\n" + NOT_FOUND_LINE + "\n", ["USDEUR=X", "XXXEUR=X"])
  assert.deepEqual(rates, { "USDEUR=X": 0.92 })
  assert.equal(Model.rateFor("USD", "EUR", rates), 0.92)
  assert.equal(Model.rateFor("EUR", "EUR", rates), 1)
  assert.equal(Model.rateFor("USD", "", rates), 1)
  assert.equal(Model.rateFor("GBp", "EUR", { "GBPEUR=X": 1.2 }), 0.012)
  assert.equal(Model.rateFor("USD", "JPY", rates), null)
  assert.equal(Model.rateFor("", "EUR", rates), null)
})

test("convertQuote: scales money fields and series, keeps percentages, tags the display currency", () => {
  const q = quote("AAPL", 305.59, 305.93)
  q.currency = "USD"; q.dayLow = 302.94; q.dayHigh = 307.66; q.week52Low = 223.78; q.week52High = 344.57; q.open = 306.21
  q.series = [{ t: 1, c: 300 }, { t: 2, c: 310 }]
  const c = Model.convertQuote(q, "EUR", { "USDEUR=X": 0.5 })
  assert.equal(c.price, 152.795)
  assert.equal(c.prevClose, 152.965)
  assert.ok(Math.abs(c.change - (152.795 - 152.965)) < 1e-9)
  assert.equal(c.changePct, q.changePct)
  assert.equal(c.dayLow, 151.47)
  assert.equal(c.week52High, 172.285)
  assert.equal(c.open, 153.105)
  assert.deepEqual(c.series, [{ t: 1, c: 150 }, { t: 2, c: 155 }])
  assert.equal(c.currency, "EUR")
  assert.equal(c.nativeCurrency, "USD")
  assert.equal(c.converted, true)
  assert.equal(q.price, 305.59)                       // original untouched
  const same = Model.convertQuote(q, "USD", {})
  assert.equal(same.converted, false)
  assert.equal(same.price, 305.59)
  const missing = Model.convertQuote(q, "JPY", {})
  assert.equal(missing.converted, false)
  assert.equal(missing.price, 305.59)
  assert.equal(Model.convertQuote(quote("BAD", null, null, "Not Found"), "EUR", {}).error, "Not Found")
  assert.deepEqual(Model.convertSeries([{ t: 1, c: 2 }], 3), [{ t: 1, c: 6 }])
  assert.deepEqual(Model.convertSeries([{ t: 1, c: 2 }], null), [{ t: 1, c: 2 }])
  assert.equal(Model.convertAll([q], "EUR", { "USDEUR=X": 0.5 })[0].price, 152.795)
})

// ---- Level-1 metrics

const fullQuote = () => Object.assign(Model.emptyQuote("AAPL"), {
  name: "Apple Inc.", exchange: "NasdaqGS", currency: "USD",
  price: 105, prevClose: 100, change: 5, changePct: 5, open: 102,
  dayLow: 99, dayHigh: 109, week52Low: 80, week52High: 140, volume: 1234567, marketTime: 1700000000
})

test("rangePosition: clamps, handles flat and unknown ranges", () => {
  assert.equal(Model.rangePosition(5, 0, 10), 0.5)
  assert.equal(Model.rangePosition(-1, 0, 10), 0)
  assert.equal(Model.rangePosition(11, 0, 10), 1)
  assert.equal(Model.rangePosition(3, 3, 3), 0.5)
  assert.equal(Model.rangePosition(null, 0, 10), null)
  assert.equal(Model.rangePosition(5, 10, 0), null)
})

test("gap / day range / off-high percentages", () => {
  const q = fullQuote()
  assert.equal(Model.gapPct(q), 2)
  assert.equal(Model.dayRangePct(q), 10)
  assert.equal(Model.offHighPct(q), -25)
  assert.equal(Model.gapPct(Object.assign(q, { open: null })), null)
  assert.equal(Model.dayRangePct(Object.assign(fullQuote(), { prevClose: 0 })), null)
  assert.equal(Model.offHighPct(null), null)
})

test("formatSignedPct / formatSignedNumber", () => {
  assert.equal(Model.formatSignedPct(1.234), "+1.23%")
  assert.equal(Model.formatSignedPct(-0.4), "-0.40%")
  assert.equal(Model.formatSignedPct(null), "")
  assert.equal(Model.formatSignedNumber(-1.5, 100), "-1.50")
  assert.equal(Model.formatSignedNumber(0.01, 0.5), "+0.0100")
})

test("marketSummary counts advancers/decliners and averages valid quotes", () => {
  const up = fullQuote()
  const down = Object.assign(fullQuote(), { symbol: "B", change: -1, changePct: -3 })
  const bad = Model.emptyQuote("X", "Not Found")
  const s = Model.marketSummary([up, down, bad])
  assert.equal(s.up, 1)
  assert.equal(s.down, 1)
  assert.equal(s.flat, 0)
  assert.equal(s.avgPct, 1)
  assert.equal(Model.marketSummary([]).avgPct, null)
})

test("sortQuotes: by metric, desc/asc, invalid last, empty key keeps order", () => {
  const a = Object.assign(fullQuote(), { symbol: "A", changePct: 1 })
  const b = Object.assign(fullQuote(), { symbol: "B", changePct: 3 })
  const c = Object.assign(fullQuote(), { symbol: "C", changePct: -2 })
  const bad = Model.emptyQuote("Z", "Not Found")
  const syms = list => list.map(q => q.symbol)
  assert.deepEqual(syms(Model.sortQuotes([a, bad, b, c], "changePct", true)), ["B", "A", "C", "Z"])
  assert.deepEqual(syms(Model.sortQuotes([a, bad, b, c], "changePct", false)), ["C", "A", "B", "Z"])
  assert.deepEqual(syms(Model.sortQuotes([c, a, b], "symbol", false)), ["A", "B", "C"])
  assert.deepEqual(syms(Model.sortQuotes([c, a, b], "", true)), ["C", "A", "B"])
  assert.deepEqual(syms(Model.sortQuotes([c, a, b], "bogus", true)), ["C", "A", "B"])
})

// ---- Gist sync

test("parseWatchlist: JSON array, JSON object, and plain text with comments", () => {
  assert.deepEqual(Model.parseWatchlist('["aapl"," nvda","AAPL"]'), ["AAPL", "NVDA"])
  assert.deepEqual(Model.parseWatchlist('{"symbols":["2330.tw","^gspc"]}'), ["2330.TW", "^GSPC"])
  assert.deepEqual(Model.parseWatchlist("AAPL  # core\nnvda, msft\n# tsla\n\nBTC-USD"), ["AAPL", "NVDA", "MSFT", "BTC-USD"])
  assert.deepEqual(Model.parseWatchlist(""), [])
  assert.deepEqual(Model.parseWatchlist("null"), [])
  assert.deepEqual(Model.parseWatchlist('{"other":1}'), [])
})

test("parseWatchlist maps Asia shortcuts", () => {
  assert.deepEqual(Model.parseWatchlist("TW:2330, hk:0700"), ["2330.TW", "0700.HK"])
})

test("parseWatchlistsDefinition: watchlists.json, symbols object, arrays, plain text", () => {
  const def = Model.parseWatchlistsDefinition(JSON.stringify({ version: 1, activeWatchlist: 1, watchlists: [
    { name: "US", symbols: ["aapl"] }, { name: "TW", symbols: ["TW:2330"] }] }))
  assert.deepEqual(def, { watchlists: [{ name: "US", symbols: ["AAPL"] }, { name: "TW", symbols: ["2330.TW"] }], activeWatchlist: 1 })
  assert.deepEqual(Model.parseWatchlistsDefinition('{"symbols":["msft"]}').watchlists, [{ name: "Main", symbols: ["MSFT"] }])
  assert.deepEqual(Model.parseWatchlistsDefinition('["nvda","tw2330"]').watchlists, [{ name: "Main", symbols: ["NVDA", "2330.TW"] }])
  assert.deepEqual(Model.parseWatchlistsDefinition('[{"name":"X","symbols":["A"]},{"name":"Empty","symbols":[]}]').watchlists, [{ name: "X", symbols: ["A"] }])
  assert.deepEqual(Model.parseWatchlistsDefinition("# web edit\nAAPL\nTW:2330").watchlists, [{ name: "Main", symbols: ["AAPL", "2330.TW"] }])
  assert.equal(Model.parseWatchlistsDefinition(""), null)
  assert.equal(Model.parseWatchlistsDefinition("null"), null)
  assert.equal(Model.parseWatchlistsDefinition('{"watchlists":[]}'), null)
  assert.equal(Model.parseWatchlistsDefinition('{"other":1}'), null)
})

test("serializeWatchlists round-trips; watchlistsKey tracks content and order", () => {
  const lists = [{ name: "US", symbols: ["AAPL"] }, { name: "TW", symbols: ["2330.TW", "0050.TW"] }]
  const text = Model.serializeWatchlists(lists)
  assert.equal(JSON.parse(text).activeWatchlist, undefined)
  assert.deepEqual(Model.parseWatchlistsDefinition(text).watchlists, lists)
  assert.equal(Model.watchlistsKey(lists), Model.watchlistsKey(Model.cloneWatchlists(lists)))
  assert.notEqual(Model.watchlistsKey(lists), Model.watchlistsKey([lists[1], lists[0]]))
})

test("normalizeGistId accepts ids and URLs; normalizeGistFile defaults", () => {
  const id = "0123456789abcdef0123456789abcdef"
  assert.equal(Model.normalizeGistId(id), id)
  assert.equal(Model.normalizeGistId("https://gist.github.com/someone/" + id + "/"), id)
  assert.equal(Model.normalizeGistId("nope"), "")
  assert.equal(Model.normalizeGistFile(""), "stocks.json")
  assert.equal(Model.normalizeGistFile("a/b"), "stocks.json")
  assert.equal(Model.normalizeGistFile("list.txt"), "list.txt")
})

test("gist commands keep watchlist content out of argv (stdin only)", () => {
  const id = "0123456789abcdef0123456789abcdef"
  const pull = Model.gistPullCommand(id, "stocks.json")
  assert.equal(pull[0], "sh")
  assert.deepEqual(pull.slice(3), ["sh", id, '.files["stocks.json"].content'])
  const lists = [{ name: "Secret Plan 機密", symbols: ["ZZSECRET", "2330.TW"] }]
  const push = Model.gistPushCommand(id, "stocks.json", lists)
  const create = Model.gistCreateCommand("stocks.json", lists)
  for (const spec of [push, create]) {
    const argv = spec.command.join("\u0000")
    for (const leak of ["Secret Plan", "機密", "ZZSECRET", "2330.TW", "watchlists", "\"files\""]) assert.ok(!argv.includes(leak), leak)
    assert.ok(spec.command[2].includes("--input -"))
  }
  assert.equal(push.command[4], id)
  assert.equal(push.command[5], String(Buffer.byteLength(push.stdin)))
  assert.deepEqual(JSON.parse(push.stdin), { files: { "stocks.json": { content: Model.serializeWatchlists(lists) } } })
  const body = JSON.parse(create.stdin)
  assert.equal(create.command[4], String(Buffer.byteLength(create.stdin)))
  assert.equal(body.public, false)
  assert.ok(body.files["stocks.json"].content.includes("ZZSECRET"))
})

test("stdin payload reaches the inner command intact without EOF (real sh)", () => {
  const { spawnSync } = require("node:child_process")
  const payload = '{"name":"它\'s \\"q\\" $HOME 🚀"}'
  const spec = Model.stdinCommand('head -c "$1" | cat', [String(Model.utf8Length(payload))], payload)
  assert.equal(Model.utf8Length(payload), Buffer.byteLength(payload))
  assert.equal(spawnSync(spec.command[0], spec.command.slice(1), { input: payload + "TRAILING" }).stdout.toString(), payload)
})

test("ghCommand wrapper reports exit code and merged output (real sh)", () => {
  const { execFileSync } = require("node:child_process")
  const run = cmd => Model.parseCommandResult(execFileSync(cmd[0], cmd.slice(1)).toString())
  assert.deepEqual(run(Model.ghCommand('printf "%s" "$1"', ["it's \"quoted\" $HOME"])), { code: 0, output: "it's \"quoted\" $HOME" })
  const failed = run(Model.ghCommand('echo "gh: Not Found (HTTP 404)" >&2; exit 1', []))
  assert.equal(failed.code, 1)
  assert.equal(Model.commandError(failed), "Not Found (HTTP 404)")
  assert.equal(Model.commandError({ code: 127, output: "" }), "gh CLI not found")
  assert.equal(Model.commandError({ code: 1, output: '{"message":"Not Found","status":"404"}gh: Not Found (HTTP 404)' }), "Not Found (HTTP 404)")
  assert.equal(Model.commandError({ code: 1, output: '{"message":"Bad credentials"}' }), "Bad credentials")
  assert.equal(Model.parseCommandResult("garbage").code, -1)
})

// ---- Agent

test("normalizeAgentCommand / normalizeAgentPrompts fall back to defaults", () => {
  assert.deepEqual(Model.normalizeAgentCommand(null), Model.DEFAULT_AGENT_COMMAND)
  assert.deepEqual(Model.normalizeAgentCommand("codex exec {prompt}"), ["codex", "exec", "{prompt}"])
  assert.deepEqual(Model.normalizeAgentPrompts([{ name: "x" }, 3]), Model.DEFAULT_AGENT_PROMPTS)
  assert.deepEqual(Model.normalizeAgentPrompts([{ name: " A ", prompt: " p " }]), [{ name: "A", prompt: "p" }])
})

test("fillPrompt substitutes quote fields, {quote} JSON, and keeps unknown placeholders", () => {
  const q = fullQuote()
  assert.equal(Model.fillPrompt("{symbol} {name} {price} {changePct} {volume} {nope}", q),
    "AAPL Apple Inc. 105.00 +5.00% 1.2M {nope}")
  const json = JSON.parse(Model.fillPrompt("{quote}", q))
  assert.equal(json.symbol, "AAPL")
  assert.equal(json.series, undefined)
})

test("agentArgv sends the prompt on stdin; only an embedded {prompt} stays in argv", () => {
  assert.deepEqual(Model.agentArgv(["claude", "-p", "{prompt}"], "hi there"), { argv: ["claude", "-p"], stdin: "hi there" })
  assert.deepEqual(Model.agentArgv(["codex", "exec"], "x"), { argv: ["codex", "exec"], stdin: "x" })
  assert.deepEqual(Model.agentArgv(["tool", "--q={prompt}"], "x"), { argv: ["tool", "--q=x"], stdin: "" })
  assert.deepEqual(Model.agentArgv(null, "x").argv, Model.DEFAULT_AGENT_COMMAND)
})

test("agentCommand keeps the symbol and quote out of argv and the prompt reaches the CLI (real sh)", () => {
  const { spawnSync } = require("node:child_process")
  const os = require("node:os"), path = require("node:path")
  const dir = path.join(os.tmpdir(), "stock-hq-agent-" + process.pid)
  const prompt = Model.agentPrompt("Is this a good entry? 它's \"q\" $HOME", fullQuote())
  const spec = Model.agentCommand(["sh", "-c", "pwd; cat", "{prompt}"], prompt, dir)
  const argv = spec.command.join("\u0000")
  for (const leak of ["AAPL", "Apple", "good entry"]) assert.ok(!argv.includes(leak), leak)
  const out = spawnSync(spec.command[0], spec.command.slice(1), { input: spec.stdin }).stdout.toString()
  assert.equal(out, require("node:fs").realpathSync(dir) + "\n" + prompt)
  require("node:fs").rmSync(dir, { recursive: true, force: true })
})

test("agentCommand creates the answer folder 0700 and tightens an existing one (real sh)", () => {
  const { spawnSync } = require("node:child_process")
  const fs = require("node:fs"), os = require("node:os"), path = require("node:path")
  const base = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-agent-mode-"))
  const dir = path.join(base, "agent")
  const spec = Model.agentCommand(["sh", "-c", "umask"], "x", dir)
  const run = () => spawnSync("sh", ["-c", "umask 022; exec \"$@\"", "sh"].concat(spec.command), { input: spec.stdin }).stdout.toString().trim()
  assert.equal(run(), "0022")  // the agent keeps the user's umask
  assert.equal(fs.statSync(dir).mode & 0o777, 0o700)
  fs.chmodSync(dir, 0o755)
  run()
  assert.equal(fs.statSync(dir).mode & 0o777, 0o700)
  fs.rmSync(base, { recursive: true, force: true })
})

test("agentCommand bounds the answer: byte cap, deadline, agent exit code (real sh)", () => {
  const { spawnSync } = require("node:child_process")
  const fs = require("node:fs"), os = require("node:os"), path = require("node:path")
  const base = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-agent-bounds-"))
  const dir = path.join(base, "agent")
  const run = (cmd, timeout) => {
    const spec = Model.agentCommand(cmd, "x", dir, timeout)
    const started = Date.now()
    const r = spawnSync(spec.command[0], spec.command.slice(1), { input: spec.stdin, maxBuffer: 64 * 1024 * 1024 })
    return { code: r.status, bytes: r.stdout.length, ms: Date.now() - started }
  }
  const cap = Model.MAX_AGENT_OUTPUT_BYTES + 1
  // One endless line: the reader would otherwise buffer it whole.
  const line = run(["sh", "-c", "head -c 8000000 /dev/zero | tr '\\0' a"])
  assert.deepEqual([line.code, line.bytes], [0, cap])
  // Endless output is cut at the cap and stopped by the deadline.
  const endless = run(["yes"], 1)
  assert.deepEqual([endless.code, endless.bytes], [124, cap])
  assert.ok(endless.ms < 9000, String(endless.ms))
  // A silent hang ends at the deadline too.
  assert.equal(run(["sleep", "30"], 1).code, 124)
  // The agent's own exit code survives the output pipe.
  assert.equal(run(["sh", "-c", "echo hi; exit 3"]).code, 3)
  fs.rmSync(base, { recursive: true, force: true })
})

test("agentCommand: SIGTERM to the owner stops the agent at once (real sh)", () => {
  const { spawn } = require("node:child_process")
  const fs = require("node:fs"), os = require("node:os"), path = require("node:path")
  const base = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-agent-term-"))
  const marker = path.join(base, "alive")
  const spec = Model.agentCommand(["sh", "-c", "while :; do date +%s%N > \"$0\"; sleep 0.1; done", marker], "x", path.join(base, "agent"))
  const child = spawn(spec.command[0], spec.command.slice(1), { stdio: ["pipe", "ignore", "ignore"] })
  child.stdin.end(spec.stdin)
  const wait = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms)
  for (let i = 0; i < 100 && !fs.existsSync(marker); i++) wait(20)
  assert.ok(fs.existsSync(marker), "agent did not start")
  child.kill("SIGTERM")
  wait(1500)
  const before = fs.readFileSync(marker, "utf8")
  wait(500)
  assert.equal(fs.readFileSync(marker, "utf8"), before, "agent kept running after SIGTERM")
  fs.rmSync(base, { recursive: true, force: true })
})

test("agentOutputAppend caps the in-memory answer; truncateUtf8 keeps whole characters", () => {
  let r = Model.agentOutputAppend("", 0, "台積電")
  assert.deepEqual(r, { output: "台積電", bytes: 9, over: false })
  r = Model.agentOutputAppend(r.output, r.bytes, "a")
  assert.deepEqual(r, { output: "台積電\na", bytes: 11, over: false })
  const full = "a".repeat(Model.MAX_AGENT_OUTPUT_BYTES - 1)
  assert.equal(Model.agentOutputAppend("", 0, full).over, false)
  const over = Model.agentOutputAppend(full, full.length, "b")  // "\nb" makes MAX + 1
  assert.deepEqual(over, { output: full, bytes: full.length, over: true })
  assert.equal(Model.truncateUtf8("台積電abc", 7), "台積")
  assert.equal(Model.truncateUtf8("a😀b", 4), "a")
  assert.equal(Model.truncateUtf8("short", 100), "short")
})

test("agentMarkdown neutralizes images and HTML; agentLinkUrl opens only http(s)", () => {
  assert.equal(Model.agentMarkdown("![x](https://t/i.png) <img src=x> [ok](https://e.com)"),
    "&#33;[x](https://t/i.png) &lt;img src=x> [ok](https://e.com)")
  assert.equal(Model.agentMarkdown(null), "")
  assert.equal(Model.agentLinkUrl("https://example.com/a?b=1"), "https://example.com/a?b=1")
  for (const bad of ["file:///etc/passwd", "javascript:alert(1)", "foo://x", "https://a b", "https://x\n"]) assert.equal(Model.agentLinkUrl(bad), "", bad)
})

test("privateStorageCommand makes dirs 0700 and files 0600 under umask 022 (real sh)", () => {
  const { spawnSync } = require("node:child_process")
  const fs = require("node:fs"), os = require("node:os"), path = require("node:path")
  const base = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-storage-"))
  const dataDir = path.join(base, "share", "omarchy-stock-hq"), stateDir = path.join(base, "state")
  const lists = path.join(dataDir, "watchlists.json"), cache = path.join(stateDir, "cache.json")
  fs.mkdirSync(stateDir, { mode: 0o755 })
  fs.writeFileSync(cache, "{\"version\":1}\n", { mode: 0o644 })
  fs.chmodSync(stateDir, 0o755); fs.chmodSync(cache, 0o644)
  const missing = path.join(base, "nope", "x.json")
  const cmd = Model.privateStorageCommand([dataDir, stateDir], [lists, cache, missing])
  const r = spawnSync("sh", ["-c", "umask 022; exec \"$@\"", "sh"].concat(cmd))
  assert.equal(r.status, 0)
  const mode = (p) => fs.statSync(p).mode & 0o777
  assert.equal(mode(dataDir), 0o700)
  assert.equal(mode(stateDir), 0o700)
  assert.equal(mode(lists), 0o600)
  assert.equal(fs.readFileSync(lists, "utf8"), "")
  assert.equal(mode(cache), 0o600)
  assert.equal(fs.readFileSync(cache, "utf8"), "{\"version\":1}\n")  // contents untouched
  assert.equal(fs.existsSync(missing), false)
  assert.equal(Model.privateStorageCommand([], ["/a b/$HOME.json"]).slice(-2).join("|"), "--|/a b/$HOME.json")
  fs.rmSync(base, { recursive: true, force: true })
})

test("agentFileName / formatElapsed", () => {
  assert.equal(Model.agentFileName("^GSPC"), "_GSPC.md")
  assert.equal(Model.agentFileName("EURUSD=X"), "EURUSD=X.md")
  assert.equal(Model.formatElapsed(83), "1:23")
  assert.equal(Model.formatElapsed(null), "0:00")
})

test("agentCacheReadCommand reads a cached answer bounded, refuses symlinks, reports missing (real sh)", () => {
  const { spawnSync } = require("node:child_process")
  const fs = require("node:fs"), os = require("node:os"), path = require("node:path")
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-cache-"))
  const read = (symbol) => {
    const cmd = Model.agentCacheReadCommand(dir, symbol)
    const r = spawnSync(cmd[0], cmd.slice(1), { encoding: "utf8", maxBuffer: 8 * 1024 * 1024 })
    return Model.parseCommandResult(r.stdout)
  }
  // Missing cache -> exit 4.
  assert.equal(read("AAPL").code, 4)
  // Normal round-trip through the header + output format.
  fs.writeFileSync(path.join(dir, Model.agentFileName("AAPL")),
    Model.agentFileText({ prompt: "Quick take", at: 1700000000000 }, "# Hi\n\nbody"))
  const ok = read("AAPL")
  assert.equal(ok.code, 0)
  assert.deepEqual(Model.parseAgentFile(ok.output), { prompt: "Quick take", at: 1700000000000, output: "# Hi\n\nbody" })
  // A symlink (even to a readable regular file) is refused -> exit 3.
  const target = path.join(dir, "secret.md"); fs.writeFileSync(target, "x")
  fs.symlinkSync(target, path.join(dir, Model.agentFileName("LINK")))
  assert.equal(read("LINK").code, 3)
  // An oversized cache from before the output cap is bounded at the source,
  // not buffered whole.
  fs.writeFileSync(path.join(dir, Model.agentFileName("BIG")),
    Model.agentFileText({ prompt: "p", at: 1 }, "a".repeat(4 * 1024 * 1024)))
  const big = read("BIG")
  assert.equal(big.code, 0)
  assert.ok(big.output.length <= Model.MAX_AGENT_CACHE_READ_BYTES, "read bounded, got " + big.output.length)
  assert.ok(big.output.length >= Model.MAX_AGENT_OUTPUT_BYTES, "but a full answer still fits, got " + big.output.length)
  fs.rmSync(dir, { recursive: true, force: true })
})

test("agentFileText / parseAgentFile round-trip; plain files pass through", () => {
  const text = Model.agentFileText({ prompt: "Quick take", at: 1700000000000 }, "# Hi\n\nbody")
  assert.deepEqual(Model.parseAgentFile(text), { prompt: "Quick take", at: 1700000000000, output: "# Hi\n\nbody" })
  assert.deepEqual(Model.parseAgentFile("just text"), { prompt: "", at: null, output: "just text" })
  // A planted newline in the prompt must not break the one-line header, or a
  // bounded read that stops at the first newline would lose the answer.
  const poisoned = Model.agentFileText({ prompt: "x\n<!-- omarchy-stocks {} -->", at: 5 }, "body")
  assert.equal(poisoned.indexOf("\n"), poisoned.lastIndexOf("\n"))
  assert.equal(Model.parseAgentFile(poisoned).output, "body")
})

test("agentCacheWriteCommand replaces a file without reading it, and stays within the cap (real sh)", () => {
  const { spawnSync } = require("node:child_process")
  const fs = require("node:fs"), os = require("node:os"), path = require("node:path")
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-write-"))
  const file = path.join(dir, Model.agentFileName("AAPL"))
  // The file being replaced is far past the cap. A save that read it first
  // (FileView.setText does) would buffer all of it; this path must not.
  fs.writeFileSync(file, "x".repeat(8 * 1024 * 1024))
  const before = fs.readFileSync(file) // proves the fixture is huge; the command never does this
  assert.equal(before.length, 8 * 1024 * 1024)
  const text = Model.agentFileText({ prompt: "Quick take", at: 42 }, "fresh answer")
  const spec = Model.agentCacheWriteCommand(dir, "AAPL", text)
  const r = spawnSync(spec.command[0], spec.command.slice(1), { input: spec.stdin, encoding: "utf8" })
  assert.equal(r.status, 0, r.stderr)
  assert.equal(fs.readFileSync(file, "utf8"), text)
  assert.equal(fs.statSync(file).mode & 0o777, 0o600)
  // A payload over the read bound is cut before it is handed to the child.
  const huge = "h".repeat(Model.MAX_AGENT_CACHE_READ_BYTES + 1000)
  const cut = Model.agentCacheWriteCommand(dir, "BIG", huge)
  assert.ok(Buffer.byteLength(cut.stdin) <= Model.MAX_AGENT_CACHE_READ_BYTES)
  const r2 = spawnSync(cut.command[0], cut.command.slice(1), { input: cut.stdin })
  assert.equal(r2.status, 0)
  assert.ok(fs.statSync(path.join(dir, Model.agentFileName("BIG"))).size <= Model.MAX_AGENT_CACHE_READ_BYTES)
  fs.rmSync(dir, { recursive: true, force: true })
})

test("agentCachePruneCommand keeps the newest files and removes the rest, including symlinks (real sh)", () => {
  const { spawnSync } = require("node:child_process")
  const fs = require("node:fs"), os = require("node:os"), path = require("node:path")
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-prune-"))
  const names = ["OLD.md", "MID.md", "NEW.md", "notes.txt"]
  names.forEach((n, i) => {
    const f = path.join(dir, n)
    fs.writeFileSync(f, n)
    const t = new Date(2020, 0, i + 1)
    fs.utimesSync(f, t, t)
  })
  fs.symlinkSync(path.join(dir, "NEW.md"), path.join(dir, "LINK.md"))
  const cmd = Model.agentCachePruneCommand(dir, 2)
  const r = spawnSync(cmd[0], cmd.slice(1), { encoding: "utf8" })
  assert.equal(r.status, 0, r.stderr)
  const left = fs.readdirSync(dir).sort()
  // Newest two *.md stay; the older one and the symlink go. notes.txt is not a
  // cached answer and is left untouched.
  assert.deepEqual(left, ["MID.md", "NEW.md", "notes.txt"])
  // A missing directory is not an error: nothing to prune yet.
  const missing = Model.agentCachePruneCommand(path.join(dir, "nope"), 2)
  assert.equal(spawnSync(missing[0], missing.slice(1)).status, 0)
  fs.rmSync(dir, { recursive: true, force: true })
})

test("agentCacheEvict drops the oldest answers past the quota and keeps pinned ones", () => {
  const results = {}
  for (let i = 0; i < 6; i++) results["S" + i] = { at: i * 1000, output: "a" }
  const evicted = Model.agentCacheEvict(results, ["S0"], 3)
  const kept = Object.keys(evicted).sort()
  // S0 is oldest but pinned; the two newest of the rest fill the quota.
  assert.deepEqual(kept, ["S0", "S4", "S5"])
  assert.equal(Model.agentCacheEvict(results, [], 100)["S0"].output, "a")
  assert.equal(Object.keys(Model.agentCacheEvict(null, [], 3)).length, 0)
})

test("agentStatusLabel strips markup from a cached prompt name", () => {
  assert.equal(Model.agentStatusLabel('Quick <img src="http://x/a.png">'), 'Quick  img src="http://x/a.png" ')
  assert.equal(Model.agentStatusLabel("a&b"), "a b")
  assert.equal(Model.agentStatusLabel("line\nbreak"), "line break")
  assert.equal(Model.agentStatusLabel("x".repeat(200)).length, 80)
  assert.equal(Model.agentStatusLabel(null), "")
})

test("boundedFileReadCommand reads a regular file up to the cap and refuses a symlink (real sh)", () => {
  const { spawnSync } = require("node:child_process")
  const fs = require("node:fs"), os = require("node:os"), path = require("node:path")
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "stock-hq-bounded-"))
  const file = path.join(dir, "cache.json")
  fs.writeFileSync(file, "0123456789")
  const read = (p, cap) => {
    const cmd = Model.boundedFileReadCommand(p, cap)
    const r = spawnSync(cmd[0], cmd.slice(1), { encoding: "utf8", maxBuffer: 1024 * 1024 })
    return Model.parseCommandResult(r.stdout)
  }
  assert.equal(read(file, 4).output, "0123")
  assert.equal(read(file, 100).output, "0123456789")
  assert.equal(read(path.join(dir, "missing"), 100).code, 4)
  const link = path.join(dir, "link.json"); fs.symlinkSync(file, link)
  assert.equal(read(link, 100).code, 3)
  fs.rmSync(dir, { recursive: true, force: true })
})

test("boundChartCache keeps the active list's series first and drops the rest past the cap", () => {
  const cache = {}
  for (let i = 0; i < 5; i++) cache["S" + i + "|1mo"] = { series: [{ t: i, c: i }], at: i }
  cache["AAPL|1d"] = { series: [{ t: 1, c: 1 }], at: 9 }
  cache["bad|1d"] = { series: "nope", at: 9 }
  const out = Model.boundChartCache(cache, ["AAPL"], 2)
  assert.deepEqual(Object.keys(out).sort(), ["AAPL|1d", "S4|1mo"])
  assert.equal(Model.boundedJson({ a: 1 }, 100), '{"a":1}\n')
  assert.equal(Model.boundedJson({ a: "x".repeat(100) }, 10), "")
})

test("agentPrompt prefixes the current symbol and quote unless {quote} is already used", () => {
  const q = fullQuote()
  const custom = Model.agentPrompt("Is this a good entry?", q)
  assert.ok(custom.startsWith("Context: the user is looking at AAPL (Apple Inc., NasdaqGS)"))
  assert.ok(custom.endsWith("\n\nIs this a good entry?"))
  assert.equal(JSON.parse(custom.match(/Latest quote: (\{.*\})\n/)[1]).price, 105)
  assert.equal(Model.agentPrompt("Data: {quote}", q), Model.fillPrompt("Data: {quote}", q))
  assert.equal(Model.agentPrompt("hi", null), "hi")
})

test("agent settings accept array-like values (QVariantList in QML)", () => {
  const like = arr => Object.assign({ length: arr.length }, arr)
  assert.deepEqual(Model.normalizeAgentCommand(like(["printf", "%s", "{prompt}"])), ["printf", "%s", "{prompt}"])
  assert.deepEqual(Model.normalizeAgentPrompts(like([{ name: "R", prompt: "p" }])), [{ name: "R", prompt: "p" }])
})

test("quoteSummary carries technical notes when present", () => {
  const q = Object.assign(fullQuote(), { technical: ["AAPL is in an uptrend."] })
  assert.deepEqual(Model.quoteSummary(q).technical, ["AAPL is in an uptrend."])
  assert.equal(Model.quoteSummary(fullQuote()).technical, undefined)
})

test("appUrl: canonical symbol in a stockhq:// deep link", () => {
  assert.equal(Model.appUrl("TW:2330"), "stockhq://symbol/2330.TW")
  assert.equal(Model.appUrl("0700.hk"), "stockhq://symbol/0700.HK")
  assert.equal(Model.appUrl("  "), "")
})

test("parseAppProbe: binary path, URL handler, or nothing", () => {
  assert.deepEqual(Model.parseAppProbe("/home/u/.local/bin/stock-hq-app\nstock-hq-app.desktop\n"),
    { path: "/home/u/.local/bin/stock-hq-app", handler: "stock-hq-app.desktop", available: true })
  assert.deepEqual(Model.parseAppProbe("\nstock-hq-app.desktop\n"), { path: "", handler: "stock-hq-app.desktop", available: true })
  assert.equal(Model.parseAppProbe("\n\n").available, false)
  assert.equal(Model.parseAppProbe("").available, false)
  assert.equal(Model.parseAppProbe("stock-hq-app: not found\n").path, "")
})

test("appLaunchCommand: prefers the binary, falls back to xdg-open, empty when missing", () => {
  const bin = Model.parseAppProbe("/usr/bin/stock-hq-app\n")
  assert.equal(Model.appLaunchCommand("tw:2330", bin), "'/usr/bin/stock-hq-app' open '2330.TW'")
  const url = Model.parseAppProbe("\nstock-hq-app.desktop")
  assert.equal(Model.appLaunchCommand("HK:0700", url), "xdg-open 'stockhq://symbol/0700.HK'")
  assert.equal(Model.appLaunchCommand("AAPL", Model.parseAppProbe("")), "")
  assert.equal(Model.appLaunchCommand("", bin), "")
  assert.equal(Model.appLaunchCommand("A'B", bin), "'/usr/bin/stock-hq-app' open 'A'\\''B'")
})

test("app link only when installed and openInApp not false", () => {
  const yes = Model.parseAppProbe("/usr/bin/stock-hq-app\n")
  const no = Model.parseAppProbe("\n\n")
  assert.equal(Model.appLinkEnabled(true, yes), true)
  assert.equal(Model.appLinkEnabled("true", yes), true)
  assert.equal(Model.appLinkEnabled(true, no), false)
  assert.equal(Model.appLinkEnabled(false, yes), false)
  assert.equal(Model.appLinkEnabled("false", yes), false)
  assert.equal(Model.appLinkEnabled(true, null), false)
})
