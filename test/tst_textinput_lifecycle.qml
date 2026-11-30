import QtQuick
import QtQuick.Controls
import QtTest
import "../Model.js" as Model

// Same gates as Panel.qml / QuoteTable.qml. Counts live TextField objects,
// which is what subscribes to the clipboard, after the panel and page change.
TestCase {
  id: harness
  name: "TextInputLifecycle"
  when: windowShown
  visible: true
  width: 320
  height: 240

  property bool opened: false
  property string page: "list"
  property bool settingsOpen: false

  function fieldNames(item, out) {
    if (!item) return
    if (item.echoMode !== undefined && item.objectName)
      out.push(item.objectName)
    var kids = item.children
    for (var i = 0; i < kids.length; i++)
      fieldNames(kids[i], out)
  }

  function names() {
    var out = []
    fieldNames(host, out)
    out.sort()
    return out.join(",")
  }

  Item {
    id: host
    anchors.fill: parent

    Loader {
      active: Model.listPageLive(harness.opened, harness.page)
      sourceComponent: listPage
    }
    Loader {
      active: Model.detailPageLive(harness.opened, harness.page)
      sourceComponent: detailPage
    }
    Loader {
      active: Model.settingsPageLive(harness.opened, harness.page)
      sourceComponent: settingsPage
    }
    Loader {
      active: Model.screenerPageLive(harness.opened, harness.page)
      sourceComponent: screenerPage
    }
  }

  // Same shape as ScreenerView.qml: each field has its own Loader gated on
  // the page being live plus the job phase that shows it.
  property string screenerPhase: "idle"
  Component {
    id: screenerPage
    Item {
      readonly property bool live: Model.screenerPageLive(harness.opened, harness.page)
      readonly property bool form: harness.screenerPhase === "idle" || harness.screenerPhase === "failed"
      Loader { active: parent.live && parent.form; sourceComponent: Component { TextField { objectName: "screenerPrompt" } } }
      Loader { active: parent.live && parent.form; sourceComponent: Component { TextField { objectName: "screenerMax" } } }
      Loader { active: parent.live && harness.screenerPhase === "preview"; sourceComponent: Component { TextField { objectName: "screenerListName" } } }
    }
  }

  Component {
    id: listPage
    Item {
      TextField { objectName: "listName" }
      TextField { objectName: "addSymbols" }
    }
  }

  Component {
    id: settingsPage
    Item {
      Loader {
        active: Model.settingsFieldLive(harness.opened, harness.page, harness.settingsOpen)
        sourceComponent: refreshField
      }
    }
  }

  Component {
    id: refreshField
    TextField { objectName: "refreshMinutes" }
  }

  Component {
    id: detailPage
    Item {
      TextField { objectName: "agentPrompt" }
    }
  }

  function test_closedPanelHasNoTextFields() {
    opened = false
    page = "list"
    settingsOpen = true
    compare(names(), "")
  }

  function test_openListPageKeepsVisibleEditorsOnly() {
    opened = true
    page = "list"
    settingsOpen = false
    compare(names(), "addSymbols,listName")
  }

  function test_settingsFieldAppearsAndIsDestroyed() {
    opened = true
    page = "settings"
    settingsOpen = true
    compare(names(), "refreshMinutes")
    page = "list"
    compare(names(), "addSymbols,listName")
  }

  function test_detailPageDestroysListFields() {
    opened = true
    page = "list"
    settingsOpen = true
    compare(names(), "addSymbols,listName")
    page = "detail"
    compare(names(), "agentPrompt")
  }

  function test_screenerFieldsFollowPageAndPhase() {
    opened = true
    page = "screener"
    screenerPhase = "idle"
    compare(names(), "screenerMax,screenerPrompt")
    screenerPhase = "running"
    compare(names(), "")
    screenerPhase = "preview"
    compare(names(), "screenerListName")
    page = "list"
    compare(names(), "addSymbols,listName")
    page = "screener"
    opened = false
    compare(names(), "")
    screenerPhase = "idle"
  }

  function test_closingPanelDestroysTheActivePage() {
    opened = true
    page = "detail"
    compare(names(), "agentPrompt")
    opened = false
    compare(names(), "")
    page = "list"
    settingsOpen = true
    compare(names(), "")
  }
}
