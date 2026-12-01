import QtQuick
import QtTest
import "../Model.js" as Model

// Loads the real QuoteTable and DetailView against a stub panel whose tr()
// and formatDate() behave like Panel.qml in zh-TW. i18n-views.test.js
// injects the real zh-TW catalog into `catalog` before running this.
TestCase {
  id: harness
  name: "I18nViews"
  when: windowShown
  visible: true
  width: 1000
  height: 1400

  property string pluginDir: ""
  property var catalog: ({})

  function tr(key, fallback, args) {
    var text = catalog[key] !== undefined ? catalog[key] : fallback
    return Model.formatArgs(text, args || [])
  }
  function formatDate(date, kind) {
    var d = date instanceof Date ? date : new Date(date)
    return d.toLocaleString(Qt.locale(Model.uiLocaleName("zh-TW")), Model.dateFormat(kind, "zh-TW"))
  }

  function series(from, to) {
    var out = []
    for (var i = 0; i < 60; i++) out.push({ t: 1762770000 + i * 86400, c: from + (to - from) * i / 59 })
    return out
  }
  function quote(symbol, name, price, prev) {
    return {
      symbol: symbol, name: name, price: price, prevClose: prev, open: prev, change: price - prev,
      changePct: (price - prev) / prev * 100, dayLow: price - 2, dayHigh: price + 1,
      week52Low: price * 0.7, week52High: price * 1.2, volume: 52000000, exchange: "NasdaqGS", currency: "USD",
      marketTime: 1762770000, series: series(prev * 0.8, price)
    }
  }

  QtObject { id: gist; property bool configured: true; property string status: "idle"; property string error: ""; property var lastSynced: new Date(1762770000000); property bool busy: false; function create(l) {} }

  function makeStocks() {
    var detailQuote = quote("AAPL", "Apple Inc.", 189.2, 180.0)
    return {
      tr: harness.tr, formatDate: harness.formatDate,
      opened: true, view: "list", editing: false, bar: null,
      fontFamily: "sans-serif", fonts: Model.fontRoles(13),
      textColor: "#c0caf5", mutedForeground: "#565f89", upColor: "#9ece6a", downColor: "#f7768e",
      urgentForeground: "#f7768e", accentColor: "#7aa2f7", surfaceColor: "#1a1b26",
      validCount: 1, summary: ({ up: 1, down: 0, avgPct: 0.12 }), displayCurrency: "",
      lastUpdated: new Date(1762770000000), loading: false, cursorIndex: -1, sortKey: "", sortDesc: true,
      editingIndex: -1, fetchError: "", activeWatchlist: 0,
      activeList: ({ name: "Main", symbols: ["AAPL", "2330.TW"] }), symbols: ["AAPL", "2330.TW"],
      watchlists: [{ name: "Main", symbols: ["AAPL", "2330.TW"] }, { name: "台灣", symbols: ["2330.TW"] }],
      tableQuotes: [quote("AAPL", "Apple Inc.", 189.2, 188.0), quote("2317.TW", "Hon Hai Precision Industry Co., Ltd.", 220, 218),
        quote("0700.HK", "TENCENT", 400, 398), Model.emptyQuote("2330.TW", "No cached data")],
      displayName: function(q) { return Model.displayName(q, "zh-TW", { TW: { "2317": "鴻海", "2330": "台積電" }, TWO: {} }) },
      gistSync: gist, screener: { phase: "idle", busy: false, elapsed: "" },
      detailQuote: detailQuote, activeRange: "5d", chartLoading: false, appAvailable: true,
      agentPrompts: Model.DEFAULT_AGENT_PROMPTS,
      agentRunner: { running: false, blocked: false, runningSymbol: "", resultFor: function(s) { return { status: "saved", prompt: "Quick take", at: 1762770000000, output: "ok" } }, elapsedFor: function(s) { return "" }, cancel: function() {} },
      seriesFor: function(q) { return q.series },
      analysisFor: function(q, s) { return Model.technicalSummary(q, s, []) },
      rangeLabel: function(r) { return r.toUpperCase() },
      formatStamp: function(ts, r) { return harness.formatDate(new Date(ts * 1000), "weekdayTime") },
      currencyLabel: function(q) { return q.currency },
      trendColor: function(q) { return "#9ece6a" }, directionColor: function(s) { return "#9ece6a" },
      showScreener: function() {}, showSettings: function() {}, showList: function() {}, selectCurrency: function(d) {},
      refresh: function() {}, selectWatchlist: function(i) {}, addWatchlist: function() {}, renameActiveWatchlist: function(n) {},
      releaseInput: function() {}, deleteActiveWatchlist: function() {}, cycleSort: function(k) {}, setSort: function(k, d) {},
      showDetail: function(s) {}, beginEditSymbol: function(s) {}, submitSymbols: function(t) {}, removeSymbol: function(s) {},
      syncNow: function() {}, openGist: function() {}, selectRange: function(r) {}, openQuotePage: function(s) {},
      openInApp: function(s) {}, runAgent: function(n, p) {}, openAgentFile: function(s) {}
    }
  }

  property var stocks: makeStocks()

  Loader { id: tableLoader; width: 980 }
  Loader { id: detailLoader; y: 500; width: 980 }

  function texts(item, out) {
    out = out || []
    if (!item) return out
    if (item.text !== undefined && typeof item.text === "string" && item.text !== "") out.push(item.text)
    if (item.placeholderText !== undefined && item.placeholderText) out.push(item.placeholderText)
    var kids = item.children || []
    for (var i = 0; i < kids.length; i++) texts(kids[i], out)
    return out
  }
  function has(list, needle) {
    for (var i = 0; i < list.length; i++) if (String(list[i]).indexOf(needle) !== -1) return true
    return false
  }

  function test_quoteTableFollowsZhTw() {
    tableLoader.setSource(pluginDir + "/QuoteTable.qml", { stocks: stocks, maxHeight: 400 })
    tryVerify(function() { return tableLoader.status === Loader.Ready })
    wait(50)
    var list = texts(tableLoader.item)
    var want = ["代號", "名稱", "成交", "漲跌", "量", "更新於 ", "+ 清單", "+ 用提示詞建立", "刪除清單", "尚無快取資料",
      "點一列（或 j/k + Enter）", "在跑馬燈按滑鼠中鍵重新整理", "同步", "開啟 Gist ↗", "Gist ✓ ", "新增代號，例如 TW:2330 ⏎", "週"]
    for (var i = 0; i < want.length; i++) verify(has(list, want[i]), want[i] + " missing in " + JSON.stringify(list))
    verify(has(list, "Apple Inc.") && has(list, "TENCENT"), "non-Taiwan names stay as Yahoo serves them")
    verify(has(list, "鴻海") && !has(list, "Hon Hai"), "zh-TW draws the TWSE short name for .TW")
    verify(has(list, "Stock HQ"), "brand stays")
    verify(has(list, "52w") && has(list, "1D"), "kept abbreviations")
  }

  function test_detailViewFollowsZhTw() {
    detailLoader.setSource(pluginDir + "/DetailView.qml", { stocks: stocks })
    tryVerify(function() { return detailLoader.status === Loader.Ready })
    wait(50)
    var list = texts(detailLoader.item)
    var want = ["‹ 全部", "技術分析", "AAPL 在目前圖表區間呈上漲趨勢", "昨收", "開盤", "52 週區間", "最後成交", "週",
      "在 Yahoo 財經開啟 ↗", "在 App 開啟 ↗  (o)", "AI 工具", "快速觀點", "技術面", "新聞與催化劑",
      "自訂提示詞 — {symbol}", "快速觀點 · 儲存於 ", "月"]
    for (var i = 0; i < want.length; i++) verify(has(list, want[i]), want[i] + " missing in " + JSON.stringify(list))
    verify(!has(list, "Technical analysis") && !has(list, "Prev close") && !has(list, "uptrend"), JSON.stringify(list))
  }
}
