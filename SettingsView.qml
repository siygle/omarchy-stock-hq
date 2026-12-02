import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons
import qs.Ui
import "Model.js" as Model

// Compact appearance page opened from the gear. Text fields exist only while
// this page is loaded (the panel Loader gates that).
Column {
  id: page

  property var stocks: null

  // Reuse Panel.qml's shared Strings instance via stocks.tr() so opening
  // Settings never spawns duplicate FileView watchers or flashes English.
  function t(key, fallback, args) {
    return page.stocks && typeof page.stocks.tr === "function" ? page.stocks.tr(key, fallback, args) : Model.formatArgs(fallback, args || [])
  }

  // The page Loader destroys this item when the panel closes or another page
  // is shown. Clear the keyboard grab here; Quickshell 0.3.1's Loader has no
  // unloaded signal.
  Component.onDestruction: if (stocks) stocks.editing = false

  spacing: Style.space(8)
  width: parent ? parent.width : implicitWidth

  Row {
    x: Style.space(8)
    width: parent.width - Style.space(16)
    spacing: Style.space(8)

    Chip {
      stocks: page.stocks
      text: page.t("settings.back", "‹ List")
      onClicked: page.stocks.showList()
    }
    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: page.t("settings.title", "Settings")
      textFormat: Text.PlainText
      color: page.stocks.textColor
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.subtitle
      font.bold: true
    }
  }

  Flow {
    x: Style.space(8)
    width: parent.width - Style.space(16)
    spacing: Style.space(4)

    Text {
      text: page.t("settings.language", "Language")
      textFormat: Text.PlainText
      color: page.stocks.mutedForeground
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
    }

    Repeater {
      model: Model.UI_LANGUAGE_CHIPS

      Chip {
        required property var modelData
        stocks: page.stocks
        text: page.t(modelData.labelKey, modelData.id)
        fontSize: page.stocks.fonts.caption
        selected: page.stocks.uiLanguageSetting === modelData.id
        onClicked: page.stocks.selectUiLanguage(modelData.id)
      }
    }
  }

  Flow {
    x: Style.space(8)
    width: parent.width - Style.space(16)
    spacing: Style.space(6)

    Text {
      text: page.t("settings.theme", "Theme")
      textFormat: Text.PlainText
      color: page.stocks.mutedForeground
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
    }
    Rectangle {
      width: page.stocks.fonts.body + 6
      height: page.stocks.fonts.body + 6
      radius: 3
      color: page.stocks.surfaceColor
      border.color: page.stocks.textColor
      border.width: 1
      visible: page.stocks.hasTheme
    }
    Rectangle {
      width: page.stocks.fonts.body + 6
      height: page.stocks.fonts.body + 6
      radius: 3
      color: page.stocks.upColor
      visible: page.stocks.hasTheme
    }
    Rectangle {
      width: page.stocks.fonts.body + 6
      height: page.stocks.fonts.body + 6
      radius: 3
      color: page.stocks.downColor
      visible: page.stocks.hasTheme
    }
    Text {
      text: Model.formatSettingsMessage(page.stocks.themeStatusState, page.t)
      textFormat: Text.PlainText
      color: page.stocks.textColor
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
      elide: Text.ElideRight
      width: Math.max(0, Math.min(implicitWidth, page.width - Style.space(160)))
    }
  }

  Flow {
    x: Style.space(8)
    width: parent.width - Style.space(16)
    spacing: Style.space(4)

    Text {
      text: page.t("settings.font", "Font")
      textFormat: Text.PlainText
      color: page.stocks.mutedForeground
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
    }

    Repeater {
      model: Model.FONT_FAMILY_PRESETS

      Chip {
        required property var modelData
        stocks: page.stocks
        text: page.t(modelData.labelKey, modelData.label)
        fontSize: page.stocks.fonts.caption
        selected: !page.stocks.customFontOpen && page.stocks.fontFamilySetting === modelData.id
        onClicked: page.stocks.selectFontFamily(modelData.id)
      }
    }

    Chip {
      stocks: page.stocks
      text: page.t("settings.custom", "Custom")
      fontSize: page.stocks.fonts.caption
      selected: page.stocks.customFontOpen
      onClicked: page.stocks.selectFontFamily("custom")
    }

    Loader {
      id: customFontLoader
      active: Model.customFontFieldLive(page.stocks.opened, page.stocks.view, page.stocks.customFontOpen)
      visible: active
      width: active ? Style.space(180) : 0
      height: item ? item.implicitHeight : 0
      sourceComponent: customFontField
    }
  }

  Flow {
    x: Style.space(8)
    width: parent.width - Style.space(16)
    spacing: Style.space(4)

    Text {
      height: sizeMinus.height
      verticalAlignment: Text.AlignVCenter
      text: page.t("settings.size", "Size")
      textFormat: Text.PlainText
      color: page.stocks.mutedForeground
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
    }

    Chip {
      id: sizeMinus
      stocks: page.stocks
      text: "−"
      fontSize: page.stocks.fonts.caption
      active: page.stocks.fontSize > Model.FONT_SIZE_MIN
      onClicked: page.stocks.stepFontSize(-1)
    }

    Text {
      height: sizeMinus.height
      verticalAlignment: Text.AlignVCenter
      leftPadding: Style.space(4)
      rightPadding: Style.space(4)
      text: page.stocks.fontSize + " px"
      textFormat: Text.PlainText
      color: page.stocks.textColor
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.body
      font.bold: true
    }

    Chip {
      id: sizePlus
      stocks: page.stocks
      text: "+"
      fontSize: page.stocks.fonts.caption
      active: page.stocks.fontSize < Model.FONT_SIZE_MAX
      onClicked: page.stocks.stepFontSize(1)
    }

    Chip {
      id: sizeReset
      stocks: page.stocks
      text: page.t("settings.reset", "Reset")
      fontSize: page.stocks.fonts.caption
      active: page.stocks.fontSize !== Model.FONT_SIZE_DEFAULT
      onClicked: page.stocks.selectFontSize(Model.FONT_SIZE_DEFAULT)
    }
  }

  Flow {
    x: Style.space(8)
    width: parent.width - Style.space(16)
    spacing: Style.space(4)

    Text {
      text: page.t("settings.agent", "Agent")
      textFormat: Text.PlainText
      color: page.stocks.mutedForeground
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
    }

    Repeater {
      model: page.stocks.agentProviderChips

      Chip {
        required property var modelData
        stocks: page.stocks
        text: modelData.label
        fontSize: page.stocks.fonts.caption
        selected: page.stocks.resolvedAgentProvider === modelData.id
        active: !modelData.unavailable
        onClicked: page.stocks.selectAgentProvider(modelData.id)
      }
    }

    Chip {
      stocks: page.stocks
      text: page.t("settings.custom", "Custom")
      fontSize: page.stocks.fonts.caption
      selected: page.stocks.resolvedAgentProvider === "custom"
      onClicked: page.stocks.selectAgentProvider("custom")
    }
  }

  Text {
    visible: {
      return Model.formatSettingsMessage(page.stocks.systemDefaultAgentMessage, page.t) !== ""
        || Model.formatSettingsMessage(page.stocks.agentProviderNoteMessage, page.t) !== ""
    }
    x: Style.space(8)
    width: parent.width - Style.space(16)
    wrapMode: Text.Wrap
    textFormat: Text.PlainText
    text: {
      var lines = []
      var caption = Model.formatSettingsMessage(page.stocks.systemDefaultAgentMessage, page.t)
      var note = Model.formatSettingsMessage(page.stocks.agentProviderNoteMessage, page.t)
      if (caption !== "") lines.push(caption)
      if (note !== "") lines.push(note)
      return lines.join("\n")
    }
    color: page.stocks.mutedForeground
    font.family: page.stocks.fontFamily
    font.pixelSize: page.stocks.fonts.caption
  }

  Row {
    x: Style.space(8)
    width: parent.width - Style.space(16)
    spacing: Style.space(6)

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: page.t("settings.refreshEvery", "Refresh every")
      textFormat: Text.PlainText
      color: page.stocks.mutedForeground
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
    }
    Loader {
      id: refreshLoader
      active: Model.settingsFieldLive(page.stocks.opened, page.stocks.view, true)
      visible: active
      width: Style.space(48)
      height: item ? item.implicitHeight : 0
      sourceComponent: refreshField
    }
    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: page.t("settings.refreshMinutes", "minutes ⏎")
      textFormat: Text.PlainText
      color: page.stocks.mutedForeground
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
    }
  }

  Flow {
    x: Style.space(8)
    width: parent.width - Style.space(16)
    spacing: Style.space(4)

    Text {
      text: page.t("settings.watchlists", "Watchlists")
      textFormat: Text.PlainText
      color: page.stocks.mutedForeground
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
    }
    Chip {
      stocks: page.stocks
      text: page.t("settings.export", "Export")
      onClicked: page.stocks.requestExportWatchlists()
    }
    Chip {
      stocks: page.stocks
      text: page.t("settings.import", "Import")
      onClicked: page.stocks.requestImportWatchlists()
    }
    Chip {
      stocks: page.stocks
      text: page.t("settings.openJson", "Open JSON ↗")
      onClicked: page.stocks.openWatchlistsFile()
    }
  }

  Text {
    x: Style.space(8)
    width: parent.width - Style.space(16)
    textFormat: Text.PlainText
    text: {
      var msg = Model.formatSettingsMessage(page.stocks.fileDialogState, page.t)
      return msg !== "" ? msg : page.stocks.watchlistsPath
    }
    elide: Text.ElideMiddle
    color: page.stocks.mutedForeground
    font.family: page.stocks.fontFamily
    font.pixelSize: page.stocks.fonts.caption
  }

  Component {
    id: customFontField
    TextField {
      width: customFontLoader.width
      text: page.stocks.fontFamilySetting
      placeholderText: page.t("settings.fontFamilyPlaceholder", "Family name ⏎")
      foreground: page.stocks.textColor
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
      verticalPadding: Style.space(2)
      onTextChanged: if (text.length > 80) text = text.slice(0, 80)
      onActiveFocusChanged: page.stocks.editing = activeFocus
      onAccepted: {
        page.stocks.selectFontFamily(text)
        page.stocks.releaseInput()
      }
      Keys.onEscapePressed: page.stocks.releaseInput()
    }
  }

  Component {
    id: refreshField
    TextField {
      width: refreshLoader.width
      text: String(page.stocks.refreshMinutes)
      foreground: page.stocks.textColor
      font.family: page.stocks.fontFamily
      font.pixelSize: page.stocks.fonts.caption
      verticalPadding: Style.space(2)
      onActiveFocusChanged: page.stocks.editing = activeFocus
      onAccepted: {
        page.stocks.saveRefreshMinutes(text)
        page.stocks.releaseInput()
      }
      Keys.onEscapePressed: page.stocks.releaseInput()
    }
  }
}
