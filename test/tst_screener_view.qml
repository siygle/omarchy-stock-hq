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
    property var agentRunner: QtObject { property bool running: false }
    function showList() {}
    function startScreener() {}
    function releaseInput() {}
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
}
