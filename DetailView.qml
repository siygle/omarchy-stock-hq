import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Level 2: one symbol with the range chart (SMA20 and support/resistance
// overlays), technical notes, full stats and the local agent (preset or
// custom prompt, run in the background, answer rendered here).
Column {
  id: detail

  property var stocks: null

  spacing: Style.space(8)

  readonly property var quote: stocks.detailQuote
  readonly property bool valid: Model.isValid(quote)
  readonly property var series: valid ? stocks.seriesFor(quote) : []
  readonly property var bounds: Model.seriesBounds(series)
  readonly property var analysis: stocks.analysisFor(quote, series)
  readonly property var sma20Series: Model.smaSeries(series, 20)
  readonly property real statLabelWidth: Style.space(92)
  readonly property real statValueWidth: (width - Style.space(16)) / 2 - statLabelWidth

  readonly property var runner: stocks.agentRunner
  readonly property var result: quote ? runner.resultFor(quote.symbol) : null
  readonly property bool runningHere: runner.running && quote !== null && runner.runningSymbol === quote.symbol
  readonly property bool busyElsewhere: runner.running && !runningHere

  // UI text through the panel's reactive catalog lookup (stocks.tr reads the
  // language epoch, so bindings re-run on a language switch). A bare stocks
  // object, as in the offscreen tests, falls back to the English text.
  function t(key, fallback, args) {
    return detail.stocks && typeof detail.stocks.tr === "function" ? detail.stocks.tr(key, fallback, args) : Model.formatArgs(fallback, args || [])
  }
  function tn(key, count, one, other, args) {
    return detail.t(Model.pluralKey(key, count), Number(count) === 1 ? one : other, args)
  }
  function tm(message) {
    return Model.formatMessage(message, function(k, f) { return detail.t(k, f) })
  }
  function tx(text) {
    return Model.localizeText(text, function(k, f) { return detail.t(k, f) })
  }
  function nameText(quote) {
    if (detail.stocks && typeof detail.stocks.displayName === "function") return detail.stocks.displayName(quote)
    return quote && quote.name ? quote.name : ""
  }
  function dateText(date, kind) {
    if (!date) return ""
    if (detail.stocks && typeof detail.stocks.formatDate === "function") return detail.stocks.formatDate(date, kind)
    return Qt.formatDateTime(date, Model.dateFormat(kind, "en"))
  }

  function statusText() {
    if (busyElsewhere) return t("detail.busyWith", "Agent busy with %1", [runner.runningSymbol])
    if (runner.blocked) return t("detail.busyScreener", "Agent busy generating a watchlist from a prompt")
    var r = result
    if (!r) return t("detail.pickPrompt", "Pick a prompt to analyse %1 with the local agent", [quote ? quote.symbol : ""])
    // Built-in names show translated; anything else is file data, reduced to
    // plain characters before it reaches the status line.
    var name = Model.agentPresetLabel(r.prompt || "Analysis", function(k, f) { return detail.t(k, f) })
    var when = r.at ? dateText(new Date(r.at), "dayMonthTime") : ""
    if (r.status === "running") return t("detail.running", "Running %1… %2", [name, runner.elapsedFor(quote.symbol)])
    if (r.status === "error") return t("detail.failed", "%1 failed (exit %2)", [name, r.exitCode])
    if (r.status === "timeout") return t("detail.timedOut", "%1 timed out", [name])
    if (r.truncated) return t("detail.truncated", "%1 · %2 · answer too long, cut short", [name, when])
    if (r.status === "cancelled") return t("detail.cancelled", "%1 cancelled", [name])
    if (r.status === "saved") return t("detail.saved", "%1 · saved %2", [name, when])
    return name + " · " + when
  }

  // ---- Top bar: back, range chips.
  Item {
    width: parent.width
    height: backChip.height

    Chip {
      id: backChip
      anchors.left: parent.left
      anchors.leftMargin: Style.space(4)
      stocks: detail.stocks
      text: detail.t("detail.back", "‹ All")
      onClicked: detail.stocks.showList()
    }

    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: Style.space(4)

      Repeater {
        model: Model.CHART_RANGES

        Chip {
          required property string modelData
          stocks: detail.stocks
          text: detail.stocks.rangeLabel(modelData)
          selected: modelData === detail.stocks.activeRange
          onClicked: detail.stocks.selectRange(modelData)
        }
      }
    }

    Text {
      anchors.right: parent.right
      anchors.rightMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      text: detail.stocks.lastUpdated ? detail.t("list.updated", "Updated %1", [detail.dateText(detail.stocks.lastUpdated, "time")]) : ""
      color: detail.stocks.mutedForeground
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.caption
    }
  }

  PanelSeparator { foreground: detail.stocks.textColor }

  // ---- Name and price.
  Item {
    width: parent.width
    height: Math.max(nameColumn.implicitHeight, priceColumn.implicitHeight)

    Column {
      id: nameColumn
      anchors.left: parent.left
      anchors.leftMargin: Style.space(8)
      anchors.right: priceColumn.left
      anchors.rightMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)

      Text {
        width: parent.width
        textFormat: Text.PlainText
        text: detail.quote ? (detail.nameText(detail.quote) || detail.quote.symbol) : ""
        elide: Text.ElideRight
        color: detail.stocks.textColor
        font.family: detail.stocks.fontFamily
        font.pixelSize: detail.stocks.fonts.subtitle
        font.bold: true
      }
      Text {
        width: parent.width
        textFormat: Text.PlainText
        text: detail.quote
          ? [detail.quote.symbol, detail.quote.exchange, detail.stocks.currencyLabel(detail.quote)].filter(function(p) { return !!p }).join(" · ")
          : ""
        elide: Text.ElideRight
        color: detail.stocks.mutedForeground
        font.family: detail.stocks.fontFamily
        font.pixelSize: detail.stocks.fonts.caption
      }
    }

    Column {
      id: priceColumn
      anchors.right: parent.right
      anchors.rightMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      spacing: 0

      Text {
        anchors.right: parent.right
        text: detail.quote ? Model.formatPrice(detail.quote.price) : ""
        color: detail.stocks.textColor
        font.family: detail.stocks.fontFamily
        font.pixelSize: detail.stocks.fonts.display
        font.bold: true
      }
      Text {
        anchors.right: parent.right
        text: detail.quote ? Model.formatChange(detail.quote) : ""
        color: detail.stocks.trendColor(detail.quote)
        font.family: detail.stocks.fontFamily
        font.pixelSize: detail.stocks.fonts.body
      }
    }
  }

  // ---- Chart.
  Item {
    width: parent.width
    height: Style.space(180)

    SeriesCanvas {
      anchors.fill: parent
      anchors.leftMargin: Style.space(8)
      anchors.rightMargin: Style.space(8)
      series: detail.series
      lineColor: detail.stocks.directionColor(detail.series)
      lineWidth: 1.75
      pad: 4
      fill: true
      referenceValue: detail.stocks.activeRange === "1d" && detail.quote ? detail.quote.prevClose : null
      overlaySeries: detail.sma20Series
      overlayColor: detail.stocks.mutedForeground
      supportValue: detail.analysis.support
      resistanceValue: detail.analysis.resistance
      supportColor: detail.stocks.upColor
      resistanceColor: detail.stocks.downColor
    }

    Text {
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.rightMargin: Style.space(10)
      text: detail.bounds ? Model.formatPrice(detail.bounds.max) : ""
      color: detail.stocks.mutedForeground
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.caption
    }
    Text {
      anchors.bottom: parent.bottom
      anchors.right: parent.right
      anchors.rightMargin: Style.space(10)
      text: detail.bounds ? Model.formatPrice(detail.bounds.min) : ""
      color: detail.stocks.mutedForeground
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.caption
    }
    Text {
      anchors.centerIn: parent
      visible: detail.series.length < 2
      text: detail.stocks.chartLoading ? detail.t("detail.loadingChart", "Loading chart…") : detail.t("detail.noChart", "No chart data")
      color: detail.stocks.mutedForeground
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.bodySmall
      font.italic: true
    }
  }

  Item {
    width: parent.width
    height: firstStamp.implicitHeight
    visible: detail.series.length >= 2

    Text {
      id: firstStamp
      anchors.left: parent.left
      anchors.leftMargin: Style.space(10)
      text: detail.series.length ? detail.stocks.formatStamp(detail.series[0].t, detail.stocks.activeRange) : ""
      color: detail.stocks.mutedForeground
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.caption
    }
    Text {
      anchors.right: parent.right
      anchors.rightMargin: Style.space(10)
      text: detail.series.length ? detail.stocks.formatStamp(detail.series[detail.series.length - 1].t, detail.stocks.activeRange) : ""
      color: detail.stocks.mutedForeground
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.caption
    }
  }

  // ---- Technical notes (SMA20 / SMA50 / RSI14 / levels / volume).
  Column {
    width: parent.width
    spacing: Style.space(3)

    Text {
      leftPadding: Style.space(8)
      text: detail.t("detail.technical", "Technical analysis")
      color: detail.stocks.textColor
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.body
      font.bold: true
    }

    Repeater {
      model: detail.analysis.messages || detail.analysis.lines

      Text {
        required property var modelData
        width: parent.width
        leftPadding: Style.space(8)
        rightPadding: Style.space(8)
        text: "• " + detail.tm(modelData)
        wrapMode: Text.WordWrap
        color: detail.stocks.mutedForeground
        font.family: detail.stocks.fontFamily
        font.pixelSize: detail.stocks.fonts.caption
      }
    }

    Text {
      visible: detail.sma20Series.length >= 2
      leftPadding: Style.space(8)
      text: detail.t("detail.legend", "Dotted line: SMA20 · green/red dashed: recent support/resistance")
      color: detail.stocks.mutedForeground
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.caption
      font.italic: true
    }
  }

  // ---- Stats.
  Grid {
    id: stats
    anchors.left: parent.left
    anchors.leftMargin: Style.space(8)
    columns: 4
    columnSpacing: 0
    rowSpacing: Style.space(4)

    readonly property var entries: {
      var q = detail.quote
      if (!q) return []
      var w52 = Model.rangePosition(q.price, q.week52Low, q.week52High)
      var dayRange = Model.dayRangePct(q)
      return [
        [detail.t("detail.stat.prevClose", "Prev close"), Model.formatPrice(q.prevClose)],
        [detail.t("detail.stat.open", "Open"), Model.formatPrice(q.open)],
        [detail.t("detail.stat.dayRange", "Day range"), q.dayLow !== null && q.dayHigh !== null ? Model.formatPrice(q.dayLow) + " – " + Model.formatPrice(q.dayHigh) : ""],
        [detail.t("detail.stat.week52Range", "52w range"), q.week52Low !== null && q.week52High !== null ? Model.formatPrice(q.week52Low) + " – " + Model.formatPrice(q.week52High) : ""],
        [detail.t("detail.stat.gap", "Gap"), Model.formatSignedPct(Model.gapPct(q))],
        [detail.t("detail.stat.daySpan", "Day span"), dayRange !== null ? dayRange.toFixed(2) + "%" : ""],
        [detail.t("detail.stat.offHigh", "Off 52w high"), Model.formatSignedPct(Model.offHighPct(q))],
        [detail.t("detail.stat.week52Pos", "52w position"), w52 !== null ? Math.round(w52 * 100) + "%" : ""],
        [detail.t("detail.stat.volume", "Volume"), Model.formatVolume(q.volume)],
        [detail.t("detail.stat.lastTrade", "Last trade"), q.marketTime !== null ? detail.dateText(new Date(q.marketTime * 1000), "weekdayTime") : ""]
      ]
    }

    Repeater {
      model: stats.entries.length * 2

      Text {
        required property int index
        readonly property bool isLabel: index % 2 === 0
        readonly property var entry: stats.entries[Math.floor(index / 2)]
        width: isLabel ? detail.statLabelWidth : detail.statValueWidth
        text: entry ? (isLabel ? entry[0] : (entry[1] || "—")) : ""
        elide: Text.ElideRight
        color: isLabel ? detail.stocks.mutedForeground : detail.stocks.textColor
        font.family: detail.stocks.fontFamily
        font.pixelSize: isLabel ? detail.stocks.fonts.caption : detail.stocks.fonts.bodySmall
      }
    }
  }

  Row {
    spacing: Style.space(12)

    Text {
      leftPadding: Style.space(8)
      text: detail.t("detail.openYahoo", "Open on Yahoo Finance ↗")
      color: linkMouse.containsMouse ? detail.stocks.textColor : detail.stocks.mutedForeground
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.caption
      font.underline: linkMouse.containsMouse

      MouseArea {
        id: linkMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: if (detail.quote) detail.stocks.openQuotePage(detail.quote.symbol)
      }
    }

    Text {
      // Only shown when stock-hq-app is installed and openInApp is on; otherwise the plugin stays standalone.
      visible: detail.stocks.appAvailable
      text: detail.t("detail.openApp", "Open in app ↗  (o)")
      color: appMouse.containsMouse ? detail.stocks.textColor : detail.stocks.mutedForeground
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.caption
      font.underline: appMouse.containsMouse

      MouseArea {
        id: appMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: detail.stocks.appAvailable
        cursorShape: Qt.PointingHandCursor
        onClicked: if (detail.quote) detail.stocks.openInApp(detail.quote.symbol)
      }
    }
  }

  PanelSeparator { foreground: detail.stocks.textColor }

  // ---- Agent: presets, custom prompt, status, rendered answer.
  Flow {
    x: Style.space(8)
    width: parent.width - Style.space(16)
    spacing: Style.space(4)

    Text {
      rightPadding: Style.space(6)
      text: detail.t("detail.agent", "Agent")
      color: detail.stocks.textColor
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.body
      font.bold: true
    }

    Repeater {
      model: detail.stocks.agentPrompts

      Chip {
        required property var modelData
        stocks: detail.stocks
        text: Model.agentPresetLabel(modelData.name, function(k, f) { return detail.t(k, f) })
        active: !detail.runner.running && !detail.runner.blocked
        selected: detail.result !== null && detail.result.prompt === modelData.name
        onClicked: detail.stocks.runAgent(modelData.name, modelData.prompt)
      }
    }
  }

  Item {
    width: parent.width
    height: promptField.implicitHeight

    TextField {
      id: promptField
      anchors.left: parent.left
      anchors.leftMargin: Style.space(8)
      anchors.right: parent.right
      anchors.rightMargin: Style.space(8)
      enabled: !detail.runner.running && !detail.runner.blocked
      placeholderText: detail.t("detail.promptPlaceholder", "Custom prompt — {symbol} {name} {price} {changePct} {quote} … ⏎ to run")
      foreground: detail.stocks.textColor
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.bodySmall
      verticalPadding: Style.spacing.controlPaddingY
      onActiveFocusChanged: detail.stocks.editing = activeFocus
      onAccepted: {
        if (text.replace(/\s+/g, "") === "") return
        detail.stocks.runAgent("Custom", text)
        detail.stocks.releaseInput()
      }
      Keys.onEscapePressed: detail.stocks.releaseInput()
    }
  }

  Item {
    width: parent.width
    height: Math.max(statusLine.implicitHeight, statusActions.height)

    Text {
      id: statusLine
      anchors.left: parent.left
      anchors.leftMargin: Style.space(8)
      anchors.right: statusActions.left
      anchors.rightMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      // statusText() carries the cached prompt name, which is file data.
      textFormat: Text.PlainText
      text: detail.statusText()
      elide: Text.ElideRight
      color: detail.result && detail.result.status === "error" ? detail.stocks.urgentForeground : detail.stocks.mutedForeground
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.caption
    }

    Row {
      id: statusActions
      anchors.right: parent.right
      anchors.rightMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(4)

      Chip {
        visible: detail.runningHere
        stocks: detail.stocks
        text: detail.t("common.cancel", "Cancel")
        onClicked: detail.runner.cancel()
      }
      Chip {
        visible: detail.result !== null && (detail.result.status === "done" || detail.result.status === "saved")
        stocks: detail.stocks
        text: detail.t("detail.openFile", "Open file ↗")
        onClicked: detail.stocks.openAgentFile(detail.quote.symbol)
      }
    }
  }

  Flickable {
    id: answer
    x: Style.space(8)
    width: parent.width - Style.space(16)
    height: Math.min(answerText.implicitHeight, Style.space(280))
    visible: detail.result !== null && String(detail.result.output || "") !== ""
    contentWidth: width
    contentHeight: answerText.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Text {
      id: answerText
      width: answer.width
      // Untrusted agent output: images and raw HTML are neutralized first so
      // laying the answer out never fetches a remote resource.
      text: detail.result ? Model.agentMarkdown(detail.result.output) : ""
      textFormat: Text.MarkdownText
      wrapMode: Text.Wrap
      color: detail.stocks.textColor
      linkColor: Commons.Color.accent
      font.family: detail.stocks.fontFamily
      font.pixelSize: detail.stocks.fonts.bodySmall
      onLinkActivated: function(link) {
        var url = Model.agentLinkUrl(link)
        if (url !== "" && detail.stocks.bar && typeof detail.stocks.bar.run === "function")
          detail.stocks.bar.run("xdg-open " + Model.shellQuote(url))
      }
    }
  }

  // Keep the newest streamed lines in view while a run is in progress.
  Connections {
    target: answerText
    function onImplicitHeightChanged() {
      if (detail.runningHere) answer.contentY = Math.max(0, answerText.implicitHeight - answer.height)
    }
  }

  Item { width: 1; height: Style.space(2) }
}
