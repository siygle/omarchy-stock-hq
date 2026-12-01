import QtQuick
import Quickshell.Io
import qs.Commons
import "Model.js" as Model

// Settings strings. Commons.Translations follows Omarchy's language
// (I18n.language / ~/.config/omarchy/language) when uiLanguage is
// "system". An explicit en or zh-TW setting loads the plugin catalogs
// instead, so this page can differ from the desktop language.
QtObject {
  id: root

  property string uiLanguageSetting: "system"

  readonly property string systemLanguage: I18n.language
  readonly property string preference: Model.normalizeUiLanguage(uiLanguageSetting)
  readonly property string language: Model.resolveUiLanguage(uiLanguageSetting, systemLanguage)

  property string enText: ""
  property string zhTwText: ""
  readonly property var catalogs: ({
    "en": Model.parseCatalog(root.enText),
    "zh-TW": Model.parseCatalog(root.zhTwText)
  })

  property Translations systemStrings: Translations {
    directory: Qt.resolvedUrl("i18n")
  }

  property FileView enFile: FileView {
    path: root.catalogFilePath("en")
    watchChanges: true
    printErrors: false
    onLoaded: root.enText = text()
  }

  property FileView zhTwFile: FileView {
    path: root.catalogFilePath("zh-TW")
    watchChanges: true
    printErrors: false
    onLoaded: root.zhTwText = text()
  }

  function catalogFilePath(code) {
    return String(Qt.resolvedUrl("i18n/" + code + ".json")).replace(/^file:\/\//, "")
  }

  function t(key, fallback) {
    if (root.preference === "system")
      return root.systemStrings.t(key, fallback)
    return Model.catalogText(root.catalogs, root.language, key, fallback)
  }
}
