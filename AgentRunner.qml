import QtQuick
import Quickshell
import Quickshell.Io
import "Model.js" as Model

// Runs the configured agent CLI on one symbol at a time in the background,
// streams its stdout into `results[SYMBOL].output`, and keeps the latest
// answer per symbol under ~/.cache/omarchy-stocks/agent/<SYMBOL>.md so it
// survives a shell restart. The run is bounded by Model.agentCommand (wall
// time and output bytes); an answer that reaches MAX_AGENT_OUTPUT_BYTES is
// stopped, kept as far as it got, and marked truncated. Only the newest
// MAX_AGENT_CACHE_FILES answers are kept, on disk and in `results`.
Item {
  id: runner
  visible: false

  property var command: Model.DEFAULT_AGENT_COMMAND
  // A prompt-watchlist job owns the agent: one agent process at a time.
  property bool blocked: false
  readonly property string cacheDir: {
    var base = Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")
    return base + "/omarchy-stocks/agent"
  }

  // SYMBOL -> { status: running|done|error|cancelled|timeout|saved, output, bytes, truncated, prompt, at, exitCode }
  property var results: ({})
  property string runningSymbol: ""
  property string readerSymbol: ""
  property bool cancelRequested: false
  property double now: Date.now()
  readonly property bool running: agentProc.running

  function setResult(symbol, patch) {
    var next = {}
    for (var k in results) next[k] = results[k]
    var entry = {}
    var prev = results[symbol] || {}
    for (var p in prev) entry[p] = prev[p]
    for (var q in patch) entry[q] = patch[q]
    next[symbol] = entry
    // Visited answers stay only up to the on-disk quota. The open symbol and
    // a run still streaming are pinned, so closing one view frees its answer.
    results = Model.agentCacheEvict(next, [symbol, runningSymbol], Model.MAX_AGENT_CACHE_FILES)
  }

  function resultFor(symbol) {
    return symbol ? (results[symbol] || null) : null
  }

  function elapsedFor(symbol) {
    var r = resultFor(symbol)
    return r && r.at ? Model.formatElapsed((now - r.at) / 1000) : ""
  }

  // Returns false when another run is in flight.
  function run(quote, promptName, template) {
    if (!quote || agentProc.running || blocked) return false
    var symbol = quote.symbol
    var prompt = Model.agentPrompt(template, quote)
    runningSymbol = symbol
    cancelRequested = false
    now = Date.now()
    setResult(symbol, { status: "running", output: "", bytes: 0, truncated: false, prompt: promptName, at: now, exitCode: null })
    agentProc.start(Model.agentCommand(command, prompt, cacheDir))
    return true
  }

  function cancel() {
    if (!agentProc.running) return
    cancelRequested = true
    agentProc.running = false
  }

  // Loads the saved answer for `symbol` unless this session already has one.
  // The read goes through a `head -c`-capped command, not a bare FileView, so
  // an oversized cache file left by a release from before the output cap is
  // bounded at the source instead of being buffered whole.
  function loadCached(symbol) {
    if (!symbol || results[symbol] || reader.running) return
    readerSymbol = symbol
    reader.command = Model.agentCacheReadCommand(cacheDir, symbol)
    reader.running = true
  }

  function finish(exitCode) {
    var symbol = runningSymbol
    if (symbol === "") return
    var r = results[symbol] || {}
    // A truncated answer was stopped on purpose; keep what fit.
    var status = r.truncated ? "done"
      : cancelRequested ? "cancelled"
      : exitCode === 0 ? "done"
      : exitCode === 124 ? "timeout"
      : "error"
    setResult(symbol, { status: status, exitCode: exitCode })
    if (status === "done" && String(r.output || "").replace(/\s+/g, "") !== "") {
      // Rename a fresh file over the old one. FileView.setText would load the
      // replaced file first, which is exactly the unbounded read a save must
      // not do.
      writer.start(Model.agentCacheWriteCommand(cacheDir, symbol,
        Model.agentFileText({ prompt: r.prompt, at: r.at }, r.output)))
    }
    runningSymbol = ""
  }

  StdinProcess {
    id: agentProc
    stdout: SplitParser {
      onRead: function(line) {
        var r = runner.results[runner.runningSymbol]
        if (!r || r.truncated) return
        var next = Model.agentOutputAppend(r.output, r.bytes, line)
        if (next.over) {
          runner.setResult(runner.runningSymbol, { truncated: true })
          agentProc.running = false
          return
        }
        runner.setResult(runner.runningSymbol, { output: next.output, bytes: next.bytes })
      }
    }
    // Let the last buffered lines land before the run is closed out.
    onExited: function(exitCode) { finishTimer.exitCode = exitCode; finishTimer.restart() }
  }

  Timer {
    id: finishTimer
    property int exitCode: 0
    interval: 150
    onTriggered: runner.finish(exitCode)
  }

  Timer {
    interval: 1000
    repeat: true
    running: agentProc.running
    onTriggered: runner.now = Date.now()
  }

  Process {
    id: reader
    stdout: StdioCollector { id: readerOut; waitForEnd: true }
    onExited: function(exitCode) {
      var symbol = runner.readerSymbol
      runner.readerSymbol = ""
      if (symbol === "" || runner.results[symbol]) return
      // A missing cache (exit 4), a refused symlink/non-file (exit 3), or any
      // read error just leaves the symbol unanswered.
      var res = Model.parseCommandResult(readerOut.text)
      if (res.code !== 0) return
      var parsed = Model.parseAgentFile(Model.truncateUtf8(res.output, Model.MAX_AGENT_CACHE_BYTES))
      runner.setResult(symbol, { status: "saved", output: parsed.output, prompt: parsed.prompt, at: parsed.at, exitCode: 0 })
    }
  }

  // Writes one answer, then drops cache files past the quota. Both are
  // bounded in the child; neither reads an existing file into this process.
  // `prunes` counts finished writes plus one for startup; the pruner starts
  // once per count. Its command is fixed, so a running prune is never
  // retargeted, and a write that finishes during a prune is caught up after.
  property int prunes: 1

  StdinProcess {
    id: writer
    onExited: runner.prunes++
  }

  Process {
    id: pruner
    property int started: 0
    command: Model.agentCachePruneCommand(runner.cacheDir, Model.MAX_AGENT_CACHE_FILES)
    Component.onCompleted: Qt.callLater(function() { if (!running) { started = runner.prunes; running = true } })
    onRunningChanged: if (!running && started < runner.prunes) { started = runner.prunes; running = true }
  }
}
