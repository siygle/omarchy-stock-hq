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
  assert.ok(enKeys.length >= 40)
  assert.ok(enKeys.every((key) => key.startsWith("settings.")))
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
