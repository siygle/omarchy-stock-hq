# Omarchy Stock HQ

**English** · [繁體中文](docs/README.zh-TW.md) · [Development Guide](docs/development.md)

> Forked from [5d0tal1gat0r/omarchy-stocks](https://github.com/5d0tal1gat0r/omarchy-stocks). Credit for the original ticker tape goes to the upstream author — see [Credits](#credits--license).

**A stock ticker tape, dense quotes table, and symbol research panel for the Omarchy bar** — standalone, zero API keys required.

Current version: [`0.7.0`](manifest.json) · Plugin ID: `io.github.siygle.stock-hq`

![Quotes table and symbol detail view side by side](preview.png)

---

## Features

- **Bar Ticker Tape**: Scrolls your active watchlist right on the Omarchy bar with theme-matched gain/loss colors (e.g. `AAPL 305.59 ▲0.42%`). Supports `compact` mode (symbol + change % only), hover/right-click pause, and middle-click instant refresh.
- **Multi-Watchlist Quotes Table**: Click the ticker to open a keyboard-friendly table with multiple watchlists (`+ List`, rename, delete, export/import, and GitHub Gist sync). Sortable columns include price, change, change %, day range bar, opening gap, day span, 52-week position, distance off 52-week high, volume, 1D sparkline, and last trade time, plus live currency conversion (`Native`, `USD`, `EUR`, `GBP`, `JPY`, `CHF`).
- **Symbol Detail View**: View `1D` / `5D` / `1M` / `6M` / `1Y` charts with SMA20 and recent support/resistance overlays, plain-language technical notes (trend, SMA20/50, RSI14, support/resistance, volume), full quote stats, and a direct Yahoo Finance link.
- **Local AI Quick Take**: Run your local AI CLI (`Claude`, `Codex`, or a custom command) directly from the detail view using built-in presets (`Quick take`, `Technical`, `News & catalysts`) or custom prompts. Responses stream live and are cached per symbol.
- **Watchlist from Prompt (`+ From prompt`)**: Enter a research theme (e.g. *Taiwan AI server cooling supply chain*) and let your local AI CLI research relevant stocks or ETFs in the background, validate every ticker against Yahoo Finance, preview and check/uncheck rows, and add them as a brand-new watchlist without touching existing lists. Optionally generates a full Markdown research report.
- **AI Provider Picker (`Claude` / `Codex` / `Custom`)**: Automatically detects installed Omarchy agents (`omarchy-default-agent --installed`) in Settings and switches providers for this plugin without modifying your system default agent.
- **Bilingual UI (English & Traditional Chinese) + Taiwan Short Names**: Follows Omarchy's system language by default, or switches independently in Settings (`Follow system`, `English`, `繁體中文`). In `zh-TW`, `.TW` and `.TWO` symbols display official TWSE/TPEx Traditional Chinese short names (e.g. `2330.TW` 台積電, `6488.TWO` 環球晶) while preserving Yahoo's English names in stored files and AI prompts.
- **Global & Asian Markets, No API Key**: Fetches quotes and FX rates from Yahoo Finance with local caching for instant startup. Supports Asian market shorthand such as `TW:2330` → `2330.TW`, `TWO:6488` → `6488.TWO`, `HK:0700` → `0700.HK`, `JP:7203` → `7203.T`, `KR:005930` → `005930.KS`, `SH:600519` → `600519.SS`, `SZ:000001` → `000001.SZ`, `SG:D05` → `D05.SI`, and `AU:BHP` → `BHP.AX`.
- **Optional Companion App ([stock-hq-app](https://github.com/siygle/stock-hq-app))**: If installed, press `o` or click `Open in app ↗ (o)` to jump into deep single-symbol research (interactive candlesticks, indicators, follow-up AI chat). Completely hidden when not installed.

### Screenshots

![Quotes table with sortable columns, range bars, and 1D sparklines](preview-table.png)

*Quotes table (early preview; newer versions add watchlist chips, `+ From prompt`, `⚙` Settings, and `⟳` Refresh).*

![Symbol detail view with chart, stats, and local AI analysis](preview-detail.png)

*Symbol detail view with range chart, technical summary, key stats, and local AI panel.*

---

## Installation

```sh
omarchy plugin add https://github.com/siygle/omarchy-stock-hq.git --enable
```

The plugin ID `io.github.siygle.stock-hq` coexists with upstream `io.github.5d0tal1gat0r.stocks` without overwriting it.

Optional tools:
- [`gh`](https://cli.github.com) CLI (authenticated via `gh auth login`): GitHub Gist watchlist sync
- Local AI CLI (`claude`, `codex`, or custom): symbol quick takes and prompt-generated watchlists

Move the ticker to another bar section (default is `center`):

```sh
omarchy bar move io.github.siygle.stock-hq --section right
```

Remove the plugin:

```sh
omarchy plugin remove io.github.siygle.stock-hq
```

---

## Controls & Navigation

| Area | Action | Result |
|---|---|---|
| Ticker tape | Left-click | Open / close panel |
| Ticker tape | Middle-click | Refresh quotes now |
| Ticker tape | Right-click / Hover | Pause or resume scrolling |
| Quotes table | Click row, or `j` / `k` + `Enter` | Open symbol detail view |
| Quotes table | Click column header | Sort (descending → ascending → watchlist order; `Symbol` starts ascending) |
| Quotes table | Right-click column header | Restore watchlist order |
| Quotes table | Watchlist chips / `+ List` | Switch or create a watchlist |
| Quotes table | `+ From prompt` | Generate a new watchlist from a research prompt |
| Quotes table | Hover row → `✎` / `×` | Edit or remove symbol |
| Quotes table | `Native ⇄` / `USD ⇄` | Cycle display currency (right-click cycles backward) |
| Quotes table | `⟳` / `⚙` | Refresh quotes / open Settings (language, theme, font, size, AI provider, refresh interval, export/import) |
| Quotes table | `Create sync gist` / `Sync` | Sync watchlists with a private GitHub Gist |
| Detail view | `1D` `5D` `1M` `6M` `1Y` | Switch chart range and technical analysis window |
| Detail view | AI presets / custom input | Run local AI analysis (`Cancel` stops a running job) |
| Detail view | `Esc` or `h` | Return to quotes table |
| Table / Detail | `o` or `Open in app ↗ (o)` | Open symbol in `stock-hq-app` (only shown when installed) |

---

## Feature Details

### Watchlists, Export/Import & Gist Sync

- Watchlists are stored in `~/.local/share/omarchy-stock-hq/watchlists.json` (`0600`) and reload automatically on save.
- **Export / Import** from `⚙` Settings writes verified `0600` private JSON files without overwriting foreign or symlinked targets.
- **Gist Sync** uses your signed-in `gh` CLI to sync with a private gist (payload passed via `stdin`, never `argv`). Set an existing gist with:
  ```sh
  omarchy bar set io.github.siygle.stock-hq gistId https://gist.github.com/<you>/<id>
  ```
- Limits: up to 50 watchlists, 200 symbols per list, 32-char symbols, 80-char list names, and 256 KB per file.

### Local AI Analysis & Watchlist from Prompt

Pick `Claude`, `Codex`, or `Custom` in `⚙` Settings (`agentProvider`). Built-in providers run safely with prompts passed via `stdin` (never `argv`):

- **Claude**:
  - Quick take: `["claude", "-p", "--allowedTools=WebSearch,WebFetch"]`
  - Watchlist from prompt: `["claude", "-p", "--restricted", "--strict-mcp-config", "--tools=WebSearch,WebFetch,Write", "--allowedTools=WebSearch,WebFetch,Write"]` (`--restricted` confines file writes to the private work folder and ignores user/project settings; `--strict-mcp-config` skips user MCP servers; `--tools` limits built-in tools to web search/fetch and write).
- **Codex**:
  - Quick take: `["codex", "--search", "exec", "--sandbox", "read-only", "--skip-git-repo-check", "-"]`
  - Watchlist from prompt: `["codex", "--search", "exec", "--sandbox", "workspace-write", "--skip-git-repo-check", "-"]`

Watchlist-from-prompt jobs run in a fresh `0700` work folder (`~/.local/share/omarchy-stock-hq/screener/<job-id>/`) under a `600`-second `timeout` supervisor. Agent output (`watchlist.json` ≤ 256 KB, optional `report.md` ≤ 1 MB) is treated as untrusted: symlinks are refused, every symbol is normalized and validated against allowed markets (`US`, `TW`, `TWO`, `HK`, `JP` including post-2024 alphanumeric codes like `285A.T`, `KR`, `KQ`, `SS`, `SZ`, `SG`, `TH`, `ID`, `MY`, `AU`), non-HTTPS or credential-bearing source URLs are stripped, and all strings render as plain text. Saved results and reports live under `~/.local/share/omarchy-stock-hq/reports/` (`0600`).

Custom commands (`agentProvider: "custom"`):

```sh
omarchy bar set io.github.siygle.stock-hq agentProvider custom
omarchy bar set io.github.siygle.stock-hq agentCommand '["claude","-p","--allowedTools=WebSearch,WebFetch"]' --json
omarchy bar set io.github.siygle.stock-hq screenerCommand '["codex","--search","exec","--sandbox","workspace-write","--skip-git-repo-check","-"]' --json
omarchy bar set io.github.siygle.stock-hq screenerMaxItems 20
```

Custom quick-take prompts support `{symbol}`, `{name}`, `{exchange}`, `{currency}`, `{price}`, `{change}`, `{changePct}`, `{dayLow}`, `{dayHigh}`, `{week52Low}`, `{week52High}`, `{volume}`, and `{quote}`.

### UI Language & Taiwan Short Names

- `uiLanguage` defaults to `system` (follows Omarchy's Setup > Region > Language) and can be set to `en` or `zh-TW` in Settings or via CLI:
  ```sh
  omarchy bar set io.github.siygle.stock-hq uiLanguage zh-TW
  ```
- Unsupported system languages (including `zh-CN`) fall back cleanly to English.
- In `zh-TW`, `.TW` and `.TWO` symbols display official short names fetched at most once daily from TWSE OpenAPI and TPEx OpenAPI into `~/.local/state/omarchy-stock-hq/tw-names.json` (`0600`). Stored data, Gist sync, and AI `{name}` placeholders always keep Yahoo's original names.

### Companion App ([stock-hq-app](https://github.com/siygle/stock-hq-app), Optional)

This plugin is fully standalone. When `stock-hq-app` is installed (on `PATH`, `~/.local/bin/stock-hq-app`, or registered via `stockhq://`), the plugin offers `Open in app ↗ (o)` to open the current symbol in the desktop app. Disable the link anytime with:

```sh
omarchy bar set io.github.siygle.stock-hq openInApp false --json
```

---

## Configuration & IPC

Settings live in `~/.config/omarchy/shell.json` under `io.github.siygle.stock-hq` and apply live:

| Setting | Default | Description |
|---|---|---|
| `watchlistsPath` | `~/.local/share/omarchy-stock-hq/watchlists.json` | Watchlist JSON path |
| `symbols` / `watchlists` | `["AAPL","NVDA","SPCX","GOOGL"]` | Initial symbols used only when `watchlists.json` does not exist yet |
| `refreshMinutes` | `5` | Quote refresh interval in minutes (minimum `1`) |
| `uiLanguage` | `system` | UI language: `system`, `en`, or `zh-TW` |
| `fontFamily` | `""` (Theme) | `""`, `monospace`, `sans-serif`, `serif`, or custom family name |
| `fontSize` | `13` | Body font size in px (`8`–`32`, adjustable by `-`/`+` with Reset) |
| `tickerWidth` | `180` | Bar ticker width in px (minimum `80`) |
| `scrollSpeed` | `20` | Ticker scroll speed in px/s (`0` disables scrolling) |
| `compact` | `false` | Hide price on the bar ticker (show symbol and % change only) |
| `chartRange` | `1d` | Default chart range: `1d`, `5d`, `1mo`, `6mo`, `1y` |
| `currency` | `""` (Native) | Display currency conversion target (e.g. `USD`, `EUR`) |
| `currencies` | `["USD","EUR","GBP","JPY","CHF"]` | Currencies cycled by the currency chip |
| `upColor` / `downColor` | Theme green / red | Hex color override (e.g. `"#a6e3a1"`) |
| `sortKey` / `sortDesc` | `""` / `true` | Active table sort column and direction |
| `gistId` / `gistFile` | `""` / `stocks.json` | GitHub Gist ID/URL and filename for sync |
| `agentProvider` | auto (`claude` or `custom`) | AI provider: `claude`, `codex`, or `custom` |
| `agentCommand` | `["claude","-p","--allowedTools=WebSearch,WebFetch"]` | Quick-take command when `agentProvider` is `custom` |
| `agentPrompts` | Quick take / Technical / News & catalysts | Custom preset prompts `[{"name": …, "prompt": …}]` |
| `screenerCommand` | auto | Prompt-watchlist command when `agentProvider` is `custom` |
| `screenerMaxItems` | `20` | Default max-symbol cap for prompt watchlists (`1`–`200`) |
| `openInApp` | `true` | Show `Open in app ↗` when `stock-hq-app` is detected |

### Keybinding Commands (IPC)

```sh
omarchy-shell io.github.siygle.stock-hq toggle
omarchy-shell io.github.siygle.stock-hq open
omarchy-shell io.github.siygle.stock-hq close
omarchy-shell io.github.siygle.stock-hq refresh
omarchy-shell io.github.siygle.stock-hq pause
omarchy-shell io.github.siygle.stock-hq sync
omarchy-shell io.github.siygle.stock-hq detail AAPL
omarchy-shell io.github.siygle.stock-hq analyze AAPL
```

---

## Privacy & Security

- Watchlists, caches, exports, AI outputs, and prompt-screener reports are owner-only (`0600` files, `0700` directories).
- Sensitive inputs (symbols, watchlist JSON, Gist payloads, AI prompts) are sent over `stdin`, never exposed in process `argv`.
- Network responses and untrusted JSON are strictly size-capped, timeout-bounded, and rendered with `Text.PlainText`.

For local testing, linting, and architecture details, see [docs/development.md](docs/development.md).

---

## Credits & License

Built on [@5d0tal1gat0r](https://github.com/5d0tal1gat0r)'s [omarchy-stocks](https://github.com/5d0tal1gat0r/omarchy-stocks), which created the original bar ticker tape, Yahoo Finance fetching, FX conversion, chart rendering, and theme integration. This fork adds multi-watchlists, import/export, Gist sync, the dense quotes table, technical analysis, local AI quick takes, prompt-generated watchlists, AI provider switching, English/Traditional Chinese localization with TWSE/TPEx short names, and optional `stock-hq-app` integration.

Licensed under the MIT License — see [LICENSE](LICENSE) (retains the original copyright notice: Copyright (c) 2026 5d0tal1gat0r).
