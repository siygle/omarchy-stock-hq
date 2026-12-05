const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("fs")
const path = require("path")
const Model = require("../Model.js")

const root = path.join(__dirname, "..")
const M = Model.TW_NAMES_MARKER

// Shapes as served by the exchanges (trimmed to the fields we read).
const twse = JSON.stringify([
  { Date: "1151130", Code: "2330", Name: "台積電", ClosingPrice: "1000.00" },
  { Date: "1151130", Code: "0050", Name: "元大台灣50" },
  { Date: "1151130", Code: "2317", Name: " 鴻海 " }
])
const tpex = JSON.stringify([
  { Date: "1151201", SecuritiesCompanyCode: "6488", CompanyName: "環球晶", Close: "400" },
  { Date: "1151201", SecuritiesCompanyCode: "00679B", CompanyName: "元大美債20年" },
  { Date: "1151201", SecuritiesCompanyCode: "1260", CompanyName: "富味鄉(主板)" }
])
const esb = JSON.stringify([
  { Date: "1151201", SecuritiesCompanyCode: "1260", CompanyName: "富味鄉" },
  { Date: "1151201", SecuritiesCompanyCode: "7777", CompanyName: "興櫃測試" }
])

function output(parts) {
  return parts.map(([body, code]) => body + "\n" + M + " " + code + "\n").join("")
}

test("twListedCode: .TW and .TWO codes only", () => {
  assert.deepEqual(Model.twListedCode("2330.TW"), { code: "2330", suffix: "TW" })
  assert.deepEqual(Model.twListedCode("6488.two"), { code: "6488", suffix: "TWO" })
  assert.deepEqual(Model.twListedCode("00679B.TWO"), { code: "00679B", suffix: "TWO" })
  for (const s of ["AAPL", "0700.HK", "7203.T", "2330", "12.TW", "2330.TWX", "TW:2330", "", null]) assert.equal(Model.twListedCode(s), null, String(s))
})

test("parseTwNameList maps exact codes and keeps the exchange's names", () => {
  assert.deepEqual(Model.parseTwNameList(twse, "Code", "Name"), { "2330": "台積電", "0050": "元大台灣50", "2317": "鴻海" })
  assert.deepEqual(Model.parseTwNameList(tpex, "SecuritiesCompanyCode", "CompanyName"),
    { "6488": "環球晶", "00679B": "元大美債20年", "1260": "富味鄉(主板)" })
  const odd = JSON.stringify([{ Code: "23", Name: "x" }, { Code: "2330", Name: "" }, { Code: "2330", Name: "a\u0007b" },
    { Code: "1101", Name: "台泥" }, { Code: "1101", Name: "dup" }, { Code: 2002, Name: "中鋼" }, null])
  assert.deepEqual(Model.parseTwNameList(odd, "Code", "Name"), { "1101": "台泥" })
  assert.equal(Model.parseTwNameList("{\"not\":\"a list\"}", "Code", "Name"), null)
  assert.equal(Model.parseTwNameList("<html>", "Code", "Name"), null)
})

test("parseTwNamesOutput splits per source; failed or cut-off sources are skipped", () => {
  const all = Model.parseTwNamesOutput(output([[twse, 200], [tpex, 200], [esb, 200]]))
  assert.deepEqual(Object.keys(all), ["twse", "tpex", "tpex_esb"])
  assert.equal(all.twse["2330"], "台積電")
  assert.equal(all.tpex["6488"], "環球晶")
  const partial = Model.parseTwNamesOutput(output([[twse, 200], ["", "000"], ["<html>busy</html>", 503]]))
  assert.deepEqual(Object.keys(partial), ["twse"])
  const cut = Model.parseTwNamesOutput(output([[twse, 200]]) + tpex.slice(0, 40))
  assert.deepEqual(Object.keys(cut), ["twse"])
  assert.deepEqual(Model.parseTwNamesOutput(""), {})
})

test("mergeTwNameFetch keeps old names for failed sources and never writes an empty run", () => {
  const first = Model.mergeTwNameFetch(null, output([[twse, 200], [tpex, 200], [esb, 200]]), 1000)
  assert.equal(first.changed, true)
  const again = Model.mergeTwNameFetch(first.cache, output([["", "000"], [tpex.replace("環球晶", "環球晶圓"), 200], ["", "000"]]), 2000)
  assert.equal(again.changed, true)
  assert.equal(again.cache.sources.twse.at, 1000)
  assert.equal(again.cache.sources.twse.names["2330"], "台積電")
  assert.equal(again.cache.sources.tpex.at, 2000)
  assert.equal(again.cache.sources.tpex.names["6488"], "環球晶圓")
  const failed = Model.mergeTwNameFetch(first.cache, output([["", "000"], ["", "000"], ["", "000"]]), 3000)
  assert.equal(failed.changed, false)
  // The cache file round-trips and holds names only, no quote fields.
  const reread = Model.parseTwNameCache(JSON.stringify(first.cache))
  assert.deepEqual(reread, first.cache)
  assert.deepEqual(Object.keys(reread.sources.twse).sort(), ["at", "names"])
  assert.deepEqual(Model.parseTwNameCache("").sources, {})
  assert.deepEqual(Model.parseTwNameCache("{\"version\":2,\"sources\":{}}").sources, {})
})

test("daily TTL, hourly retry gate, and zh-TW + Taiwan-symbol gating", () => {
  const day = Model.TW_NAMES_TTL_MS
  const cache = Model.mergeTwNameFetch(null, output([[twse, 200], [tpex, 200], [esb, 200]]), 1000).cache
  assert.equal(Model.twNamesStale(cache, 1000 + day - 1), false)
  assert.equal(Model.twNamesStale(cache, 1000 + day), true)
  assert.equal(Model.twNamesStale(Model.mergeTwNameFetch(null, output([[twse, 200]]), 1000).cache, 2000), true)
  const empty = { version: 1, sources: {} }
  assert.equal(Model.twNamesShouldFetch("zh-TW", ["AAPL", "2330.TW"], empty, 5000, 0), true)
  assert.equal(Model.twNamesShouldFetch("en", ["2330.TW"], empty, 5000, 0), false)
  assert.equal(Model.twNamesShouldFetch("zh-TW", ["AAPL", "0700.HK"], empty, 5000, 0), false)
  assert.equal(Model.twNamesShouldFetch("zh-TW", ["6488.TWO"], cache, 2000, 0), false)
  const now = 10 * Model.TW_NAMES_RETRY_MS
  assert.equal(Model.twNamesShouldFetch("zh-TW", ["6488.TWO"], empty, now, now - Model.TW_NAMES_RETRY_MS + 1), false)
  assert.equal(Model.twNamesShouldFetch("zh-TW", ["6488.TWO"], empty, now, now - Model.TW_NAMES_RETRY_MS), true)
})

test("displayName overlays zh-TW names for .TW/.TWO only and never mutates the quote", () => {
  const lookup = Model.twNameLookup(Model.mergeTwNameFetch(null, output([[twse, 200], [tpex, 200], [esb, 200]]), 1000).cache)
  const tsmc = { symbol: "2330.TW", name: "Taiwan Semiconductor Manufacturing Company Limited", price: 1000 }
  const before = JSON.stringify(tsmc)
  assert.equal(Model.displayName(tsmc, "zh-TW", lookup), "台積電")
  assert.equal(JSON.stringify(tsmc), before)
  assert.equal(Model.displayName({ symbol: "6488.TWO", name: "GlobalWafers" }, "zh-TW", lookup), "環球晶")
  assert.equal(Model.displayName({ symbol: "1260.TWO", name: "FWX" }, "zh-TW", lookup), "富味鄉(主板)", "main board wins over 興櫃")
  assert.equal(Model.displayName({ symbol: "7777.TWO", name: "ESB" }, "zh-TW", lookup), "興櫃測試")
  // .TW codes never read the TPEx table and vice versa.
  assert.equal(Model.displayName({ symbol: "6488.TW", name: "Wrong board" }, "zh-TW", lookup), "Wrong board")
  assert.equal(Model.displayName({ symbol: "2330.TWO", name: "Wrong board" }, "zh-TW", lookup), "Wrong board")
  // Fallbacks: miss, other markets, English UI, no lookup yet.
  assert.equal(Model.displayName({ symbol: "9999.TW", name: "Unknown Co" }, "zh-TW", lookup), "Unknown Co")
  assert.equal(Model.displayName({ symbol: "0700.HK", name: "TENCENT" }, "zh-TW", lookup), "TENCENT")
  assert.equal(Model.displayName({ symbol: "AAPL", name: "Apple Inc." }, "zh-TW", lookup), "Apple Inc.")
  assert.equal(Model.displayName(tsmc, "en", lookup), tsmc.name)
  assert.equal(Model.displayName(tsmc, "zh-TW", null), tsmc.name)
  assert.equal(Model.displayName(tsmc, "zh-TW", Model.twNameLookup(null)), tsmc.name)
  // Agent prompts keep Yahoo's name.
  assert.equal(Model.quoteSummary(tsmc).name, tsmc.name)
})

test("fetch command: fixed exchange URLs, bounded by timeout, size and head", () => {
  const cmd = Model.twNamesCommand("UA/1")
  assert.equal(cmd[0], "sh")
  assert.match(cmd[2], /^timeout -k 2 "\$1" curl -sS /)
  assert.match(cmd[2], /--max-filesize "\$2"/)
  assert.match(cmd[2], /\| head -c "\$4"$/)
  assert.ok(cmd.includes("UA/1"))
  for (const src of Model.TW_NAME_SOURCES) assert.ok(cmd.includes(src.url), src.url)
  assert.deepEqual(Model.TW_NAME_SOURCES.map((s) => s.suffix), ["TW", "TWO", "TWO"])
})

test("panel wiring: separate cache file, views draw displayName, data keeps quote.name", () => {
  const panel = fs.readFileSync(path.join(root, "Panel.qml"), "utf8")
  assert.match(panel, /twNamesPath: cacheDir \+ "\/tw-names\.json"/)
  // Startup reads the name cache through a capped command, not FileView.
  assert.match(panel, /readTwNames\(\)/)
  assert.match(panel, /id: twNamesFile[\s\S]*?blockAllReads: true/)
  assert.match(panel, /privateStorageCommand\(\[root\.cacheDir, root\.watchlistsDir\], \[root\.watchlistsPath, root\.cachePath, root\.twNamesPath\]\)/)
  assert.match(panel, /function displayName\(quote\) \{\s*return Model\.displayName\(quote, root\.uiLanguage, root\.twNameLookup\)/)
  assert.doesNotMatch(panel, /\.name\s*=\s*[^=]*displayName/)
  const table = fs.readFileSync(path.join(root, "QuoteTable.qml"), "utf8")
  const detail = fs.readFileSync(path.join(root, "DetailView.qml"), "utf8")
  assert.match(table, /row\.valid \? table\.nameText\(row\.q\)/)
  assert.match(detail, /detail\.nameText\(detail\.quote\)/)
  const bar = fs.readFileSync(path.join(root, "BarWidget.qml"), "utf8")
  assert.doesNotMatch(bar, /displayName/)
})

test("TW name parsers enforce UTF-8 byte cap, row cap, and bidi/C1 filtering", () => {
  // 2.1M Traditional Chinese chars = ~2.1M UTF-16 units (< 6 MiB) but > 6 MiB UTF-8 bytes.
  const cjkOver = "台".repeat(Math.floor(Model.TW_NAMES_MAX_BYTES / 3) + 10)
  assert.ok(cjkOver.length < Model.TW_NAMES_MAX_BYTES)
  assert.deepEqual(Model.parseTwNamesOutput(output([[twse, 200]]) + cjkOver), {})
  assert.deepEqual(Model.parseTwNameCache(cjkOver).sources, {})

  // Bidi override and C1 controls are rejected.
  const bidi = JSON.stringify([
    { Code: "2330", Name: "台\u202E積電" },
    { Code: "2317", Name: "鴻\u0085海" },
    { Code: "2454", Name: "聯發科" }
  ])
  assert.deepEqual(Model.parseTwNameList(bidi, "Code", "Name"), { "2454": "聯發科" })

  // Raw row iteration cap stops before scanning past TW_NAMES_MAX_ROWS.
  const huge = new Array(Model.TW_NAMES_MAX_ROWS + 5).fill({ Code: "BAD", Name: "" })
  huge[Model.TW_NAMES_MAX_ROWS + 2] = { Code: "2330", Name: "台積電" }
  assert.deepEqual(Model.parseTwNameList(huge, "Code", "Name"), {})
})
