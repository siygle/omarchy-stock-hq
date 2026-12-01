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

  // UI text through the panel's reactive catalog lookup (stocks.tr reads the
  // language epoch, so bindings re-run on a language switch). A bare stocks
  // object, as in the offscreen tests, falls back to the English text.
  function t(key, fallback, args) {
    return page.stocks && typeof page.stocks.tr === "function" ? page.stocks.tr(key, fallback, args) : Model.formatArgs(fallback, args || [])
  }
  function tn(key, count, one, other, args) {
    return page.t(Model.pluralKey(key, count), Number(count) === 1 ? one : other, args)
  }
  function tm(message) {
    return Model.formatMessage(message, function(k, f) { return page.t(k, f) })
  }
  function tx(text) {
    return Model.localizeText(text, function(k, f) { return page.t(k, f) })
  }
  function dateText(date, kind) {
    if (!date) return ""
    if (page.stocks && typeof page.stocks.formatDate === "function") return page.stocks.formatDate(date, kind)
    return Qt.formatDateTime(date, Model.dateFormat(kind, "en"))
  }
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
      text: page.t("common.backToList", "‹ List")
      onClicked: page.stocks.showList()
    }
    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: page.t("screener.title", "Watchlist from prompt")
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

    Caption { text: page.t("screener.maxSymbols", "Max symbols"); height: startChip.height; verticalAlignment: Text.AlignVCenter }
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
      text: page.t("screener.capHint", "a cap, not a target (1–%1)", [Model.SCREENER_HARD_LIMIT])
    }
    Chip {
      stocks: page.stocks
      text: (page.stocks.screenerWantReport ? "☑" : "☐") + " " + page.t("screener.report", "Research report")
      selected: page.stocks.screenerWantReport
      onClicked: page.stocks.screenerWantReport = !page.stocks.screenerWantReport
    }
    Chip {
      id: startChip
      stocks: page.stocks
      text: page.t("screener.start", "Start research")
      active: !page.stocks.agentRunner.running && Model.screenerPromptText(page.stocks.screenerDraft) !== ""
      onClicked: page.stocks.startScreener()
    }
  }

  Caption {
    visible: page.showForm
    x: Style.space(8)
    width: parent.width - Style.space(16)
    wrapMode: Text.Wrap
    readonly property string providerNote: Model.formatSettingsMessage(page.stocks.agentProviderNoteMessage, function(k, f) { return page.t(k, f) })
    text: page.t("screener.runs", "Runs %1 in a private folder. It needs web search and permission to write files there. Symbols Yahoo cannot find stay checked but are marked Not found; indices and crypto are left out.",
        [page.stocks.screenerProviderName || page.stocks.screenerCommand[0] || "Claude"])
      + (providerNote ? " " + providerNote : "")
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
        if (p === "running") return page.t("screener.researching", "Researching… %1", [page.job.elapsed])
        if (p === "reading") return page.t("screener.reading", "Reading result… %1", [page.job.elapsed])
        if (p === "saving") return page.t("screener.saving", "Saving… %1", [page.job.elapsed])
        return page.t("screener.verifying", "Checking symbols on Yahoo… %1", [page.job.elapsed])
      }
    }
    Chip {
      id: cancelChip
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      visible: page.job.phase === "running" || page.job.phase === "verifying"
      stocks: page.stocks
      text: page.t("common.cancel", "Cancel")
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
    text: page.t("screener.themeLine", "Theme: %1 · max %2", [page.job.prompt, page.job.limit]) + (page.job.wantReport ? " · " + page.t("screener.withReport", "with report") : "")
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
    text: page.tx(page.job.error)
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
    text: page.tx(page.stocks.screenerMessage)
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

    Caption { text: page.t("screener.listName", "List name"); height: addChip.height; verticalAlignment: Text.AlignVCenter }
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
      text: page.t("screener.addAsList", "Add as list")
      active: page.job.checkedCount > 0 && !page.listsFull
      onClicked: page.stocks.addScreenerWatchlist()
    }
    Chip {
      visible: page.job.phase === "preview"
      stocks: page.stocks
      text: page.t("screener.all", "All")
      onClicked: page.job.setAllChecked(true)
    }
    Chip {
      visible: page.job.phase === "preview"
      stocks: page.stocks
      text: page.t("screener.none", "None")
      onClicked: page.job.setAllChecked(false)
    }
    Chip {
      visible: page.job.phase === "preview"
      stocks: page.stocks
      text: page.t("screener.discard", "Discard")
      onClicked: page.stocks.discardScreener()
    }
    Chip {
      visible: page.job.reportPath !== ""
      stocks: page.stocks
      text: page.t("screener.openReport", "Open report ↗")
      onClicked: page.stocks.openScreenerReport()
    }
    Chip {
      visible: page.job.phase === "added"
      stocks: page.stocks
      text: page.t("screener.done", "Done")
      onClicked: page.stocks.discardScreener()
    }
  }

  Caption {
    visible: page.showPreview
    x: Style.space(8)
    width: parent.width - Style.space(16)
    wrapMode: Text.Wrap
    text: {
      if (page.job.phase === "added")
        return page.tn("screener.added", page.job.checkedCount,
          "Added list “%1” with %2 symbol. Reasons and sources: %3",
          "Added list “%1” with %2 symbols. Reasons and sources: %3",
          [page.job.addedName, page.job.checkedCount, page.job.sidecarPath])
      var parts = [page.tn("screener.symbols", page.job.rows.length, "%1 symbol", "%1 symbols", [page.job.rows.length]),
        page.t("screener.checked", "%1 checked", [page.job.checkedCount])]
      if (page.notFoundCount > 0) parts.push(page.t("screener.notFound", "%1 not found on Yahoo", [page.notFoundCount]))
      if (page.job.rows.length === 0) parts = [page.t("screener.nothing", "The agent found nothing that fits")]
      var warnings = Model.screenerWarningMessages(page.job.warnings)
      for (var i = 0; i < warnings.length; i++) parts.push(page.tm(warnings[i]))
      if (page.job.wantReport && page.job.reportPath === "" && page.job.reportNote !== "") parts.push(page.t("screener.reportNote", "report %1", [page.job.reportNote]))
      if (page.listsFull) parts.push(page.t("screener.listsFullNote", "already %1 lists: delete one to add this", [Model.MAX_WATCHLISTS]))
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
              width: Math.max(0, Math.min(implicitWidth, rowsColumn.width - Style.space(420)))
            }
            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: {
                var s = row.modelData.yahooStatus
                if (s === "ok") return "✓ Yahoo" + (row.modelData.yahooName !== "" ? " · " + row.modelData.yahooName : "")
                if (s === "not_found") return page.t("screener.rowNotFound", "Not found")
                if (s === "unsupported") return page.t("screener.rowUnsupported", "Unsupported type") + (row.modelData.yahooName !== "" ? " · " + row.modelData.yahooName : "")
                if (s === "pending") return page.t("screener.rowChecking", "checking…")
                return page.t("screener.rowYahooError", "Yahoo error")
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
              text: row.modelData.market + " · " + page.tn("screener.sources", row.modelData.sources.length, "%1 source", "%1 sources", [row.modelData.sources.length])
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
      placeholderText: page.t("screener.themePlaceholder", "Theme, e.g. 台股 AI 伺服器散熱供應鏈 ⏎")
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
      placeholderText: page.t("screener.listName", "List name")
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
