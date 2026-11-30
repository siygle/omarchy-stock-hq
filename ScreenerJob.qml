import QtQuick
import Quickshell.Io
import "Model.js" as Model

// "Watchlist from prompt": runs the configured agent once, in the
// background, in a fresh private work folder
// (~/.local/share/omarchy-stock-hq/screener/<id>/, 0700). The theme reaches
// the agent on stdin and as instructions.md in that folder, never on argv.
// The agent must write watchlist.json (and report.md when asked); stdout is
// only a progress log. The result is read with a size cap, validated by
// Model.parseScreenerResult, saved as a 0600 sidecar under reports/, then
// each symbol is checked against Yahoo for the preview.
//
// Lives in Panel.qml next to AgentRunner, outside the page Loaders, so a job
// keeps running while the panel is closed or another page is showing.
Item {
  id: job
  visible: false

  property var command: Model.SCREENER_DEFAULT_COMMAND
  // ~/.local/share/omarchy-stock-hq
  property string dataDir: ""
  property string userAgent: "omarchy-stock-hq"
  // The per-symbol agent is running: only one agent process at a time.
  property bool busyElsewhere: false

  // idle | running | reading | saving | verifying | preview | failed | cancelled | added
  property string phase: "idle"
  property string jobId: ""
  property string workDir: ""
  property string prompt: ""
  property int limit: Model.SCREENER_DEFAULT_MAX_ITEMS
  property bool wantReport: false
  property double startedAt: 0
  property double finishedAt: 0
  property double now: Date.now()
  property var log: []
  property string error: ""
  property bool cancelRequested: false

  property string resultName: ""
  property var rows: []
  property var warnings: ({})
  property int found: 0
  property bool retried: false
  property string sidecarPath: ""
  property string reportPath: ""
  property string reportNote: ""
  property string addedName: ""

  property var verifyQueue: []
  property var verifyBatch: []

  readonly property string reportsDir: Model.screenerReportsDir(dataDir)
  readonly property bool agentRunning: agentProc.running
  readonly property bool busy: phase === "running" || phase === "reading" || phase === "saving" || phase === "verifying"
  readonly property bool hasResult: phase === "preview" || phase === "verifying" || phase === "added"
  readonly property int checkedCount: Model.screenerCheckedSymbols(rows).length
  readonly property string elapsed: startedAt > 0 ? Model.formatElapsed(((busy ? now : finishedAt) - startedAt) / 1000) : ""

  // Returns "" when the job started, otherwise why it did not.
  function start(text, maxItems, report) {
    if (busy) return "A prompt watchlist is already being generated"
    if (busyElsewhere || agentProc.running) return "The agent is busy with another run; wait for it or cancel it"
    var theme = Model.screenerPromptText(text)
    if (theme === "") return "Type a theme first"
    var id = Model.screenerJobId(new Date())
    var dir = Model.screenerWorkDir(dataDir, id)
    if (dir === "") return "No private data folder"
    jobId = id
    workDir = dir
    prompt = theme
    limit = Model.screenerMaxItems(maxItems)
    wantReport = report === true
    log = []
    error = ""
    rows = []
    warnings = ({})
    found = 0
    retried = false
    resultName = ""
    sidecarPath = ""
    reportPath = ""
    reportNote = ""
    addedName = ""
    cancelRequested = false
    startedAt = Date.now()
    finishedAt = 0
    now = startedAt
    phase = "running"
    agentProc.start(Model.screenerStartCommand(command,
      Model.screenerInstructions({ prompt: theme, limit: limit, report: wantReport, dir: dir }), dir))
    return ""
  }

  function cancel() {
    if (phase === "running" && agentProc.running) {
      cancelRequested = true
      agentProc.running = false
    } else if (phase === "verifying") {
      // Stop checking; rows not checked yet become "error" (still included).
      verifyQueue = []
      verifyProc.running = false
      finishVerify()
    }
  }

  // Back to the prompt page. Saved sidecar/report files stay on disk.
  function reset() {
    if (busy) return
    phase = "idle"
    rows = []
    log = []
    error = ""
  }

  function fail(message) {
    error = message
    finishedAt = Date.now()
    phase = cancelRequested ? "cancelled" : "failed"
  }

  function finishAgent(exitCode) {
    if (phase !== "running") return
    var message = Model.screenerExitError(exitCode, cancelRequested, Model.screenerArgv(command))
    if (message !== "") return fail(message)
    phase = "reading"
    readProc.command = Model.screenerReadCommand(workDir)
    readProc.running = true
  }

  function handleRead(text) {
    if (phase !== "reading") return
    var read = Model.parseCommandResult(text)
    if (read.code !== 0) return fail(Model.screenerReadError(read.code) + " — work folder kept: " + workDir)
    var parsed = Model.parseScreenerResult(read.output, limit)
    if (!parsed.ok) return fail("Result rejected: " + parsed.error + " — work folder kept: " + workDir)
    resultName = parsed.name
    warnings = parsed.warnings
    found = parsed.found
    rows = Model.screenerRows(parsed.items)
    phase = "saving"
    var sidecar = Model.screenerSidecarText({ at: startedAt, prompt: prompt, limit: limit }, parsed)
    saveProc.start(Model.screenerSaveCommand(workDir, reportsDir, Model.screenerReportBase(jobId, parsed.name), sidecar, wantReport))
  }

  function handleSave(text) {
    if (phase !== "saving") return
    var saved = Model.parseScreenerSave(text)
    if (!saved.ok) return fail("Could not save the result: " + saved.error)
    sidecarPath = saved.jsonPath
    reportPath = saved.reportPath
    reportNote = saved.reportNote
    phase = "verifying"
    verifyQueue = Model.screenerBatches(rows)
    nextVerify()
  }

  function nextVerify() {
    if (!verifyQueue.length && !retried) {
      // Contract §5: retry anything that is not a definite answer once.
      retried = true
      verifyQueue = Model.screenerBatches(rows, "error")
    }
    if (!verifyQueue.length) return finishVerify()
    var queue = verifyQueue.slice()
    verifyBatch = queue.shift()
    verifyQueue = queue
    verifyProc.start(Model.curlCommand(verifyBatch, userAgent, "1d"))
  }

  function handleVerify(text) {
    if (phase !== "verifying") return
    var raw = String(text || "")
    var noResponse = raw.replace(/\s+/g, "") === "" || Model.responseTooLarge(raw, verifyProc.responseLimit)
    rows = Model.applyScreenerQuotes(rows, verifyBatch, raw, noResponse)
    nextVerify()
  }

  function finishVerify() {
    var out = []
    for (var i = 0; i < rows.length; i++) {
      var row = {}
      for (var k in rows[i]) row[k] = rows[i][k]
      if (row.yahooStatus === "pending") row.yahooStatus = "error"
      out.push(row)
    }
    rows = out
    finishedAt = Date.now()
    phase = "preview"
  }

  function setChecked(index, checked) {
    if (index < 0 || index >= rows.length) return
    var out = rows.slice()
    var row = {}
    for (var k in out[index]) row[k] = out[index][k]
    row.include = checked === true
    out[index] = row
    rows = out
  }

  function setAllChecked(checked) {
    rows = rows.map(function(r) {
      var row = {}
      for (var k in r) row[k] = r[k]
      row.include = checked === true
      return row
    })
  }

  function markAdded(name) {
    addedName = name
    phase = "added"
  }

  StdinProcess {
    id: agentProc
    stdout: SplitParser {
      onRead: function(line) { job.log = Model.screenerLogAppend(job.log, line) }
    }
    // Let the last buffered lines land before the run is closed out.
    onExited: function(exitCode) { finishTimer.exitCode = exitCode; finishTimer.restart() }
  }

  Timer {
    id: finishTimer
    property int exitCode: 0
    interval: 150
    onTriggered: job.finishAgent(exitCode)
  }

  Timer {
    interval: 1000
    repeat: true
    running: job.busy
    onTriggered: job.now = Date.now()
  }

  Process {
    id: readProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: job.handleRead(text)
    }
  }

  StdinProcess {
    id: saveProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: job.handleSave(text)
    }
  }

  StdinProcess {
    id: verifyProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: job.handleVerify(text)
    }
  }
}
