import QtQuick
import QtTest
import "Model.js" as Model

// Loads the real ScreenerView.qml (copied next to this file by
// screener-qml.test.js) against stub stocks/job objects whose agent strings
// carry markup pointing at a local image server.
TestCase {
  id: harness
  name: "ScreenerView"
  when: windowShown
  visible: true
  width: 900
  height: 900

  property string imageUrl: "__IMAGE_URL__"
  readonly property string evil: '台積電 <img src="' + imageUrl + '?n"> A&B'

  QtObject {
    id: job
    property string phase: "idle"
    property var rows: []
    property string prompt: ""
    property int limit: 20
    property bool wantReport: false
    property string error: ""
    property var log: []
    property string elapsed: "0:03"
    property int checkedCount: 0
    property var warnings: ({})
    property int found: 0
    property string reportPath: ""
    property string reportNote: ""
    property string sidecarPath: ""
    property string addedName: ""
    function cancel() {}
    function setChecked(i, c) {}
    function setAllChecked(c) {}
  }

  QtObject {
    id: stocks
    property bool opened: true
    property string view: "screener"
    property var screener: job
    property var watchlists: [{ name: "Main", symbols: ["AAPL"] }]
    property color textColor: "#c0caf5"
    property color mutedForeground: "#787c99"
    property color urgentForeground: "#f7768e"
    property color accentColor: "#7aa2f7"
    property color surfaceColor: "#1a1b26"
    property string fontFamily: "monospace"
    property var fonts: Model.fontRoles(13)
    property real maxContentHeight: 800
    property bool editing: false
    property string screenerDraft: ""
    property string screenerMaxDraft: "20"
    property string screenerListDraft: ""
    property bool screenerWantReport: false
    property string screenerMessage: ""
    property var screenerCommand: ["claude", "-p"]
    property string screenerProviderName: "Claude"
    // Panel exposes the note as a settings message (kind + args), not text.
    property var agentProviderNoteMessage: null
    property var agentRunner: QtObject { property bool running: false }
    property int started: 0
    property int released: 0
    function showList() {}
    function startScreener() { started++ }
    function releaseInput() { released++; editing = false }
    function addScreenerWatchlist() {}
    function discardScreener() {}
    function openScreenerReport() {}
  }

  Loader {
    id: pageLoader
    width: 880
    source: "ScreenerView.qml"
    onLoaded: item.stocks = stocks
  }

  // Not set via property binding: ScreenerView reads stocks in bindings, so
  // it must exist before the first evaluation. Loader.setSource with
  // initial properties does that.
  Component.onCompleted: pageLoader.setSource("ScreenerView.qml", { stocks: stocks })

  function collect(item, out) {
    if (!item) return
    out.push(item)
    // A TextField's own placeholder/background are Qt's, not agent strings.
    if (item.echoMode !== undefined) return
    var kids = item.children
    for (var i = 0; i < kids.length; i++) collect(kids[i], out)
    if (item.contentItem && item.contentItem !== item && out.indexOf(item.contentItem) === -1) collect(item.contentItem, out)
  }

  function all() {
    var out = []
    collect(pageLoader.item, out)
    return out
  }

  function fieldNames() {
    var out = []
    var items = all()
    for (var i = 0; i < items.length; i++)
      if (items[i].echoMode !== undefined && items[i].objectName) out.push(items[i].objectName)
    out.sort()
    return out.join(",")
  }

  function texts() {
    var out = []
    var items = all()
    for (var i = 0; i < items.length; i++)
      if (items[i].textFormat !== undefined && items[i].echoMode === undefined && items[i].text !== undefined) out.push(items[i])
    return out
  }

  function previewState() {
    job.prompt = evil
    job.rows = [
      { symbol: "2330.TW", market: "TW", name: evil, reason: '<img src="' + imageUrl + '?r"> **bold** [x](https://e.com)', sources: ["https://e.com"], include: true, yahooStatus: "ok", yahooName: evil },
      { symbol: "ZZZZ", market: "US", name: "<b>fake</b>", reason: "r", sources: ["https://e.com"], include: true, yahooStatus: "not_found", yahooName: "" }
    ]
    job.checkedCount = 2
    job.warnings = { dropped_duplicate: 1 }
    job.phase = "preview"
  }

  function test_1_formHasPromptAndMaxFields() {
    tryVerify(function() { return pageLoader.item !== null })
    compare(fieldNames(), "screenerMax,screenerPrompt")
  }

  function test_2_previewIsPlainTextAndFetchesNothing() {
    previewState()
    tryVerify(function() { return fieldNames() === "screenerListName" })
    job.log = [evil]
    job.error = evil
    stocks.screenerMessage = evil
    wait(400)
    var list = texts()
    verify(list.length > 10, "found " + list.length + " text items")
    var shown = 0
    for (var i = 0; i < list.length; i++) {
      compare(list[i].textFormat, Text.PlainText, "Text #" + i + " '" + String(list[i].text).slice(0, 40) + "'")
      if (String(list[i].text).indexOf("<img") !== -1) shown++
    }
    verify(shown >= 3, "markup is shown literally (" + shown + ")")
  }

  function test_3_fieldsGoAwayWithThePage() {
    previewState()
    tryVerify(function() { return fieldNames() === "screenerListName" })
    job.phase = "running"
    compare(fieldNames(), "")
    job.phase = "idle"
    compare(fieldNames(), "screenerMax,screenerPrompt")
    stocks.view = "list"
    compare(fieldNames(), "")
    stocks.view = "screener"
    stocks.opened = false
    compare(fieldNames(), "")
    stocks.opened = true
    compare(fieldNames(), "screenerMax,screenerPrompt")
  }

  function field(name) {
    var items = all()
    for (var i = 0; i < items.length; i++)
      if (items[i].echoMode !== undefined && items[i].objectName === name) return items[i]
    return null
  }

  function recreateForm() {
    job.phase = "idle"
    stocks.view = "list"
    compare(fieldNames(), "")
    stocks.view = "screener"
    compare(fieldNames(), "screenerMax,screenerPrompt")
  }

  // The fields have no live `text:` binding (a Bopomofo IME loses its
  // preedit when `text` is written back). Real IME preedit cannot be sent
  // from QML, so this covers the draft round trip with plain key events.
  function test_4_promptDraftRestoresAndFollowsTyping() {
    stocks.screenerDraft = "台股 散熱"
    stocks.screenerMaxDraft = "12"
    recreateForm()
    var prompt = field("screenerPrompt")
    compare(prompt.text, "台股 散熱")
    compare(field("screenerMax").text, "12")
    compare(prompt.inputMethodComposing, false)

    prompt.forceActiveFocus()
    tryVerify(function() { return prompt.activeFocus })
    verify(stocks.editing, "focus marks the panel as editing")
    prompt.cursorPosition = prompt.text.length
    keyClick(Qt.Key_A)
    keyClick(Qt.Key_I)
    compare(prompt.text, "台股 散熱ai")
    compare(stocks.screenerDraft, "台股 散熱ai")

    // Only user edits write the draft; a programmatic text change does not.
    prompt.text = "set by code"
    compare(stocks.screenerDraft, "台股 散熱ai")
    // An outside draft change still reaches the field.
    stocks.screenerDraft = "外部"
    compare(prompt.text, "外部")

    // The draft survives the field being destroyed and created again.
    recreateForm()
    compare(field("screenerPrompt").text, "外部")
  }

  function test_5_promptLengthIsCappedWithoutRewritingText() {
    stocks.screenerDraft = "x".repeat(Model.MAX_SCREENER_PROMPT_LENGTH)
    recreateForm()
    var prompt = field("screenerPrompt")
    compare(prompt.maximumLength, Model.MAX_SCREENER_PROMPT_LENGTH)
    prompt.forceActiveFocus()
    tryVerify(function() { return prompt.activeFocus })
    prompt.cursorPosition = 5
    keyClick(Qt.Key_B)
    compare(prompt.text.length, Model.MAX_SCREENER_PROMPT_LENGTH)
    compare(stocks.screenerDraft.length, Model.MAX_SCREENER_PROMPT_LENGTH)
    compare(prompt.cursorPosition, 5)
  }

  function test_6_enterStartsAndEscapeReleases() {
    stocks.screenerDraft = "散熱"
    recreateForm()
    var prompt = field("screenerPrompt")
    prompt.forceActiveFocus()
    tryVerify(function() { return prompt.activeFocus })
    var started = stocks.started
    var released = stocks.released
    keyClick(Qt.Key_Return)
    compare(stocks.started, started + 1)
    compare(stocks.released, released + 1)

    var max = field("screenerMax")
    max.forceActiveFocus()
    tryVerify(function() { return max.activeFocus })
    verify(stocks.editing)
    keyClick(Qt.Key_Escape)
    compare(stocks.released, released + 2)
    compare(stocks.editing, false)
    compare(stocks.started, started + 1)
  }

  function test_7_previewNameFieldShowsDraftSetAfterItLoads() {
    stocks.screenerListDraft = ""
    previewState()
    tryVerify(function() { return fieldNames() === "screenerListName" })
    var name = field("screenerListName")
    compare(name.text, "")
    // Panel fills the draft from onPhaseChanged, which may run after the
    // preview Loader has created the field.
    stocks.screenerListDraft = "AI 散熱"
    compare(name.text, "AI 散熱")
    compare(name.maximumLength, Model.MAX_WATCHLIST_NAME_LENGTH)
    name.forceActiveFocus()
    tryVerify(function() { return name.activeFocus })
    name.cursorPosition = name.text.length
    keyClick(Qt.Key_X)
    compare(stocks.screenerListDraft, "AI 散熱x")
    job.phase = "running"
    previewState()
    tryVerify(function() { return fieldNames() === "screenerListName" })
    compare(field("screenerListName").text, "AI 散熱x")
  }

  function test_8_formCaptionUsesProviderName() {
    job.phase = "idle"
    stocks.view = "screener"
    stocks.opened = true
    stocks.screenerProviderName = "Claude"
    stocks.agentProviderNoteMessage = null
    tryVerify(function() { return fieldNames() === "screenerMax,screenerPrompt" })
    var list = texts()
    var found = 0
    for (var i = 0; i < list.length; i++) {
      var s = String(list[i].text)
      if (s.indexOf("Runs Claude in a private folder") !== -1) found++
    }
    compare(found, 1)
    stocks.screenerProviderName = "Codex"
    stocks.agentProviderNoteMessage = { kind: "agentUnavailable", args: ["Codex", "Claude"] }
    list = texts()
    found = 0
    var noted = 0
    for (var i = 0; i < list.length; i++) {
      var s = String(list[i].text)
      if (s.indexOf("Runs Codex in a private folder") !== -1) found++
      if (s.indexOf("Codex is not installed") !== -1) noted++
    }
    compare(found, 1)
    compare(noted, 1)
  }
}
