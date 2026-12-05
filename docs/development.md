# Development Guide

> Back to [README](../README.md) · [繁體中文說明](README.zh-TW.md)

## Running Tests & Validation

From the repository root:

```sh
# Full Node + offscreen Qt test suite (includes qmllint & QML compilation checks)
node --test test/*.test.js

# Standalone QML linting against Omarchy's shell modules
/usr/lib/qt6/bin/qmllint -I /usr/share/omarchy/shell *.qml

# Omarchy plugin manifest & packaging validation
omarchy plugin validate "$PWD"
```

### Test Requirements

- **Node.js 18+**: runs unit tests for `Model.js`, real-`sh` / real-`curl` process bounds, export permissions, i18n catalog checks, and screener pipelines.
- **Qt 6 (`qmllint`, `qmltestrunner` under `/usr/lib/qt6/bin/`)**: runs offscreen QML compilation, `TextField` lifecycle, `ScreenerView` plain-text safety, zh-TW rendering, and preview screenshot tests.
- **Fixtures**: `test/fixtures/fake-agent-*.sh` simulate valid, malformed, fenced, oversized, silent, and symlinked agent runs for `watchlist.json` and `report.md`.
- **Two-UID container tests**: Two staging-replacement tests in `test/export-permissions.test.js` require root + `runuser` on Linux and skip automatically otherwise. See [review-followup-14295.md](review-followup-14295.md) for details.

## Local Install & Shell Reload

```sh
# Install a copy into ~/.config/omarchy/plugins/io.github.siygle.stock-hq/
omarchy plugin add "$PWD" --enable

# Or sync working tree changes into an existing local copy
rsync -a --delete --exclude .git ./ ~/.config/omarchy/plugins/io.github.siygle.stock-hq/

# Reload plugins (or restart the shell if QML is cached)
omarchy-shell shell reloadPlugins
omarchy restart shell

# Inspect runtime shell logs
qs log -p /usr/share/omarchy/shell --tail 100
```

> Note: `omarchy plugin add "$PWD"` copies files into `~/.config/omarchy/plugins/`. QML files are cached per shell process, so reload plugins or restart the shell after edits.

## Architecture Overview

- **`Model.js`**: Pure JavaScript logic independent of QML (quote/chart parsing, formatting, FX conversion, chart geometry, watchlists, technical indicators, table sorting, i18n catalogs, TWSE/TPEx short names, Gist/export/agent/screener commands & validation). Directly testable under Node.js.
- **`BarWidget.qml`**: Scrolling ticker tape on the Omarchy bar.
- **`Panel.qml`**: Top-level panel state, persistence (`watchlists.json`, `cache.json`, `tw-names.json`), shared `Strings` i18n instance, agent provider probing, and IPC handlers.
- **Views**:
  - `QuoteTable.qml`: Multi-watchlist dense quotes table.
  - `DetailView.qml`: Symbol chart, technical notes, stats, and local AI quick-take view.
  - `ScreenerView.qml`: Prompt-to-watchlist form, live log, and preview/selection UI.
  - `SettingsView.qml`: Language, theme, font, size, AI provider, refresh interval, and export/import controls.
  - `SeriesCanvas.qml`, `RangeBar.qml`, `Chip.qml`, `Strings.qml`: Shared UI components and catalog loader.
- **Background Runners**:
  - `StdinProcess.qml`: Feeds sensitive payloads over `stdin` instead of `argv`.
  - `GistSync.qml`: GitHub Gist pull/push/create wrapper via `gh`.
  - `AgentRunner.qml`: Single-symbol local AI quick-take runner.
  - `ScreenerJob.qml`: Background prompt-watchlist job lifecycle (`running` → `reading` → `saving` → `verifying` → `preview` → `added`).
- **`i18n/`**: Flat JSON translation catalogs (`en.json`, `zh-TW.json`).

## Local AI commands and safety

The user-facing README only summarizes this. These are the built-in command lines and work-folder rules as of plugin `0.6.0`.

Prompts are always passed on `stdin`, never on process `argv`. Pick `Claude`, `Codex`, or `Custom` in Settings (`agentProvider`). That setting is local to this plugin and does not change the system default agent.

### Built-in commands

- **Claude**
  - Quick take: `["claude", "-p", "--allowedTools=WebSearch,WebFetch"]`
  - Watchlist from prompt: `["claude", "-p", "--restricted", "--strict-mcp-config", "--tools=WebSearch,WebFetch,Write", "--allowedTools=WebSearch,WebFetch,Write"]`
    - `--restricted` confines file writes to the private work folder and ignores user and project settings.
    - `--strict-mcp-config` skips user MCP servers.
    - `--tools` limits built-in tools to web search, fetch, and write.
- **Codex**
  - Quick take: `["codex", "--search", "exec", "--sandbox", "read-only", "--skip-git-repo-check", "-"]`
  - Watchlist from prompt: `["codex", "--search", "exec", "--sandbox", "workspace-write", "--skip-git-repo-check", "-"]`

When `agentProvider` is `custom`, `agentCommand` is used for quick takes and `screenerCommand` (or `agentCommand` if that is unset) is used for prompt-generated watchlists. The custom command must be able to read the prompt from stdin and, for the screener, write files in the current working directory.

### Work folders, limits, and validation

Watchlist-from-prompt jobs run in a fresh `0700` work folder (`~/.local/share/omarchy-stock-hq/screener/<job-id>/`) under a 600-second `timeout` supervisor. A timed-out job reports `Agent timed out`. The agent's combined stdout/stderr is hard-capped at 256 KiB at the process level (through the same `head -c` wrapper as quick takes), so one endless progress line cannot grow the job's `SplitParser` buffer; the result file it writes is validated separately.

Quick takes run in the private agent cache folder under a 600-second `timeout` supervisor (status `timed out`), with stdout and stderr capped at 256 KiB by the wrapper itself; the runner also caps the in-memory answer at that size, stops the agent when it is reached, and keeps and saves what fit, marked as cut short. Saved answers are read back through a `head -c`-bounded command (symlinks refused), so an oversized cache file left by an earlier release is bounded at the source rather than buffered whole. Saving one renames a fresh file over the old one and never reads the file it replaces. Only the newest 24 answers are kept, both on disk and in the session, and the directory is trimmed to that on startup. The answer is rendered as Markdown only after images (`![...]`) and raw HTML (`<`) are neutralized, so showing it never fetches a remote resource; clicking a link opens only `http(s)` URLs. The status line that names the prompt is plain text, and a prompt name that is not a built-in preset is stripped of markup characters before it is shown.

Agent output is treated as untrusted:

- `watchlist.json` must be at most 256 KB. Optional `report.md` must be at most 1 MB. Symlinks are refused.
- Every symbol is normalized and checked against allowed markets: `US`, `TW`, `TWO`, `HK`, `JP` (including post-2024 alphanumeric codes such as `285A.T`), `KR`, `KQ`, `SS`, `SZ`, `SG`, `TH`, `ID`, `MY`, and `AU`.
- Source URLs must be `https`. Credentials and token-like query parameters are stripped.
- External strings are rendered as plain text.

Saved results and reports live under `~/.local/share/omarchy-stock-hq/reports/` (`0600`). Successful quick takes are cached under `~/.cache/omarchy-stocks/agent/` (or `$XDG_CACHE_HOME/omarchy-stocks/agent/`), at most 24 files. Quote and chart cache is `~/.local/state/omarchy-stock-hq/cache.json` (read and written at most 2 MiB, chart series capped). Taiwan short names are cached in `~/.local/state/omarchy-stock-hq/tw-names.json` and read through the same bounded command, so a file larger than the parser's own cap is never loaded whole.
