const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("fs")
const path = require("path")
const Model = require("../Model.js")

const root = path.join(__dirname, "..")
const en = Model.parseCatalog(fs.readFileSync(path.join(root, "i18n/en.json"), "utf8"))
const zhTw = Model.parseCatalog(fs.readFileSync(path.join(root, "i18n/zh-TW.json"), "utf8"))
const catalogs = { en, "zh-TW": zhTw }

function tFor(language) {
  return (key, fallback) => Model.catalogText(catalogs, language, key, fallback)
}

test("normalizeUiLanguage accepts en, zh-TW, and system (empty is system)", () => {
  assert.equal(Model.normalizeUiLanguage(null), "system")
  assert.equal(Model.normalizeUiLanguage(""), "system")
  assert.equal(Model.normalizeUiLanguage("system"), "system")
  assert.equal(Model.normalizeUiLanguage("SYSTEM"), "system")
  assert.equal(Model.normalizeUiLanguage("en"), "en")
  assert.equal(Model.normalizeUiLanguage("EN"), "en")
  assert.equal(Model.normalizeUiLanguage("zh-TW"), "zh-TW")
  assert.equal(Model.normalizeUiLanguage("zh_TW"), "zh-TW")
  assert.equal(Model.normalizeUiLanguage("zh-tw"), "zh-TW")
  assert.equal(Model.normalizeUiLanguage("zh-CN"), "system")
  assert.equal(Model.normalizeUiLanguage("ja"), "system")
})

test("resolveUiLanguage: system follows Omarchy only for en and zh-TW, else en", () => {
  assert.equal(Model.resolveUiLanguage("system", "zh-TW"), "zh-TW")
  assert.equal(Model.resolveUiLanguage("", "zh-TW"), "zh-TW")
  assert.equal(Model.resolveUiLanguage(null, "en"), "en")
  assert.equal(Model.resolveUiLanguage("system", "zh-CN"), "en")
  assert.equal(Model.resolveUiLanguage("system", "zh"), "en")
  assert.equal(Model.resolveUiLanguage("system", "ja"), "en")
  assert.equal(Model.resolveUiLanguage("system", ""), "en")
  assert.equal(Model.resolveUiLanguage("system", "pt-BR"), "en")
  assert.equal(Model.resolveUiLanguage("en", "zh-TW"), "en")
  assert.equal(Model.resolveUiLanguage("zh-TW", "en"), "zh-TW")
  assert.equal(Model.resolveUiLanguage("zh-TW", "zh-CN"), "zh-TW")
})

test("catalogs are complete and never silently reuse zh-TW for English or zh-CN", () => {
  const enKeys = Object.keys(en).sort()
  const zhKeys = Object.keys(zhTw).sort()
  assert.deepEqual(zhKeys, enKeys)
  assert.ok(enKeys.length >= 190)
  const prefixes = ["settings.", "common.", "list.", "table.col.", "gist.", "detail.", "screener.", "ta.", "error.", "agent."]
  for (const key of enKeys) assert.ok(prefixes.some((p) => key.startsWith(p)), key)
  for (const key of enKeys) {
    assert.equal(typeof en[key], "string")
    assert.equal(typeof zhTw[key], "string")
    assert.ok(en[key].length > 0, key)
    assert.ok(zhTw[key].length > 0, key)
  }
  assert.equal(Model.catalogText(catalogs, "en", "settings.title"), "Settings")
  assert.equal(Model.catalogText(catalogs, "zh-TW", "settings.title"), "設定")
  assert.equal(Model.catalogText(catalogs, "zh-CN", "settings.title"), "Settings")
  assert.equal(Model.catalogText(catalogs, "en", "settings.custom"), "Custom")
  assert.equal(Model.catalogText(catalogs, "zh-TW", "settings.custom"), "自訂")
  assert.equal(zhTw["settings.languageEn"], "English")
  assert.equal(en["settings.languageZhTw"], "繁體中文")
  assert.equal(zhTw["settings.languageSystem"], "依照系統語系")
  assert.ok(!fs.existsSync(path.join(root, "i18n/zh.json")))
})

test("SETTINGS_MESSAGES fallbacks match the English catalog", () => {
  for (const spec of Object.values(Model.SETTINGS_MESSAGES)) {
    assert.equal(en[spec.key], spec.fallback, spec.key)
    assert.ok(zhTw[spec.key])
  }
})

test("import/export and theme status store a kind and translate in formatSettingsMessage", () => {
  const exported = Model.settingsMessage("exported", ["/tmp/lists.json"])
  assert.deepEqual(exported, { kind: "exported", args: ["/tmp/lists.json"] })
  assert.equal(Model.formatSettingsMessage(exported, tFor("en")), "Exported /tmp/lists.json")
  assert.equal(Model.formatSettingsMessage(exported, tFor("zh-TW")), "已匯出 /tmp/lists.json")
  const limit = Model.importFailedLimitMessage()
  assert.equal(limit.kind, "importFailedLimit")
  assert.equal(limit.args.length, 3)
  assert.match(Model.formatSettingsMessage(limit, tFor("en")), /over the limit of \d+ lists/)
  assert.match(Model.formatSettingsMessage(limit, tFor("zh-TW")), /超過 \d+ 個清單/)
  assert.deepEqual(Model.themeStatusState(false, "Tokyo Night"), { kind: "themeNotFound", args: [] })
  assert.equal(Model.formatSettingsMessage(Model.themeStatusState(false, ""), tFor("zh-TW")), "找不到主題 — 改用工作列顏色")
  assert.equal(Model.formatSettingsMessage(Model.themeStatusState(true, "  Tokyo Night  "), tFor("zh-TW")), "Tokyo Night")
  assert.equal(Model.formatSettingsMessage(Model.themeStatusState(true, ""), tFor("en")), "Current Omarchy theme")
})

test("agent provider notes and default captions switch with the catalog", () => {
  const missing = Model.effectiveAgentProvider("codex", { claude: true, codex: false }, "ready")
  const note = Model.agentProviderNoteMessage(missing)
  assert.deepEqual(note, { kind: "agentUnavailable", args: ["Codex", "Claude"] })
  assert.match(Model.formatSettingsMessage(note, tFor("en")), /Codex is not installed.*Running Claude/)
  assert.equal(Model.formatSettingsMessage(note, tFor("zh-TW")), "找不到 Codex，改用 Claude。請在設定裡另選一個工具。")
  const custom = Model.agentProviderNoteMessage(
    Model.effectiveAgentProvider("codex", { claude: false, codex: false }, "ready"))
  assert.deepEqual(custom, { kind: "agentUnavailable", args: ["Codex", "custom"] })
  assert.match(Model.formatSettingsMessage(custom, tFor("en")), /Running Custom/)
  assert.match(Model.formatSettingsMessage(custom, tFor("zh-TW")), /改用 自訂/)
  assert.deepEqual(Model.systemDefaultAgentMessage("pi"), { kind: "systemDefaultUnsupported", args: ["pi"] })
  assert.equal(Model.formatSettingsMessage(Model.systemDefaultAgentMessage("pi"), tFor("zh-TW")),
    "系統預設：pi（本外掛尚未支援）")
  assert.equal(Model.formatSettingsMessage(Model.systemDefaultAgentMessage("claude"), tFor("en")),
    "System default: Claude")
  assert.equal(Model.formatSettingsMessage(Model.settingsMessage("probeMissing"), tFor("zh-TW")),
    "無法偵測 Omarchy 代理人")
})

test("plugin sources use Commons.Translations and do not use qsTr", () => {
  const settings = fs.readFileSync(path.join(root, "SettingsView.qml"), "utf8")
  const strings = fs.readFileSync(path.join(root, "Strings.qml"), "utf8")
  const panel = fs.readFileSync(path.join(root, "Panel.qml"), "utf8")
  assert.match(strings, /Translations\s+\{/)
  assert.match(strings, /directory:\s*Qt\.resolvedUrl\("i18n"\)/)
  assert.match(strings, /I18n\.language/)
  assert.match(settings, /Model\.UI_LANGUAGE_CHIPS/)
  assert.match(panel, /setting\("uiLanguage",\s*"system"\)/)
  assert.doesNotMatch(settings + strings + panel, /\bqsTr\s*\(/)
})

function placeholders(text) {
  return (String(text).match(/%\d+/g) || []).sort().join(",")
}

test("en and zh-TW use the same %N placeholders and keep {tokens} and ⏎ hints", () => {
  for (const key of Object.keys(en)) {
    assert.equal(placeholders(zhTw[key]), placeholders(en[key]), key)
    const tokens = (en[key].match(/\{\w+\}/g) || []).join(",")
    assert.equal((zhTw[key].match(/\{\w+\}/g) || []).join(","), tokens, key)
    assert.equal(zhTw[key].includes("⏎"), en[key].includes("⏎"), key)
  }
})

test("zh-TW copy is Traditional Chinese (no common Simplified-only characters)", () => {
  const simplified = /[这个们为发设时间显开关数据请选无应该从读写报价资离来还]/
  for (const [key, value] of Object.entries(zhTw)) assert.doesNotMatch(value, simplified, key)
})

// Every t("key", "fallback") / tn(...) / labelKey in the views must match
// en.json, or English would differ between catalog and fallback.
test("QML fallbacks match en.json and every key exists in both catalogs", () => {
  const used = new Set()
  for (const file of ["QuoteTable.qml", "DetailView.qml", "ScreenerView.qml"]) {
    const src = fs.readFileSync(path.join(root, file), "utf8")
    for (const m of src.matchAll(/\bt\("([\w.]+)",\s*"((?:[^"\\]|\\.)*)"/g)) {
      used.add(m[1])
      assert.equal(en[m[1]], JSON.parse('"' + m[2] + '"'), file + " " + m[1])
    }
    for (const m of src.matchAll(/\btn\("([\w.]+)",[^,]+,\s*"((?:[^"\\]|\\.)*)",\s*"((?:[^"\\]|\\.)*)"/g)) {
      used.add(m[1])
      assert.equal(en[m[1] + ".one"], JSON.parse('"' + m[2] + '"'), m[1] + ".one")
      assert.equal(en[m[1] + ".other"], JSON.parse('"' + m[3] + '"'), m[1] + ".other")
      assert.ok(zhTw[m[1] + ".one"] && zhTw[m[1] + ".other"], m[1])
    }
    for (const m of src.matchAll(/label: "([^"]*)", labelKey: "([\w.]+)"/g)) {
      used.add(m[2])
      assert.equal(en[m[2]], m[1], m[2])
    }
  }
  for (const key of used) assert.ok(zhTw[key] || zhTw[key + ".one"], key)
  assert.ok(used.size >= 90, String(used.size))
})

test("Model UI_TEXT and screener warning fallbacks match en.json", () => {
  for (const [key, value] of Object.entries(Model.UI_TEXT)) assert.equal(en[key], value, key)
  for (const [code, text] of Object.entries(Model.SCREENER_WARNING_TEXT)) {
    assert.equal(en["screener.warn." + code], "%1 " + text, code)
    assert.ok(zhTw["screener.warn." + code], code)
  }
  const warnings = { dropped_duplicate: 2, truncated_to_max: 1 }
  const msgs = Model.screenerWarningMessages(warnings)
  assert.equal(Model.messageLines(msgs).join(" · "), Model.screenerWarningText(warnings))
  assert.equal(Model.screenerWarningText(warnings), "1 over the max, cut · 2 duplicates dropped")
  assert.equal(msgs.map((m) => Model.formatMessage(m, tFor("zh-TW"))).join(" · "), "超過上限，刪去 1 個 · 移除 2 個重複項目")
})

test("formatArgs fills %N in one pass", () => {
  assert.equal(Model.formatArgs("%1 then %2", ["a%2", "b"]), "a%2 then b")
  assert.equal(Model.formatArgs("up %1%.", ["5"]), "up 5%.")
  assert.equal(Model.formatArgs("%1 %3", ["x"]), "x %3")
})

function series(from, to, n) {
  const out = []
  for (let i = 0; i < n; i++) out.push({ t: i, c: from + ((to - from) * i) / (n - 1) })
  return out
}

test("technical notes: full-sentence templates, English lines unchanged for prompts", () => {
  const up = Model.technicalSummary({ symbol: "TEST" }, series(100, 130, 60), [])
  assert.equal(up.available, true)
  assert.equal(up.lines[0], "TEST is in an uptrend over the selected chart, moving +30.00%.")
  assert.deepEqual(up.lines, up.messages.map((m) => Model.formatMessage(m, tFor("en"))))
  const zh = up.messages.map((m) => Model.formatMessage(m, tFor("zh-TW")))
  assert.equal(zh[0], "TEST 在目前圖表區間呈上漲趨勢，變動 +30.00%。")
  assert.ok(zh.some((l) => l.startsWith("股價高於 SMA20（")), zh.join("\n"))
  assert.ok(zh.some((l) => /^RSI14 為 \d+（超買）。$/.test(l)), zh.join("\n"))
  for (const line of zh) assert.doesNotMatch(line, /\b(above|below|uptrend|downtrend|positive|weak|momentum)\b/)

  const down = Model.technicalSummary({ symbol: "DN" }, series(130, 100, 60), [])
  assert.match(down.lines[0], /^DN is in a downtrend over the selected chart, moving -23\.08%\.$/)
  assert.match(Model.formatMessage(down.messages[0], tFor("zh-TW")), /^DN 在目前圖表區間呈下跌趨勢，變動 -23\.08%。$/)
  assert.ok(down.lines.some((l) => /^Price is below SMA20 \(.*\), suggesting weak short-term momentum\.$/.test(l)))
  assert.ok(down.lines.some((l) => /^SMA50 is .*; price is below it\.$/.test(l)))

  const flat = Model.technicalSummary(null, series(100, 100.5, 3), [{ v: 10 }, { v: 30 }])
  assert.equal(flat.lines[0], "This symbol is in a sideways range over the selected chart, moving +0.50%.")
  assert.equal(Model.formatMessage(flat.messages[0], tFor("zh-TW")), "此標的 在目前圖表區間呈盤整走勢，變動 +0.50%。")

  const none = Model.technicalSummary({ symbol: "X" }, [{ t: 1, c: 1 }], [])
  assert.equal(none.available, false)
  assert.deepEqual(none.lines, ["Not enough chart data for technical analysis yet."])
  assert.equal(Model.formatMessage(none.messages[0], tFor("zh-TW")), "圖表資料不足，暫時無法做技術分析。")
})

test("on-screen errors translate; stored English text is left as-is", () => {
  const samples = [
    "No data", "No cached data", "Not Found", "Cancelled", "gh CLI not found", "gh exited with 4",
    "Unexpected gh output", "Gist file is over the watchlist limits", "Agent exited with code 2",
    "Agent command not found: claude. Set agentCommand or screenerCommand (see README).",
    "could not read watchlist.json (exit 3) — work folder kept: /tmp/w",
    "Result rejected: bad JSON — work folder kept: /tmp/w", "Could not save the result: disk full",
    "Already 10 lists: delete one first", "Check at least one symbol", "Type a theme first"
  ]
  for (const s of samples) {
    assert.ok(Model.displayMessage(s), s)
    assert.equal(Model.localizeText(s, tFor("en")), s)
    assert.equal(Model.localizeText(s), s)
  }
  const z = tFor("zh-TW")
  assert.equal(Model.errorLabel("No cached data", z), "尚無快取資料")
  assert.equal(Model.errorLabel("", z), "沒有資料")
  assert.equal(Model.errorLabel(undefined, tFor("en")), "No data")
  assert.equal(Model.localizeText("gh exited with 4", z), "gh 結束，代碼 4")
  assert.equal(Model.localizeText("could not read watchlist.json (exit 3) — work folder kept: /tmp/w", z),
    "無法讀取 watchlist.json（結束代碼 3） — 已保留工作資料夾：/tmp/w")
  assert.equal(Model.localizeText("watchlist.json is not a regular file (symlinks are refused) — work folder kept: /tmp/w", z),
    "watchlist.json 不是一般檔案（拒絕符號連結） — 已保留工作資料夾：/tmp/w")
  assert.equal(Model.localizeText("Agent timed out", z), "AI 工具執行逾時")
  assert.equal(Model.localizeText("Already 10 lists: delete one first", z), "已有 10 個清單：請先刪除一個")
  // Unknown text (curl, gh, Yahoo details) passes through untouched.
  assert.equal(Model.localizeText("Could not resolve host: query1.finance.yahoo.com", z), "Could not resolve host: query1.finance.yahoo.com")
  assert.equal(Model.localizeText("", z), "")
  // Quote rows keep the stored English error that the cache and retries compare.
  const rows = Model.quoteRowsForSymbols([], ["AAPL"], "No cached data")
  assert.equal(rows[0].error, "No cached data")
  assert.equal(Model.shouldRetry([{ symbol: "X", error: "Not Found" }]), false)
})

test("agent preset chip labels translate; prompts and custom names do not", () => {
  const z = tFor("zh-TW")
  assert.deepEqual(Model.DEFAULT_AGENT_PROMPTS.map((p) => Model.agentPresetLabel(p.name, z)), ["快速觀點", "技術面", "新聞與催化劑"])
  assert.deepEqual(Model.DEFAULT_AGENT_PROMPTS.map((p) => Model.agentPresetLabel(p.name, tFor("en"))), Model.DEFAULT_AGENT_PROMPTS.map((p) => p.name))
  assert.equal(Model.agentPresetLabel("My own preset", z), "My own preset")
  assert.equal(Model.agentPresetLabel("toString", z), "toString")
  assert.equal(Model.agentPresetLabel("constructor", z), "constructor")
  assert.equal(Model.agentPresetLabel("Custom", z), "自訂")
  assert.match(Model.DEFAULT_AGENT_PROMPTS[0].prompt, /^You are an equity research assistant\./)
})

test("dates follow the UI language; plurals pick .one only for 1", () => {
  assert.equal(Model.uiLocaleName("zh-TW"), "zh_TW")
  assert.equal(Model.uiLocaleName("en"), "en_US")
  assert.equal(Model.uiLocaleName("ja"), "en_US")
  assert.equal(Model.dateFormat("weekdayTime", "en"), "ddd HH:mm")
  assert.equal(Model.dateFormat("dayMonth", "en"), "d MMM")
  assert.equal(Model.dateFormat("dayMonth", "zh-TW"), "M月d日")
  assert.equal(Model.dateFormat("dayMonthTime", "zh-TW"), "M月d日 HH:mm")
  assert.equal(Model.dateFormat("time", "zh-TW"), "HH:mm")
  assert.equal(Model.dateFormat("nope", "en"), "d MMM HH:mm")
  assert.equal(Model.pluralKey("screener.sources", 1), "screener.sources.one")
  assert.equal(Model.pluralKey("screener.sources", 0), "screener.sources.other")
  assert.equal(Model.pluralKey("screener.sources", 2), "screener.sources.other")
})

test("views route text through the reactive panel tr(); no hardcoded zh in QML", () => {
  const panel = fs.readFileSync(path.join(root, "Panel.qml"), "utf8")
  assert.match(panel, /function tr\(key, fallback, args\) \{\s*var _ = root\.i18nEpoch/)
  assert.match(panel, /function formatDate\(date, kind\) \{\s*var _ = root\.i18nEpoch/)
  assert.match(panel, /"--title", root\.tr\("settings\.exportDialogTitle"/)
  assert.match(panel, /"--title", root\.tr\("settings\.importDialogTitle"/)
  for (const file of ["QuoteTable.qml", "DetailView.qml", "ScreenerView.qml", "SettingsView.qml"]) {
    const src = fs.readFileSync(path.join(root, file), "utf8")
    assert.match(src, /stocks\.tr\(key, fallback, args\)/, file)
    assert.doesNotMatch(src, /Qt\.format(Date)?Time\([^)]*"(ddd|d MMM)/, file)
  }
  const settings = fs.readFileSync(path.join(root, "SettingsView.qml"), "utf8")
  assert.doesNotMatch(settings, /\bStrings\s*\{/)
  const detail = fs.readFileSync(path.join(root, "DetailView.qml"), "utf8")
  assert.doesNotMatch(detail, /在 App 開啟/)
  assert.match(detail, /detail\.t\("detail\.openApp", "Open in app ↗  \(o\)"\)/)
  assert.equal(zhTw["detail.openApp"], "在 App 開啟 ↗  (o)")
})

test("default list names stay English in storage (never language-dependent)", () => {
  assert.equal(Model.screenerListName("", "", [], new Date(2026, 11, 1)), "Prompt list 2026-12-01")
  const panel = fs.readFileSync(path.join(root, "Panel.qml"), "utf8")
  assert.match(panel, /name: "List " \+ \(lists\.length \+ 1\)/)
})
