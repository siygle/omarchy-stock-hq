import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// State owner for Stock HQ: watchlists (watchlists.json), quotes, chart
// series and the persisted quote cache; owns the gist sync and agent runner,
// and hosts the click-to-open panel with its two levels (QuoteTable.qml ->
// DetailView.qml). BarWidget.qml loads this and mirrors `tapeItems` / `label`
// into the bar (same split as omarchy.weather).
Panel {
  id: root
  moduleName: "io.github.siygle.stock-hq"
  // The bar entry (BarWidget.qml) owns the IPC target; see its IpcHandler.
  manageIpc: false

  property var anchorItem: null
  // The bar identifies a panel by the widget mounted in its slot, not by this
  // nested item, so popout switching and the open-panel indicator use it.
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root

  // ---- Watchlists live in a JSON definition file (watchlists.json) so symbols
  //      are not stored in shell.json; until it exists, the legacy
  //      `watchlists` / `symbols` settings seed it. All derived declaratively.
  property bool watchlistsFileLoaded: false
  property var watchlistsFileLists: []
  property int watchlistsFileActive: 0
  readonly property var watchlists: watchlistsFileLoaded && watchlistsFileLists.length
    ? Model.cloneWatchlists(watchlistsFileLists)
    : Model.normalizeWatchlists(setting("watchlists", null), setting("symbols", null))
  readonly property int activeWatchlist: Model.activeWatchlistIndex(
    watchlistsFileLoaded ? watchlistsFileActive : setting("activeWatchlist", 0), watchlists)
  readonly property var activeList: watchlists[activeWatchlist] || ({ name: "Main", symbols: Model.DEFAULT_SYMBOLS })
  readonly property var symbols: activeList.symbols
  readonly property string symbolsKey: activeWatchlist + ":" + symbols.join(",")

  readonly property string homeDir: Quickshell.env("HOME")
  readonly property string watchlistsDir: homeDir + "/.local/share/omarchy-stock-hq"
  readonly property string watchlistsPath: String(setting("watchlistsPath", "") || (watchlistsDir + "/watchlists.json"))

  // ---- Persistent quote cache. Settings stay in shell.json; fetched market
  //      data lives in XDG state so it survives shell restarts.
  readonly property string cacheDir: homeDir + "/.local/state/omarchy-stock-hq"
  readonly property string cachePath: cacheDir + "/cache.json"
  // TWSE/TPEx short names for a zh-TW UI (display only; see Model.js).
  readonly property string twNamesPath: cacheDir + "/tw-names.json"
  property bool twNamesLoaded: false
  property var twNamesCache: ({ version: 1, sources: {} })
  property real twNamesAttemptAt: 0
  readonly property var twNameLookup: Model.twNameLookup(twNamesCache)
  property bool cacheLoaded: false

  // ---- UI preferences (inline on this widget's shell.json entry).
  readonly property int refreshMinutes: Model.refreshMinutes(setting("refreshMinutes", 5))
  readonly property bool compact: setting("compact", false) === true || String(setting("compact", false)) === "true"
  readonly property string activeRange: Model.chartRange(setting("chartRange", "1d"))
  readonly property string displayCurrency: Model.normalizeCurrency(setting("currency", ""))
  readonly property var currencies: Model.normalizeCurrencies(setting("currencies", null))
  readonly property string upColorSetting: Model.normalizeColor(setting("upColor", ""))
  readonly property string downColorSetting: Model.normalizeColor(setting("downColor", ""))
  readonly property string sortKey: Model.normalizeSortKey(setting("sortKey", ""))
  readonly property bool sortDesc: setting("sortDesc", true) !== false && String(setting("sortDesc", true)) !== "false"
  readonly property string gistId: Model.normalizeGistId(setting("gistId", ""))
  readonly property string gistFile: Model.normalizeGistFile(setting("gistFile", ""))
  readonly property string uiLanguageSetting: Model.normalizeUiLanguage(setting("uiLanguage", "system"))
  // Provider picker (claude | codex | custom). Mapped ids use the table in
  // Model.js; custom keeps agentCommand / screenerCommand. Detection is
  // cached here and refreshed when Settings or Screener opens.
  readonly property string resolvedAgentProvider: Model.resolvedAgentProvider(
    setting("agentProvider", null), setting("agentCommand", null), setting("screenerCommand", null))
  property var installedProviders: ({})
  property string agentProbeState: "idle"
  property string systemDefaultAgent: ""
  property int agentProbeIndex: 0
  property bool agentProbeRestart: false
  readonly property var agentProviderEffect: Model.effectiveAgentProvider(
    resolvedAgentProvider, installedProviders, agentProbeState)
  readonly property string effectiveAgentProvider: agentProviderEffect.id
  readonly property var agentCommand: Model.providerTakeCommand(effectiveAgentProvider, setting("agentCommand", null))
  readonly property bool openInAppSetting: setting("openInApp", true) !== false && String(setting("openInApp", true)) !== "false"
  property var appProbe: ({ path: "", handler: "", available: false })
  readonly property bool appAvailable: Model.appLinkEnabled(openInAppSetting, appProbe)
  readonly property var agentPrompts: Model.normalizeAgentPrompts(setting("agentPrompts", null))
  readonly property var screenerCommand: Model.providerScreenerCommand(
    effectiveAgentProvider, setting("agentCommand", null), setting("screenerCommand", null))
  readonly property string screenerProviderName: Model.agentProviderLabel(effectiveAgentProvider)
  readonly property var agentProviderNoteMessage: Model.agentProviderNoteMessage(agentProviderEffect)
  readonly property var systemDefaultAgentMessage: agentProbeState === "missing"
    ? Model.settingsMessage("probeMissing")
    : Model.systemDefaultAgentMessage(systemDefaultAgent)
  readonly property var agentProviderChips: Model.agentProviderChips(
    resolvedAgentProvider, installedProviders, agentProbeState)
  readonly property int screenerMaxSetting: Model.screenerMaxItems(setting("screenerMaxItems", Model.SCREENER_DEFAULT_MAX_ITEMS))

  // ---- Quote state. `quotes` keeps the last good result across failures so
  //      stale-but-useful numbers stay visible; `fetchError` explains why.
  property var quotes: []
  property string fetchError: ""
  property var lastUpdated: null
  property int retries: 0

  // ---- Navigation: "list" (level 1 table) or "detail" (level 2, one symbol).
  property string view: "list"
  property string detailSymbol: ""
  // Keyboard cursor in the table (-1 = none), indexes `tableQuotes`.
  property int cursorIndex: -1
  // A text field owns the keyboard; the key catcher steps aside.
  property bool editing: false
  // Level-1 extras: the settings box and the symbol being edited (-1 = adding).
  property bool settingsOpen: false
  property int editingIndex: -1
  property var fileDialogState: Model.settingsMessage("")
  property string selectedImportPath: ""
  property string selectedExportPath: ""
  // Watchlist-from-prompt drafts. The page's text fields are destroyed with
  // the page, so what was typed is kept here.
  property string screenerDraft: ""
  property string screenerMaxDraft: ""
  property string screenerListDraft: ""
  property bool screenerWantReport: false
  property string screenerMessage: ""

  // ---- Chart-series cache for non-1d ranges, "SYM|range" -> { series, at }
  //      (the 1d series rides along with every quote fetch).
  property var chartCache: ({})
  property string chartRequestedKey: ""
  property bool chartLoading: false

  // ---- FX rates ("USDEUR=X" -> 0.92) for the display currency.
  property var rates: ({})
  property var ratesRequested: []
  property int ratesRetries: 0

  readonly property string userAgent: "Mozilla/5.0 (X11; Linux x86_64) omarchy-stock-hq/0.7.0"
  readonly property bool loading: quotes.length === 0 && fetchError === ""
  // One row per watchlist symbol, cached rows included ("No cached data" until fetched).
  readonly property var quoteRows: Model.quoteRowsForSymbols(quotes, symbols, "No cached data")
  readonly property int validCount: Model.validCount(quoteRows)
  // Quotes as displayed: converted into the display currency when a rate is known.
  readonly property var shownQuotes: Model.convertAll(quoteRows, displayCurrency, rates)
  readonly property var tapeItems: Model.tapeItems(shownQuotes, compact)
  readonly property var tableQuotes: Model.sortQuotes(shownQuotes, sortKey, sortDesc)
  readonly property var summary: Model.marketSummary(shownQuotes)
  readonly property var detailQuote: {
    for (var i = 0; i < shownQuotes.length; i++) if (shownQuotes[i].symbol === detailSymbol) return shownQuotes[i]
    return null
  }

  // Fallback pill text while the tape has nothing to show: "AAPL …" while
  // loading, "AAPL !" when every symbol failed.
  readonly property string label: shownQuotes.length > 0
    ? Model.barLabel(shownQuotes[0], compact)
    : Model.loadingLabel(symbols.length ? symbols[0] : "")
  readonly property string verticalText: {
    var first = Model.firstValidIndex(shownQuotes)
    if (first >= 0) return Model.verticalLabel(shownQuotes[first])
    if (shownQuotes.length > 0) return Model.verticalLabel(shownQuotes[0])
    return (symbols.length ? symbols[0] : "") + "\n…"
  }

  // Tallest the panel content may get on this screen; views scroll inside it.
  readonly property real maxContentHeight: panel.availableCardHeight > 0
    ? panel.availableCardHeight - panel.verticalContentInset : 100000

  // ---- Presentation helpers shared by every row.
  readonly property string fontFamilySetting: Model.normalizeFontFamily(setting("fontFamily", ""))
  readonly property string fontFamily: fontFamilySetting !== "" ? fontFamilySetting : (bar && bar.fontFamily ? bar.fontFamily : "monospace")
  readonly property int fontSize: Model.normalizeFontSize(setting("fontSize", Model.FONT_SIZE_DEFAULT))
  readonly property var fonts: Model.fontRoles(fontSize)
  readonly property real fontScale: Math.max(1, fontSize / Model.FONT_SIZE_DEFAULT)
  readonly property color urgentForeground: bar ? bar.urgent : Commons.Color.urgent

  // Theme file texts. Preference is applied in themeChoice.
  property string configThemeText: ""
  property string shellThemeText: ""
  property string stateThemeText: ""
  property string themeNameText: ""
  property int themeRereads: 0
  property bool themeRetargeting: false
  property bool customFontOpen: false

  Strings {
    id: uiStrings
    uiLanguageSetting: root.uiLanguageSetting
  }

  // Views call tr() from bindings; reading i18nEpoch here makes those
  // bindings re-run when the language or a catalog file changes.
  readonly property string i18nEpoch: uiStrings.preference + ":" + uiStrings.language + ":" + uiStrings.systemLanguage + ":" + uiStrings.enText.length + ":" + uiStrings.zhTwText.length
  readonly property string uiLanguage: uiStrings.language

  function tr(key, fallback, args) {
    var _ = root.i18nEpoch
    return Model.formatArgs(uiStrings.t(key, fallback), args || [])
  }

  // Name drawn for a quote: TWSE/TPEx short name for .TW/.TWO in zh-TW,
  // else Yahoo's. quote.name itself is never changed.
  function displayName(quote) {
    return Model.displayName(quote, root.uiLanguage, root.twNameLookup)
  }

  function loadTwNames(raw) {
    twNamesCache = Model.parseTwNameCache(raw)
    twNamesLoaded = true
    maybeFetchTwNames()
  }

  // Never blocks quotes: runs on its own process, names appear when ready.
  function maybeFetchTwNames() {
    if (!twNamesLoaded || twNamesProc.running) return
    var now = Date.now()
    if (!Model.twNamesShouldFetch(root.uiLanguage, root.symbols, twNamesCache, now, twNamesAttemptAt)) return
    twNamesAttemptAt = now
    twNamesProc.command = Model.twNamesCommand(userAgent)
    twNamesProc.running = true
  }

  function handleTwNamesOutput(text) {
    var merged = Model.mergeTwNameFetch(twNamesCache, text, Date.now())
    if (!merged.changed) return
    twNamesCache = merged.cache
    twNamesFile.setText(Model.boundedJson(merged.cache, Model.MAX_TW_NAMES_FILE_BYTES))
  }

  // Dates follow the UI language: "Tue 14:05" / "週二 14:05".
  function formatDate(date, kind) {
    var _ = root.i18nEpoch
    if (date === null || date === undefined || date === "") return ""
    var d = date instanceof Date ? date : new Date(date)
    return d.toLocaleString(Qt.locale(Model.uiLocaleName(root.uiLanguage)), Model.dateFormat(kind, root.uiLanguage))
  }

  readonly property var themeChoice: Model.chooseThemeSource([
    { path: homeDir + "/.config/omarchy/current/theme/colors.toml", text: configThemeText },
    { path: (Commons.Color.currentThemePath || "") + "/colors.toml", text: shellThemeText },
    { path: homeDir + "/.local/state/omarchy/current/theme/colors.toml", text: stateThemeText }
  ])
  readonly property var themePalette: themeChoice.palette
  readonly property bool hasTheme: themePalette.found === true
  readonly property var themeStatusState: Model.themeStatusState(hasTheme, themeNameText)
  readonly property color textColor: hasTheme && themePalette.foreground !== "" ? themePalette.foreground : barForeground
  readonly property color surfaceColor: hasTheme && themePalette.background !== "" ? themePalette.background : "transparent"
  readonly property color accentColor: hasTheme && themePalette.accent !== "" ? themePalette.accent : Commons.Color.accent
  readonly property color mutedForeground: {
    if (hasTheme && themePalette.muted !== "") return themePalette.muted
    if (hasTheme && themePalette.dark_foreground !== "") return themePalette.dark_foreground
    return Qt.darker(textColor, 1.5)
  }
  readonly property string themeGreen: hasTheme ? (themePalette.green || "") : ""
  readonly property string themeRed: hasTheme ? (themePalette.red || "") : ""
  readonly property color upColor: upColorSetting !== "" ? upColorSetting : (themeGreen !== "" ? themeGreen : "#5fbf6f")
  readonly property color downColor: downColorSetting !== "" ? downColorSetting : (themeRed !== "" ? themeRed : urgentForeground)

  function trendColor(quote) {
    if (Model.isDown(quote)) return downColor
    if (Model.isUp(quote)) return upColor
    return barForeground
  }

  function directionColor(series) {
    var d = Model.seriesDirection(series)
    if (d < 0) return downColor
    if (d > 0) return upColor
    return barForeground
  }

  readonly property string configThemePath: homeDir + "/.config/omarchy/current/theme/colors.toml"
  readonly property string stateThemePath: homeDir + "/.local/state/omarchy/current/theme/colors.toml"
  readonly property string shellThemePath: (Commons.Color.currentThemePath || "") + "/colors.toml"
  readonly property string stateThemeNamePath: Model.themeNamePath(stateThemePath)
  readonly property string stateThemeParent: Model.themeParentPath(stateThemePath)
  readonly property string configThemeParent: Model.themeParentPath(configThemePath)

  // omarchy-theme-set replaces current/theme (or swaps that symlink). A watch
  // on colors.toml then points at a deleted inode and never sees the new
  // file, so the page stays on "Not found" even though the path is valid.
  // Watch the parent directory too, and re-bind every theme path on change
  // or error. A slow retry keeps running while no palette is loaded.
  function noteThemeWatch(signal, slot) {
    if (themeRetargeting) return
    var reaction = Model.themeWatchReaction({ signal: signal, retries: themeRereads })
    if (reaction.resetRetries) themeRereads = 0
    if (reaction.clearText) clearThemeSlot(slot)
    if (reaction.reread) rereadThemes(false)
  }

  function clearThemeSlot(slot) {
    if (slot === "config") configThemeText = ""
    else if (slot === "shell") shellThemeText = ""
    else if (slot === "state") stateThemeText = ""
    else if (slot === "name") themeNameText = ""
  }

  function rereadThemes(force) {
    if (themeRetargeting) return
    if (!force && themeRereads >= Model.THEME_REREAD_LIMIT) return
    themeRereads = themeRereads + 1
    themeRetargeting = true
    configThemeFile.path = ""
    shellThemeFile.path = ""
    stateThemeFile.path = ""
    themeNameFile.path = ""
    stateThemeDir.path = ""
    configThemeDir.path = ""
    themeRetargetTimer.restart()
  }

  function restoreThemePaths() {
    configThemeFile.path = configThemePath
    shellThemeFile.path = shellThemePath
    stateThemeFile.path = stateThemePath
    themeNameFile.path = stateThemeNamePath
    stateThemeDir.path = stateThemeParent
    configThemeDir.path = configThemeParent
    configThemeFile.reload()
    shellThemeFile.reload()
    stateThemeFile.reload()
    themeNameFile.reload()
    themeRetargeting = false
  }

  Timer {
    id: themeRetargetTimer
    interval: 80
    onTriggered: root.restoreThemePaths()
  }

  Timer {
    // Safety net: if every watch was dropped, keep re-opening the paths
    // until a palette loads. Stops on its own once hasTheme is true.
    interval: 700
    repeat: true
    running: !root.hasTheme
    onTriggered: root.rereadThemes(true)
  }

  FileView {
    id: configThemeDir
    path: root.configThemeParent
    watchChanges: true
    printErrors: false
    onFileChanged: root.noteThemeWatch("parentChanged", "dir")
  }
  FileView {
    id: stateThemeDir
    path: root.stateThemeParent
    watchChanges: true
    printErrors: false
    onFileChanged: root.noteThemeWatch("parentChanged", "dir")
  }
  FileView {
    id: configThemeFile
    path: root.configThemePath
    watchChanges: true
    printErrors: false
    onFileChanged: root.noteThemeWatch("fileChanged", "config")
    onLoaded: {
      root.configThemeText = text()
      root.noteThemeWatch("loaded", "config")
    }
    onLoadFailed: root.noteThemeWatch("loadFailed", "config")
  }
  FileView {
    id: shellThemeFile
    path: root.shellThemePath
    watchChanges: true
    printErrors: false
    onFileChanged: root.noteThemeWatch("fileChanged", "shell")
    onLoaded: {
      root.shellThemeText = text()
      root.noteThemeWatch("loaded", "shell")
    }
    onLoadFailed: root.noteThemeWatch("loadFailed", "shell")
  }
  FileView {
    id: stateThemeFile
    path: root.stateThemePath
    watchChanges: true
    printErrors: false
    onFileChanged: root.noteThemeWatch("fileChanged", "state")
    onLoaded: {
      root.stateThemeText = text()
      root.noteThemeWatch("loaded", "state")
    }
    onLoadFailed: root.noteThemeWatch("loadFailed", "state")
  }
  FileView {
    id: themeNameFile
    path: root.stateThemeNamePath
    watchChanges: true
    printErrors: false
    onFileChanged: root.noteThemeWatch("fileChanged", "name")
    onLoaded: {
      root.themeNameText = text()
      root.noteThemeWatch("loaded", "name")
    }
    onLoadFailed: root.noteThemeWatch("loadFailed", "name")
  }

  function open() {
    root.controller.show()
    refresh()
    ensureChartSeries(false)
  }

  function close() {
    root.controller.hide()
  }

  onOpenedChanged: {
    if (root.opened) {
      if (root.openInAppSetting) appProbeProc.running = true
    } else {
      view = "list"
      cursorIndex = -1
      editing = false
    }
    maybeProbeAgents()
  }

  // ---- Level navigation.
  function showDetail(symbol) {
    var quote = null
    for (var i = 0; i < quoteRows.length; i++) if (quoteRows[i].symbol === symbol) quote = quoteRows[i]
    if (!Model.isValid(quote)) return
    detailSymbol = symbol
    // Loading the detail page destroys the quote-table text fields. Reset
    // scroll once that page exists (also onLoaded, for the first creation).
    view = "detail"
    if (detailLoader.item) detailLoader.item.contentY = 0
    agent.loadCached(symbol)
    ensureChartSeries(false)
  }

  function showList() {
    view = "list"
    releaseInput()
  }

  function moveCursor(dy) {
    if (view !== "list" || !tableQuotes.length) return
    var next = cursorIndex < 0 ? (dy > 0 ? 0 : tableQuotes.length - 1) : cursorIndex + dy
    cursorIndex = Math.max(0, Math.min(tableQuotes.length - 1, next))
  }

  function activateCursor() {
    if (view === "list" && cursorIndex >= 0 && cursorIndex < tableQuotes.length)
      showDetail(tableQuotes[cursorIndex].symbol)
    else
      refresh()
  }

  function releaseInput() {
    editing = false
    keyCatcher.forceActiveFocus()
  }

  // ---- Settings writes go into this widget's shell.json entry, the way
  //      omarchy.clock persists a right-click format change.
  function updateSettings(patch) {
    var entry = { id: root.moduleName }
    for (var key in root.settings) if (key !== "id") entry[key] = root.settings[key]
    for (var p in patch) entry[p] = patch[p]
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  // Set key and direction at once ("" = watchlist order; header right-click).
  function setSort(key, desc) {
    var k = Model.normalizeSortKey(key)
    if (k === sortKey && (k === "" || desc === sortDesc)) return
    updateSettings({ sortKey: k, sortDesc: k === "" ? true : desc })
    cursorIndex = -1
  }

  // Header click: descending -> ascending -> watchlist order.
  function cycleSort(key) {
    if (sortKey !== key) updateSettings({ sortKey: key, sortDesc: key !== "symbol" })
    else if (sortDesc === (key !== "symbol")) updateSettings({ sortDesc: !sortDesc })
    else updateSettings({ sortKey: "", sortDesc: true })
    cursorIndex = -1
  }

  // ---- Watchlists: every edit rewrites watchlists.json and, when syncing,
  //      pushes the whole definition to the gist.
  function persistWatchlists(nextLists, nextActive, skipPush) {
    var payload = {
      version: 1,
      activeWatchlist: Model.activeWatchlistIndex(nextActive, nextLists),
      watchlists: Model.cloneWatchlists(nextLists)
    }
    watchlistsFileLists = payload.watchlists
    watchlistsFileActive = payload.activeWatchlist
    watchlistsFileLoaded = true
    watchlistsFile.setText(JSON.stringify(payload, null, 2) + "\n")
    if (!skipPush) gist.push(payload.watchlists)
  }

  function selectWatchlist(index) {
    if (index === activeWatchlist || index < 0 || index >= watchlists.length) return
    // Switching lists is local UI state; the synced definition is unchanged.
    persistWatchlists(watchlists, index, true)
  }

  function addWatchlist() {
    if (watchlists.length >= Model.MAX_WATCHLISTS) return
    var lists = Model.cloneWatchlists(watchlists)
    lists.push({ name: "List " + (lists.length + 1), symbols: ["2330.TW", "0050.TW", "0700.HK", "7203.T"] })
    persistWatchlists(lists, lists.length - 1)
  }

  function renameActiveWatchlist(name) {
    var clean = String(name || "").trim()
    if (clean === "" || !watchlists[activeWatchlist] || watchlists[activeWatchlist].name === clean) return
    var lists = Model.cloneWatchlists(watchlists)
    lists[activeWatchlist].name = clean
    persistWatchlists(lists, activeWatchlist)
  }

  function deleteActiveWatchlist() {
    if (watchlists.length <= 1) return
    var lists = Model.cloneWatchlists(watchlists)
    lists.splice(activeWatchlist, 1)
    persistWatchlists(lists, Math.max(0, activeWatchlist - 1))
  }

  function setSymbols(list) {
    if (!list.length) return
    var lists = Model.cloneWatchlists(watchlists)
    if (!lists[activeWatchlist]) return
    lists[activeWatchlist].symbols = list
    if (Model.watchlistsKey(lists) !== Model.watchlistsKey(watchlists)) persistWatchlists(lists, activeWatchlist)
  }

  // Add field: "tsm, TW:2330" adds both; while editing a row it replaces that symbol.
  function submitSymbols(text) {
    var added = Model.parseWatchlist(text)
    var next = symbols.slice()
    if (editingIndex >= 0 && editingIndex < next.length) {
      if (added.length) {
        var at = next.indexOf(added[0])
        if (at >= 0 && at !== editingIndex) next.splice(editingIndex, 1)
        else next[editingIndex] = added[0]
      }
      editingIndex = -1
    } else {
      for (var i = 0; i < added.length; i++) if (next.indexOf(added[i]) === -1) next.push(added[i])
    }
    setSymbols(next)
  }

  function beginEditSymbol(symbol) {
    editingIndex = symbols.indexOf(symbol)
  }

  function removeSymbol(symbol) {
    setSymbols(symbols.filter(function(s) { return s !== symbol }))
  }

  // ---- Settings box: refresh interval, import / export / open JSON.
  function showSettings() {
    view = "settings"
    releaseInput()
  }

  function toggleSettings() {
    if (view === "settings") showList()
    else showSettings()
  }

  function selectFontFamily(family) {
    if (family === "custom") {
      customFontOpen = true
      return
    }
    var clean = Model.normalizeFontFamily(family)
    customFontOpen = Model.fontFamilyIsCustom(clean)
    updateSettings({ fontFamily: clean })
  }

  function selectFontSize(size) {
    updateSettings({ fontSize: Model.normalizeFontSize(size) })
  }

  function stepFontSize(delta) {
    selectFontSize(Model.stepFontSize(fontSize, delta))
  }

  function saveRefreshMinutes(text) {
    updateSettings({ refreshMinutes: Model.refreshMinutes(text, refreshMinutes) })
  }

  function openWatchlistsFile() {
    if (root.bar && typeof root.bar.run === "function")
      root.bar.run("xdg-open " + Model.shellQuote(watchlistsPath))
  }

  function filePathFromUrl(value) {
    var raw = String(value || "").trim()
    if (raw.indexOf("file://") === 0) return decodeURIComponent(raw.substring(7))
    return raw
  }

  function defaultExportFilename() {
    return "omarchy-stock-hq-" + Qt.formatDate(new Date(), "yyyy-MM-dd") + ".json"
  }

  function requestExportWatchlists() {
    if (exportSelectProc.running || exportProc.running) return
    fileDialogState = Model.settingsMessage("chooseExportFolder")
    selectedExportPath = ""
    exportSelectProc.running = true
  }

  function handleSelectedExportPath(path) {
    var target = filePathFromUrl(path)
    if (target === "") return
    if (!/\.json$/i.test(target)) {
      if (target.charAt(target.length - 1) !== "/") target += "/"
      target += defaultExportFilename()
    }
    var payload = JSON.stringify({ version: 1, activeWatchlist: root.activeWatchlist, watchlists: Model.cloneWatchlists(root.watchlists) }, null, 2) + "\n"
    fileDialogState = Model.settingsMessage("exporting")
    exportProc.start(Model.exportCommand(target, payload))
  }

  function handleExportResult(text) {
    var result = Model.parseCommandResult(text)
    var detail = String(result.output || "").split("\n")[0].trim()
    fileDialogState = result.code === 0 && detail !== "" ? Model.settingsMessage("exported", [detail]) : Model.settingsMessage("exportFailed", [detail || ("exit " + result.code)])
  }

  function requestImportWatchlists() {
    if (importReadProc.running || importSelectProc.running) return
    fileDialogState = Model.settingsMessage("chooseImportFile")
    selectedImportPath = ""
    importSelectProc.running = true
  }

  function handleSelectedImportPath(path) {
    var source = filePathFromUrl(path)
    if (source === "") return
    selectedImportPath = source
    importReadProc.command = Model.importReadCommand(source)
    importReadProc.running = true
  }

  function importWatchlistsText(text) {
    var read = Model.readWatchlistsDefinition(text)
    var definition = read.definition
    if (read.tooLarge) {
      fileDialogState = Model.importFailedLimitMessage()
      return
    }
    if (!definition) {
      fileDialogState = Model.settingsMessage("importFailedJson")
      return
    }
    persistWatchlists(definition.watchlists, definition.activeWatchlist)
    fileDialogState = Model.settingsMessage("imported", [selectedImportPath])
  }

  function loadWatchlists(raw) {
    var definition = Model.parseWatchlistsDefinition(raw)
    watchlistsFileLists = definition ? definition.watchlists : []
    watchlistsFileActive = definition ? definition.activeWatchlist : 0
    watchlistsFileLoaded = definition !== null
  }

  // ---- Quote cache persistence (hydrated by symbol, so edits keep cached rows).
  function loadCache(raw) {
    if (cacheLoaded) return
    cacheLoaded = true
    // A read that came back over the cap was cut mid-JSON; drop it rather than
    // parsing a partial document. The next refresh rewrites a bounded file.
    if (Model.responseTooLarge(String(raw || ""), Model.MAX_QUOTE_CACHE_BYTES)) return
    var parsed = null
    try { parsed = JSON.parse(String(raw || "")) } catch (e) { parsed = null }
    if (!parsed || parsed.version !== 1) return
    if (quotes.length === 0 && parsed.quotes instanceof Array) {
      var bySymbol = {}
      for (var i = 0; i < parsed.quotes.length; i++) {
        var cached = parsed.quotes[i]
        if (cached && cached.symbol) bySymbol[String(cached.symbol).toUpperCase()] = cached
      }
      var restored = []
      for (var j = 0; j < symbols.length; j++) {
        var symbol = String(symbols[j]).toUpperCase()
        restored.push(bySymbol[symbol] || Model.emptyQuote(symbol, "No cached data"))
      }
      if (restored.length) quotes = restored
    }
    if (parsed.rates && typeof parsed.rates === "object") rates = parsed.rates
    if (parsed.chartCache && typeof parsed.chartCache === "object") chartCache = parsed.chartCache
    if (typeof parsed.lastUpdated === "number") lastUpdated = new Date(parsed.lastUpdated)
  }

  function cachePayload() {
    return {
      version: 1,
      symbolsKey: symbolsKey,
      savedAt: Date.now(),
      lastUpdated: lastUpdated ? lastUpdated.getTime() : null,
      quotes: quotes,
      rates: rates,
      chartCache: Model.boundChartCache(chartCache, symbols, Model.MAX_QUOTE_CACHE_SERIES)
    }
  }

  function scheduleCacheSave() {
    // A network response that beats the async cache read marks it loaded so
    // the older disk payload cannot overwrite fresher quotes.
    cacheLoaded = true
    cacheSaveTimer.restart()
  }

  function syncNow() {
    if (gist.configured) gist.pull()
  }

  function openGist() {
    if (gistId !== "" && root.bar && typeof root.bar.run === "function")
      root.bar.run("xdg-open " + Model.shellQuote(Model.gistUrl(gistId)))
  }

  // ---- Agent runs on the detail symbol.
  // The quote handed to the agent also carries the technical notes for the
  // chart range on screen (they land in the prompt's {quote} / context JSON).
  function runAgent(name, template) {
    if (!detailQuote) return
    var quote = {}
    for (var k in detailQuote) quote[k] = detailQuote[k]
    var analysis = analysisFor(detailQuote, seriesFor(detailQuote))
    if (analysis.available) quote.technical = analysis.lines
    agent.run(quote, name, template)
  }

  // ---- Watchlist from prompt (ScreenerJob). The page only edits drafts and
  //      calls these; the job keeps running while the panel is closed.
  function showScreener() {
    if (!screener.busy && screener.phase === "idle")
      screenerMaxDraft = String(screenerMaxSetting)
    screenerMessage = ""
    view = "screener"
    releaseInput()
  }

  function selectAgentProvider(id) {
    var clean = Model.normalizeAgentProvider(id)
    if (clean === "") return
    updateSettings({ agentProvider: clean })
  }

  function selectUiLanguage(id) {
    updateSettings({ uiLanguage: Model.normalizeUiLanguage(id) })
  }

  // Only v1 ids, and only --installed (never --select or a bare id, which
  // would change or launch the system default).
  function maybeProbeAgents() {
    if (!opened || (view !== "settings" && view !== "screener")) return
    startAgentProbe()
  }

  function startAgentProbe() {
    if (installedProbe.running || defaultAgentProbe.running) {
      agentProbeRestart = true
      return
    }
    agentProbeRestart = false
    agentProbeState = "pending"
    installedProviders = ({})
    systemDefaultAgent = ""
    agentProbeIndex = 0
    runNextAgentProbe()
  }

  function finishAgentProbe(state) {
    agentProbeState = state
    if (agentProbeRestart) startAgentProbe()
  }

  function runNextAgentProbe() {
    var ids = Model.AGENT_PROVIDER_IDS
    if (agentProbeIndex >= ids.length) {
      defaultAgentProbe.command = Model.agentDefaultProbeCommand()
      defaultAgentProbe.running = true
      return
    }
    installedProbe.command = Model.agentInstalledProbeCommand(ids[agentProbeIndex])
    installedProbe.running = true
  }

  function handleInstalledProbe(exitCode) {
    if (exitCode === 127) {
      installedProviders = ({})
      systemDefaultAgent = ""
      finishAgentProbe("missing")
      return
    }
    var ids = Model.AGENT_PROVIDER_IDS
    var id = ids[agentProbeIndex]
    var next = {}
    for (var i = 0; i < ids.length; i++)
      next[ids[i]] = installedProviders[ids[i]] === true
    next[id] = exitCode === 0
    installedProviders = next
    agentProbeIndex = agentProbeIndex + 1
    runNextAgentProbe()
  }

  function handleDefaultAgentProbe(raw) {
    var result = Model.parseCommandResult(raw)
    if (result.code === 127 || result.code === -1) {
      systemDefaultAgent = ""
      finishAgentProbe("missing")
      return
    }
    systemDefaultAgent = Model.normalizeDefaultAgentId(result.output)
    finishAgentProbe("ready")
  }

  function startScreener() {
    var max = Model.screenerMaxItems(screenerMaxDraft)
    screenerMaxDraft = String(max)
    if (max !== screenerMaxSetting) updateSettings({ screenerMaxItems: max })
    screenerListDraft = ""
    screenerMessage = screener.start(screenerDraft, max, screenerWantReport)
  }

  function addScreenerWatchlist() {
    if (screener.phase !== "preview") return
    if (watchlists.length >= Model.MAX_WATCHLISTS) {
      screenerMessage = "Already " + Model.MAX_WATCHLISTS + " lists: delete one first"
      return
    }
    var symbols = Model.screenerCheckedSymbols(screener.rows)
    if (!symbols.length) {
      screenerMessage = "Check at least one symbol"
      return
    }
    var names = watchlists.map(function(w) { return w.name })
    var name = Model.screenerListName(screenerListDraft !== "" ? screenerListDraft : screener.resultName, screener.prompt, names)
    // Adds one list; existing lists are kept as they are (never a replace).
    var lists = Model.cloneWatchlists(watchlists)
    lists.push({ name: name, symbols: symbols })
    persistWatchlists(lists, lists.length - 1)
    screenerMessage = ""
    screener.markAdded(name)
  }

  function discardScreener() {
    screenerMessage = ""
    screenerListDraft = ""
    screener.reset()
  }

  // Only a report file this job saved under reports/ is opened.
  function openScreenerReport() {
    var path = screener.reportPath
    var base = screener.reportsDir
    if (base === "") return
    var dir = base + "/"
    if (path.indexOf(dir) !== 0 || path.indexOf("/..") !== -1 || !/\.md$/.test(path)) return
    if (root.bar && typeof root.bar.run === "function")
      root.bar.run("xdg-open " + Model.shellQuote(path))
  }

  function openAgentFile(symbol) {
    if (root.bar && typeof root.bar.run === "function")
      root.bar.run("xdg-open " + Model.shellQuote(agent.cacheDir + "/" + Model.agentFileName(symbol)))
  }

  function toggle() {
    if (root.opened) close()
    else open()
  }

  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.barIdentity, direction)
    return false
  }

  // A user-driven refresh gets a fresh retry budget.
  function refresh() {
    retries = 0
    startFetch()
    syncNow()
    maybeFetchTwNames()
  }

  function startFetch() {
    if (fetchProc.running) return
    fetchProc.start(Model.curlCommand(symbols, userAgent, "1d"))
  }

  function handleFetchOutput(text) {
    var raw = String(text || "")
    if (Model.responseTooLarge(raw, fetchProc.responseLimit)) {
      fetchError = "Response from Yahoo Finance too large"
      return
    }
    if (raw.replace(/\s+/g, "") === "") {
      // curl produced nothing (offline, DNS down): keep showing what we had.
      fetchError = "No response from Yahoo Finance"
      scheduleRetry()
      return
    }

    var parsed = Model.parseQuoteLines(raw, symbols)
    if (Model.validCount(parsed) === 0) {
      fetchError = parsed.length ? parsed[0].error : "No data"
      // Nothing better to show yet: surface the per-symbol errors as rows.
      if (quotes.length === 0) quotes = parsed
      if (Model.shouldRetry(parsed)) scheduleRetry()
      return
    }

    quotes = parsed
    lastUpdated = new Date()
    fetchError = ""
    retries = 0
    scheduleCacheSave()
    ensureRates()
    // Fresh quotes deserve fresh charts, unless the cache is under a minute old.
    if (root.opened) ensureChartSeries(true)
  }

  // ---- FX rates for the display currency: one pair per distinct quote
  //      currency, refreshed with every quote refresh (a couple of URLs).
  function ensureRates() {
    var pairs = Model.ratePairs(quotes, displayCurrency)
    if (!pairs.length || ratesProc.running) return
    ratesRequested = pairs
    ratesProc.start(Model.curlCommand(pairs, userAgent, "1d"))
  }

  function handleRatesOutput(text) {
    var raw = String(text || "")
    if (Model.responseTooLarge(raw, ratesProc.responseLimit)) raw = ""
    var fresh = raw.replace(/\s+/g, "") === "" ? {} : Model.parseRateLines(raw, ratesRequested)
    var missing = false
    for (var i = 0; i < ratesRequested.length; i++) if (fresh[ratesRequested[i]] === undefined) missing = true
    if (missing && ratesRetries < 3) {
      ratesRetries++
      ratesRetryTimer.restart()
    } else {
      ratesRetries = 0
    }
    var merged = {}
    for (var k in rates) merged[k] = rates[k]
    for (var f in fresh) merged[f] = fresh[f]
    rates = merged
    scheduleCacheSave()
  }

  function selectCurrency(step) {
    var next = Model.currencyCycle(displayCurrency, currencies, step)
    if (next !== displayCurrency) updateSettings({ currency: next })
  }

  function currencyLabel(quote) {
    if (!quote) return ""
    if (quote.converted) return quote.nativeCurrency + " → " + quote.currency
    return quote.currency
  }

  function scheduleRetry() {
    if (retries >= 3) return
    retries++
    retryTimer.restart()
  }

  // ---- Chart series for the non-1d ranges, fetched for the detail symbol
  //      only. `force` (a quote refresh) refetches unless under a minute old.
  function chartKey(symbol, range) {
    return symbol + "|" + range
  }

  function ensureChartSeries(force) {
    if (view !== "detail" || detailSymbol === "" || activeRange === "1d") return
    var cached = chartCache[chartKey(detailSymbol, activeRange)]
    if (cached && (!force || Date.now() - cached.at < 60000)) return
    startChartFetch()
  }

  function startChartFetch() {
    if (chartProc.running) return
    chartRequestedKey = chartKey(detailSymbol, activeRange)
    chartLoading = true
    chartProc.start(Model.curlCommand([detailSymbol], userAgent, activeRange))
  }

  function handleChartOutput(text) {
    chartLoading = false
    var raw = String(text || "")
    if (Model.responseTooLarge(raw, chartProc.responseLimit)) raw = ""
    var parts = chartRequestedKey.split("|")
    if (raw.replace(/\s+/g, "") !== "") {
      var parsed = Model.parseSeriesLines(raw, [parts[0]])
      var next = {}
      for (var k in chartCache) next[k] = chartCache[k]
      next[chartRequestedKey] = { series: parsed[parts[0]] || [], at: Date.now() }
      chartCache = next
      scheduleCacheSave()
    }
    // Symbol or range moved on while we were fetching: go again.
    if (chartRequestedKey !== chartKey(detailSymbol, activeRange)) Qt.callLater(function() { root.ensureChartSeries(false) })
  }

  // 1d series ride along with the (already converted) quote; other ranges
  // come from the raw chart cache and are converted here.
  function seriesFor(quote) {
    if (!quote) return []
    if (activeRange === "1d") return quote.series || []
    var cached = chartCache[chartKey(quote.symbol, activeRange)]
    return Model.convertSeries(cached ? cached.series : [], Model.rateFor(quote.nativeCurrency || quote.currency, displayCurrency, rates))
  }

  // OHLCV candles (volume context) only ride along with the 1d quote fetch.
  function candlesFor(quote) {
    if (!quote || activeRange !== "1d") return []
    return quote.candles || []
  }

  function analysisFor(quote, series) {
    return Model.technicalSummary(quote, series, candlesFor(quote))
  }

  function selectRange(range) {
    var next = Model.chartRange(range)
    if (next !== activeRange) updateSettings({ chartRange: next })
  }

  // Opens the symbol in stock-hq-app (focuses the running window) and closes the panel.
  function openInApp(symbol) {
    // Not installed or turned off: do nothing, show nothing (plugin runs standalone).
    if (!appAvailable) return false
    var line = Model.appLaunchCommand(symbol, appProbe)
    if (line === "") return false
    if (root.bar && typeof root.bar.run === "function") root.bar.run(line)
    close()
    return true
  }

  function openCursorInApp() {
    if (view === "detail" && detailSymbol !== "") return openInApp(detailSymbol)
    if (view === "list" && cursorIndex >= 0 && cursorIndex < tableQuotes.length) return openInApp(tableQuotes[cursorIndex].symbol)
    return false
  }

  function openQuotePage(symbol) {
    if (root.bar && typeof root.bar.run === "function")
      root.bar.run("xdg-open " + Model.shellQuote(Model.quoteUrl(symbol)))
  }

  function rangeLabel(range) {
    return { "1d": "1D", "5d": "5D", "1mo": "1M", "6mo": "6M", "1y": "1Y" }[range] || range
  }

  function formatStamp(ts, range) {
    if (ts === null || ts === undefined) return ""
    var d = new Date(ts * 1000)
    return formatDate(d, range === "1d" ? "time" : (range === "5d" ? "weekdayTime" : "dayMonth"))
  }

  // A different list (edit, switch, import, gist pull) invalidates the rows
  // shown: rehydrate them from the cache, then fetch. Keyed on the joined
  // string so re-applied-but-identical settings do not trigger a refetch. The
  // chart cache is per symbol, so it stays.
  onSymbolsKeyChanged: {
    quotes = []
    fetchError = ""
    lastUpdated = null
    retries = 0
    cursorIndex = -1
    editingIndex = -1
    cacheLoaded = false
    fetchProc.running = false
    if (view === "detail" && symbols.indexOf(detailSymbol) === -1) view = "list"
    Qt.callLater(function() { root.readCache(); root.startFetch(); root.maybeFetchTwNames() })
  }
  // A switch to zh-TW may need the Taiwan name lists.
  onUiLanguageChanged: maybeFetchTwNames()

  onActiveRangeChanged: if (root.opened) ensureChartSeries(false)
  onDisplayCurrencyChanged: ensureRates()
  onTableQuotesChanged: if (cursorIndex >= tableQuotes.length) cursorIndex = tableQuotes.length - 1

  // Deferred so the first fetch sees the settings BarWidget injects right
  // after this component loads (Loader.onLoaded runs before callLater fires).
  // Storage is made owner-only first (storageProc then loads and fetches), so
  // nothing is read or written before the files are 0600.
  Component.onCompleted: {
    if (Model.fontFamilyIsCustom(fontFamilySetting)) customFontOpen = true
    Qt.callLater(function() { storageProc.running = true })
  }

  FileView {
    id: watchlistsFile
    path: root.watchlistsPath
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.loadWatchlists(text())
    onLoadFailed: root.loadWatchlists("")
  }

  // Writes only. Reads go through cacheReader/twNamesReader: FileView loads a
  // whole file before onLoaded can reject it, and both files are untrusted
  // leftovers (an older release, or anything else that can write the path).
  FileView {
    id: cacheFile
    path: root.cachePath
    preload: false
    blockAllReads: true
    atomicWrites: true
    printErrors: false
  }

  FileView {
    id: twNamesFile
    path: root.twNamesPath
    preload: false
    blockAllReads: true
    atomicWrites: true
    printErrors: false
  }

  function readCache() {
    cacheReader.command = Model.boundedFileReadCommand(root.cachePath, Model.MAX_QUOTE_CACHE_BYTES)
    cacheReader.running = true
  }

  function readTwNames() {
    twNamesReader.command = Model.boundedFileReadCommand(root.twNamesPath, Model.MAX_TW_NAMES_FILE_BYTES)
    twNamesReader.running = true
  }

  Process {
    id: cacheReader
    stdout: StdioCollector { id: cacheReaderOut; waitForEnd: true }
    onExited: {
      var res = Model.parseCommandResult(cacheReaderOut.text)
      root.loadCache(res.code === 0 ? res.output : "")
    }
  }

  Process {
    id: twNamesReader
    stdout: StdioCollector { id: twNamesReaderOut; waitForEnd: true }
    onExited: {
      var res = Model.parseCommandResult(twNamesReaderOut.text)
      root.loadTwNames(res.code === 0 ? res.output : "")
    }
  }

  // Fixed exchange URLs; output is parsed per source and bounded in Model.
  Process {
    id: twNamesProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.handleTwNamesOutput(text)
    }
  }

  Timer {
    id: cacheSaveTimer
    interval: 300
    onTriggered: cacheFile.setText(Model.boundedJson(root.cachePayload(), Model.MAX_QUOTE_CACHE_BYTES))
  }

  // Is stock-hq-app installed? Re-probed each time the panel opens.
  Process {
    id: appProbeProc
    command: Model.appProbeCommand()
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.appProbe = Model.parseAppProbe(text)
    }
  }


  Process {
    id: storageProc
    command: Model.privateStorageCommand([root.cacheDir, root.watchlistsDir], [root.watchlistsPath, root.cachePath, root.twNamesPath])
    onExited: Qt.callLater(function() { watchlistsFile.reload(); root.readCache(); root.readTwNames(); root.startFetch() })
  }

  // An export holds the same private lists: Model.exportCommand writes a
  // verified 0600 file of ours and never reuses a foreign target.
  StdinProcess {
    id: exportProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.handleExportResult(text)
    }
  }

  Process {
    id: exportSelectProc
    command: ["omarchy-file-select", "--title", root.tr("settings.exportDialogTitle", "Choose Stock HQ export folder"), "--directory"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.selectedExportPath = String(text || "").trim()
    }
    onExited: function(exitCode) {
      if (exitCode === 0 && root.selectedExportPath !== "") root.handleSelectedExportPath(root.selectedExportPath)
      else root.fileDialogState = Model.settingsMessage("exportCancelled")
    }
  }

  Process {
    id: importSelectProc
    command: ["omarchy-file-select", "--title", root.tr("settings.importDialogTitle", "Import Stock HQ JSON"), "--extensions", "json"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.selectedImportPath = String(text || "").trim()
    }
    onExited: function(exitCode) {
      if (exitCode === 0 && root.selectedImportPath !== "") root.handleSelectedImportPath(root.selectedImportPath)
      else root.fileDialogState = Model.settingsMessage("importCancelled")
    }
  }

  Process {
    id: importReadProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.importWatchlistsText(text)
    }
  }

  StdinProcess {
    id: fetchProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.handleFetchOutput(text)
    }
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        // curl's own message ("Could not resolve host…") beats a generic one,
        // but only while we are in an error state.
        var message = String(text || "").split("\n")[0].replace(/^curl:\s*\(\d+\)\s*/, "").trim()
        if (message !== "" && root.fetchError !== "" && root.validCount === 0) root.fetchError = message
      }
    }
  }

  StdinProcess {
    id: chartProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.handleChartOutput(text)
    }
  }

  StdinProcess {
    id: ratesProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.handleRatesOutput(text)
    }
  }

  Timer {
    id: retryTimer
    interval: 2500
    onTriggered: root.startFetch()
  }

  Timer {
    id: ratesRetryTimer
    interval: 2500
    onTriggered: root.ensureRates()
  }

  Timer {
    id: refreshTimer
    interval: root.refreshMinutes * 60 * 1000
    running: true
    repeat: true
    onTriggered: root.refresh()
  }


  onViewChanged: maybeProbeAgents()

  Process {
    id: installedProbe
    onExited: function(exitCode) { Qt.callLater(function() { root.handleInstalledProbe(exitCode) }) }
  }

  Process {
    id: defaultAgentProbe
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var out = text
        Qt.callLater(function() { root.handleDefaultAgentProbe(out) })
      }
    }
  }

  GistSync {
    id: gist
    gistId: root.gistId
    gistFile: root.gistFile
    watchlists: root.watchlists
    // A web edit replaces the lists; the active one stays selected when it still exists.
    onRemoteChanged: function(lists) { root.persistWatchlists(lists, root.activeWatchlist, true) }
    onCreated: function(id) { root.updateSettings({ gistId: id }) }
  }

  AgentRunner {
    id: agent
    command: root.agentCommand
    blocked: screenerJob.agentRunning
  }

  ScreenerJob {
    id: screenerJob
    command: root.screenerCommand
    dataDir: root.watchlistsDir
    userAgent: root.userAgent
    busyElsewhere: agent.running
    onPhaseChanged: if (phase === "preview" && root.screenerListDraft === "")
      root.screenerListDraft = Model.screenerListName(resultName, prompt, root.watchlists.map(function(w) { return w.name }))
  }

  readonly property alias gistSync: gist
  readonly property alias agentRunner: agent
  readonly property alias screener: screenerJob

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(Math.round(950 * root.fontScale)))
    contentHeight: panel.fittedContentHeight(content.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      blocked: root.editing
      // Esc steps back from a symbol to the table before it closes the panel.
      onCloseRequested: (root.view === "detail" || root.view === "settings" || root.view === "screener") ? root.showList() : root.close()
      onActivateRequested: root.activateCursor()
      onMoveRequested: function(dx, dy) {
        if (dy !== 0) root.moveCursor(dy)
        else if (dx < 0 && root.view === "detail") root.showList()
      }
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(text, modifiers) { if (text === "o") root.openCursorInApp() }

      // Text fields live inside these pages. Loader.active destroys them when
      // the panel is closed or the other page is showing. visible: false would
      // leave the QQuickTextInput, and its clipboard slot, in the shell.
      Component {
        id: quoteTablePage
        QuoteTable {
          width: tableLoader.width
          stocks: root
          maxHeight: root.maxContentHeight
        }
      }

      Component {
        id: detailPage
        Flickable {
          width: detailLoader.width
          height: Math.min(detailColumn.implicitHeight, root.maxContentHeight)
          contentWidth: width
          contentHeight: detailColumn.implicitHeight
          Component.onCompleted: contentY = 0
          Component.onDestruction: root.editing = false
          clip: true
          interactive: contentHeight > height
          boundsBehavior: Flickable.StopAtBounds
          ScrollBar.vertical: ScrollBar { policy: interactive ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }

          DetailView {
            id: detailColumn
            width: parent.width - (parent.interactive ? Style.space(10) : 0)
            stocks: root
          }
        }
      }

      Column {
        id: content
        width: parent.width
        spacing: 0

        // Do not bind height to item.height. An explicit Loader height resizes
        // the loaded Column to that value; before layout that value is 0, so
        // the quote table, gear and settings page collapse into an empty frame.
        // With only width set, the Loader follows the item's implicit height,
        // including error rows when quotes cannot be fetched.
        Loader {
          id: tableLoader
          width: parent.width
          active: Model.listPageLive(root.opened, root.view)
          visible: active
          sourceComponent: quoteTablePage
          onActiveChanged: if (!active) root.editing = false
        }

        Loader {
          id: detailLoader
          width: parent.width
          active: Model.detailPageLive(root.opened, root.view)
          visible: active
          sourceComponent: detailPage
          onActiveChanged: if (!active) root.editing = false
        }

        Loader {
          id: settingsLoader
          width: parent.width
          active: Model.settingsPageLive(root.opened, root.view)
          visible: active
          sourceComponent: settingsPage
          onActiveChanged: if (!active) root.editing = false
        }

        Loader {
          id: screenerLoader
          width: parent.width
          active: Model.screenerPageLive(root.opened, root.view)
          visible: active
          sourceComponent: screenerPage
          onActiveChanged: if (!active) root.editing = false
        }
      }

      Component {
        id: screenerPage
        ScreenerView {
          width: screenerLoader.width
          stocks: root
        }
      }

      Component {
        id: settingsPage
        Flickable {
          width: settingsLoader.width
          height: Math.min(settingsColumn.implicitHeight, root.maxContentHeight)
          contentWidth: width
          contentHeight: settingsColumn.implicitHeight
          Component.onCompleted: contentY = 0
          Component.onDestruction: root.editing = false
          clip: true
          interactive: contentHeight > height
          boundsBehavior: Flickable.StopAtBounds
          ScrollBar.vertical: ScrollBar { policy: interactive ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }

          SettingsView {
            id: settingsColumn
            width: parent.width - (parent.interactive ? Style.space(10) : 0)
            stocks: root
          }
        }
      }

      Rectangle {
        z: -1
        width: parent.width
        height: content.height
        visible: root.hasTheme && root.surfaceColor != "transparent"
        color: root.surfaceColor
      }
    }
  }
}
