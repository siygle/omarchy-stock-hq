import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Ui
import "Model.js" as Model

// "Watchlist from prompt" page, opened from `+ From prompt` on the quotes
// table. The job itself lives in Panel.qml (ScreenerJob), so this page can
// be closed and reopened while the agent works.
//
// Everything the agent wrote (list name, symbols, names, reasons, log
// lines) is untrusted and shown with Text.PlainText. Sources are not
// opened from here; they are kept in the saved sidecar / report.
// Text fields are created through Loaders gated on Model.screenerPageLive,
// so they do not exist while the page is not on screen.
Column {
  id: page

  property var stocks: null
  readonly property var job: stocks.screener
  readonly property bool fieldsLive: Model.screenerPageLive(stocks.opened, stocks.view)
  readonly property bool showForm: page.job.phase === "idle" || page.job.phase === "failed" || page.job.phase === "cancelled"
  readonly property bool showProgress: page.job.phase === "running" || page.job.phase === "reading" || page.job.phase === "saving"
  readonly property bool showPreview: page.job.phase === "verifying" || page.job.phase === "preview" || page.job.phase === "added"
  readonly property int notFoundCount: {
    var n = 0
    for (var i = 0; i < page.job.rows.length; i++) if (page.job.rows[i].yahooStatus === "not_found") n++
    return n
  }
  readonly property bool listsFull: stocks.watchlists.length >= Model.MAX_WATCHLISTS

  Component.onDestruction: if (stocks) stocks.editing = false

  // The three fields below keep their text in Panel drafts without a live
  // `text:` binding. A Bopomofo/Chewing IME holds the syllable as preedit;
  // a binding that writes `text` back (or a `text = slice` clamp) can reset the
  // input method, which leaves bare 注音符號 in the field. So: restore the
  // draft once when the field is created, copy it out only on user edits
  // once composition has committed, and never assign `text` mid-composition.
  // Length is capped by maximumLength, which Qt applies to the committed string.
  function syncDraft(field, key) {
    if (field.inputMethodComposing) return
    if (page.stocks[key] !== field.text) page.stocks[key] = field.text
  }
  function restoreDraft(field, key) {
    if (field.inputMethodComposing) return
    var draft = page.stocks[key]
    if (field.text !== draft) field.text = draft
  }

  spacing: Style.space(8)
  width: parent ? parent.width : implicitWidth

  component Caption: Text {
    textFormat: Text.PlainText
    color: page.stocks.mutedForeground
    font.family: page.stocks.fontFamily
    font.pixelSize: page.stocks.fonts.caption
  }

  Row {
    x: Style.space(8)
    width: parent.width - Style.space(16)
    spacing: Style.space(8)

    Chip {
      stocks: page.stocks
      text: "‹ List"
      onClicked: page.stocks.showList()
    }
    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: "Watchlist from prompt"
      textFormat: Text.PlainText
      color: page.stocks.textColor
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.subtitle
      font.bold: true
    }
  }

  // ---- Form: theme, max symbols, report toggle, start.
  Item {
    visible: page.showForm
    width: parent.width
    height: visible ? promptLoader.height : 0

    Loader {
      id: promptLoader
      x: Style.space(8)
      width: parent.width - Style.space(16)
      active: page.fieldsLive && page.showForm
      visible: active
      height: item ? item.implicitHeight : 0
      sourceComponent: promptField
    }
  }

  Flow {
    visible: page.showForm
    x: Style.space(8)
    width: parent.width - Style.space(16)
    spacing: Style.space(6)

    Caption { text: "Max symbols"; height: startChip.height; verticalAlignment: Text.AlignVCenter }
    Loader {
      id: maxLoader
      active: page.fieldsLive && page.showForm
      visible: active
      width: Style.space(72)
      height: item ? item.implicitHeight : 0
      sourceComponent: maxField
    }
    Caption {
      height: startChip.height
      verticalAlignment: Text.AlignVCenter
      text: "a cap, not a target (1–" + Model.SCREENER_HARD_LIMIT + ")"
    }
    Chip {
      stocks: page.stocks
      text: (page.stocks.screenerWantReport ? "☑" : "☐") + " Research report"
      selected: page.stocks.screenerWantReport
      onClicked: page.stocks.screenerWantReport = !page.stocks.screenerWantReport
    }
    Chip {
      id: startChip
      stocks: page.stocks
      text: "Start research"
      active: !page.stocks.agentRunner.running && Model.screenerPromptText(page.stocks.screenerDraft) !== ""
      onClicked: page.stocks.startScreener()
    }
  }

  Caption {
    visible: page.showForm
    x: Style.space(8)
    width: parent.width - Style.space(16)
    wrapMode: Text.Wrap
    text: "Runs " + (page.stocks.screenerProviderName || page.stocks.screenerCommand[0] || "Claude")
      + " in a private folder. It needs web search and permission to write files there. "
      + "Symbols Yahoo cannot find stay checked but are marked Not found; indices and crypto are left out."
      + (page.stocks.agentProviderNote ? " " + page.stocks.agentProviderNote : "")
  }

  // ---- Progress.
  Item {
    visible: page.showProgress || page.job.phase === "verifying"
    x: Style.space(8)
    width: parent.width - Style.space(16)
    height: visible ? Math.max(statusText.implicitHeight, cancelChip.height) : 0

    Text {
      id: statusText
      anchors.left: parent.left
      anchors.right: cancelChip.left
      anchors.rightMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      elide: Text.ElideRight
      color: page.stocks.textColor
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
      text: {
        var p = page.job.phase
        var what = p === "running" ? "Researching" : p === "reading" ? "Reading result" : p === "saving" ? "Saving" : "Checking symbols on Yahoo"
        return what + "… " + page.job.elapsed
      }
    }
    Chip {
      id: cancelChip
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: page.job.phase === "running" || page.job.phase === "verifying"
      stocks: page.stocks
      text: "Cancel"
      onClicked: page.job.cancel()
    }
  }

  Text {
    visible: page.job.prompt !== "" && !page.showForm
    x: Style.space(8)
    width: parent.width - Style.space(16)
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    maximumLineCount: 3
    elide: Text.ElideRight
    color: page.stocks.mutedForeground
    font.family: page.stocks.fontFamily
    font.pixelSize: page.stocks.fonts.caption
    text: "Theme: " + page.job.prompt + " · max " + page.job.limit + (page.job.wantReport ? " · with report" : "")
  }

  Text {
    visible: page.job.error !== ""
    x: Style.space(8)
    width: parent.width - Style.space(16)
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    color: page.job.phase === "cancelled" ? page.stocks.mutedForeground : page.stocks.urgentForeground
    font.family: page.stocks.fontFamily
    font.pixelSize: page.stocks.fonts.caption
    text: page.job.error
  }

  Text {
    visible: page.stocks.screenerMessage !== ""
    x: Style.space(8)
    width: parent.width - Style.space(16)
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    color: page.stocks.urgentForeground
    font.family: page.stocks.fontFamily
    font.pixelSize: page.stocks.fonts.caption
    text: page.stocks.screenerMessage
  }

  // Agent stdout, newest lines last. Plain text only.
  Flickable {
    id: logView
    visible: page.job.log.length > 0 && (page.showProgress || page.job.phase === "failed" || page.job.phase === "cancelled")
    x: Style.space(8)
    width: parent.width - Style.space(16)
    height: visible ? Math.min(logText.implicitHeight, Style.space(200)) : 0
    contentWidth: width
    contentHeight: logText.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    onContentHeightChanged: contentY = Math.max(0, contentHeight - height)

    Text {
      id: logText
      width: logView.width
      textFormat: Text.PlainText
      wrapMode: Text.Wrap
      text: page.job.log.join("\n")
      color: page.stocks.mutedForeground
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
    }
  }

  // ---- Preview: list name, actions, rows.
  Flow {
    visible: page.showPreview
    x: Style.space(8)
    width: parent.width - Style.space(16)
    spacing: Style.space(6)

    Caption { text: "List name"; height: addChip.height; verticalAlignment: Text.AlignVCenter }
    Loader {
      id: nameLoader
      active: page.fieldsLive && page.job.phase === "preview"
      visible: active
      width: Style.space(200)
      height: item ? item.implicitHeight : 0
      sourceComponent: nameField
    }
    Chip {
      id: addChip
      visible: page.job.phase === "preview"
      stocks: page.stocks
      text: "Add as list"
      active: page.job.checkedCount > 0 && !page.listsFull
      onClicked: page.stocks.addScreenerWatchlist()
    }
    Chip {
      visible: page.job.phase === "preview"
      stocks: page.stocks
      text: "All"
      onClicked: page.job.setAllChecked(true)
    }
    Chip {
      visible: page.job.phase === "preview"
      stocks: page.stocks
      text: "None"
      onClicked: page.job.setAllChecked(false)
    }
    Chip {
      visible: page.job.phase === "preview"
      stocks: page.stocks
      text: "Discard"
      onClicked: page.stocks.discardScreener()
    }
    Chip {
      visible: page.job.reportPath !== ""
      stocks: page.stocks
      text: "Open report ↗"
      onClicked: page.stocks.openScreenerReport()
    }
    Chip {
      visible: page.job.phase === "added"
      stocks: page.stocks
      text: "Done"
      onClicked: page.stocks.discardScreener()
    }
  }

  Caption {
    visible: page.showPreview
    x: Style.space(8)
    width: parent.width - Style.space(16)
    wrapMode: Text.Wrap
    text: {
      if (page.job.phase === "added") return "Added list “" + page.job.addedName + "” with " + page.job.checkedCount + " symbols. Reasons and sources: " + page.job.sidecarPath
      var parts = [page.job.rows.length + " symbols", page.job.checkedCount + " checked"]
      if (page.notFoundCount > 0) parts.push(page.notFoundCount + " not found on Yahoo")
      if (page.job.rows.length === 0) parts = ["The agent found nothing that fits"]
      var notes = Model.screenerWarningText(page.job.warnings)
      if (notes !== "") parts.push(notes)
      if (page.job.wantReport && page.job.reportPath === "" && page.job.reportNote !== "") parts.push("report " + page.job.reportNote)
      if (page.listsFull) parts.push("already " + Model.MAX_WATCHLISTS + " lists: delete one to add this")
      return parts.join(" · ")
    }
  }

  Flickable {
    id: rowsView
    visible: page.showPreview && page.job.phase !== "added"
    x: Style.space(8)
    width: parent.width - Style.space(16)
    height: visible ? Math.min(rowsColumn.implicitHeight, Math.max(Style.space(160), page.stocks.maxContentHeight - Style.space(220))) : 0
    contentWidth: width
    contentHeight: rowsColumn.implicitHeight
    clip: true
    interactive: contentHeight > height
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar { policy: rowsView.interactive ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }

    Column {
      id: rowsColumn
      width: rowsView.width - (rowsView.interactive ? Style.space(10) : 0)
      spacing: Style.space(4)

      Repeater {
        model: page.job.rows

        Column {
          id: row
          required property var modelData
          required property int index
          width: rowsColumn.width
          spacing: Style.space(1)

          Row {
            spacing: Style.space(6)
            Chip {
              stocks: page.stocks
              text: row.modelData.include ? "☑" : "☐"
              active: page.job.phase === "preview"
              onClicked: page.job.setChecked(row.index, !row.modelData.include)
            }
            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: row.modelData.symbol
              color: page.stocks.textColor
              font.family: page.stocks.fontFamily
              font.pixelSize: page.stocks.fonts.body
              font.bold: true
            }
            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: row.modelData.name
              color: page.stocks.textColor
              font.family: page.stocks.fontFamily
              font.pixelSize: page.stocks.fonts.bodySmall
              elide: Text.ElideRight
              width: Math.min(implicitWidth, rowsColumn.width - Style.space(420))
            }
            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: {
                var s = row.modelData.yahooStatus
                if (s === "ok") return "✓ Yahoo" + (row.modelData.yahooName !== "" ? " · " + row.modelData.yahooName : "")
                if (s === "not_found") return "Not found"
                if (s === "unsupported") return "Unsupported type" + (row.modelData.yahooName !== "" ? " · " + row.modelData.yahooName : "")
                if (s === "pending") return "checking…"
                return "Yahoo error"
              }
              color: row.modelData.yahooStatus === "not_found" || row.modelData.yahooStatus === "unsupported" ? page.stocks.urgentForeground : page.stocks.mutedForeground
              elide: Text.ElideRight
              width: Math.min(implicitWidth, Style.space(200))
              font.family: page.stocks.fontFamily
              font.pixelSize: page.stocks.fonts.caption
            }
            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: row.modelData.market + " · " + row.modelData.sources.length + (row.modelData.sources.length === 1 ? " source" : " sources")
              color: page.stocks.mutedForeground
              font.family: page.stocks.fontFamily
              font.pixelSize: page.stocks.fonts.caption
            }
          }

          Text {
            visible: row.modelData.reason !== ""
            x: Style.space(28)
            width: row.width - Style.space(28)
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            text: row.modelData.reason
            color: page.stocks.mutedForeground
            font.family: page.stocks.fontFamily
            font.pixelSize: page.stocks.fonts.caption
          }
        }
      }
    }
  }

  Item { width: 1; height: Style.space(2) }

  Component {
    id: promptField
    TextField {
      id: promptInput
      objectName: "screenerPrompt"
      width: promptLoader.width
      placeholderText: "Theme, e.g. 台股 AI 伺服器散熱供應鏈 ⏎"
      foreground: page.stocks.textColor
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.bodySmall
      verticalPadding: Style.spacing.controlPaddingY
      maximumLength: Model.MAX_SCREENER_PROMPT_LENGTH
      Component.onCompleted: page.restoreDraft(promptInput, "screenerDraft")
      onTextEdited: page.syncDraft(promptInput, "screenerDraft")
      onInputMethodComposingChanged: {
        page.stocks.editing = activeFocus || inputMethodComposing
        if (!inputMethodComposing) page.syncDraft(promptInput, "screenerDraft")
      }
      onActiveFocusChanged: page.stocks.editing = activeFocus || inputMethodComposing
      onAccepted: {
        if (inputMethodComposing) return
        page.syncDraft(promptInput, "screenerDraft")
        page.stocks.releaseInput()
        page.stocks.startScreener()
      }
      Keys.onEscapePressed: function(event) {
        if (inputMethodComposing) { event.accepted = false; return }
        page.stocks.releaseInput()
      }
      // Drafts changed from outside (preview list name, normalized max).
      Connections {
        target: page.stocks
        function onScreenerDraftChanged() { page.restoreDraft(promptInput, "screenerDraft") }
      }
    }
  }

  Component {
    id: maxField
    TextField {
      id: maxInput
      objectName: "screenerMax"
      width: maxLoader.width
      placeholderText: String(Model.SCREENER_DEFAULT_MAX_ITEMS)
      foreground: page.stocks.textColor
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
      verticalPadding: Style.space(2)
      maximumLength: 3
      Component.onCompleted: page.restoreDraft(maxInput, "screenerMaxDraft")
      onTextEdited: page.syncDraft(maxInput, "screenerMaxDraft")
      onInputMethodComposingChanged: {
        page.stocks.editing = activeFocus || inputMethodComposing
        if (!inputMethodComposing) page.syncDraft(maxInput, "screenerMaxDraft")
      }
      onActiveFocusChanged: page.stocks.editing = activeFocus || inputMethodComposing
      onAccepted: {
        if (inputMethodComposing) return
        page.syncDraft(maxInput, "screenerMaxDraft")
        page.stocks.releaseInput()
      }
      Keys.onEscapePressed: function(event) {
        if (inputMethodComposing) { event.accepted = false; return }
        page.stocks.releaseInput()
      }
      // Drafts changed from outside (preview list name, normalized max).
      Connections {
        target: page.stocks
        function onScreenerMaxDraftChanged() { page.restoreDraft(maxInput, "screenerMaxDraft") }
      }
    }
  }

  Component {
    id: nameField
    TextField {
      id: nameInput
      objectName: "screenerListName"
      width: nameLoader.width
      placeholderText: "List name"
      foreground: page.stocks.textColor
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
      verticalPadding: Style.space(2)
      maximumLength: Model.MAX_WATCHLIST_NAME_LENGTH
      Component.onCompleted: page.restoreDraft(nameInput, "screenerListDraft")
      onTextEdited: page.syncDraft(nameInput, "screenerListDraft")
      onInputMethodComposingChanged: {
        page.stocks.editing = activeFocus || inputMethodComposing
        if (!inputMethodComposing) page.syncDraft(nameInput, "screenerListDraft")
      }
      onActiveFocusChanged: page.stocks.editing = activeFocus || inputMethodComposing
      onAccepted: {
        if (inputMethodComposing) return
        page.syncDraft(nameInput, "screenerListDraft")
        page.stocks.releaseInput()
      }
      Keys.onEscapePressed: function(event) {
        if (inputMethodComposing) { event.accepted = false; return }
        page.stocks.releaseInput()
      }
      // Drafts changed from outside (preview list name, normalized max).
      Connections {
        target: page.stocks
        function onScreenerListDraftChanged() { page.restoreDraft(nameInput, "screenerListDraft") }
      }
    }
  }
}
