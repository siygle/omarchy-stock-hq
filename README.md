# Omarchy Stock HQ

**English** · [繁體中文](docs/README.zh-TW.md) · [Development Guide](docs/development.md)

> Forked from [5d0tal1gat0r/omarchy-stocks](https://github.com/5d0tal1gat0r/omarchy-stocks). Credit for the original ticker tape goes to the upstream author. See [Credits and license](#credits-and-license).

**A stock ticker tape, dense quotes table, and symbol research panel for the Omarchy bar.** The plugin is standalone and needs no API keys.

Current version: [`0.7.3`](manifest.json) · Plugin ID: `io.github.siygle.stock-hq`

![Quotes table and symbol detail, English UI, demo watchlists](preview.png)

*Demo data (`US` / `Taiwan` / `Demo` lists of public tickers). Bar ticker:*

![Bar ticker showing one symbol from the scrolling tape](docs/previews/bar-ticker.png)

---

## Features

- **Bar ticker tape**: Scrolls the active watchlist on the Omarchy bar with theme-matched gain and loss colors, for example `AAPL 305.59 ▲0.42%`. Compact mode shows the symbol and change percent only. Hover or right-click pauses scrolling. Middle-click refreshes now.
- **Multi-watchlist quotes table**: Click the ticker to open a keyboard-friendly table. Switch lists from the chip row. When there are many lists, scroll the row or use `‹` `›`. You can create, rename, or delete lists, and export, import, or sync them with a GitHub Gist. The header shows advancers, decliners, and average change, for example `▲4 ▼2 avg +0.31%`. Sortable columns include price, change, change %, day range bar, opening gap, day span, 52-week position, distance off the 52-week high, volume, a 1D sparkline, and last trade time. Cycle the display currency through `Native`, `USD`, `EUR`, `GBP`, `JPY`, and `CHF`. Unknown symbols show as `Not Found` and stay off the tape.
- **Symbol detail view**: `1D` / `5D` / `1M` / `6M` / `1Y` charts with SMA20 and recent support and resistance, plain-language technical notes (trend, SMA20/50, RSI14, volume), full quote stats, and a Yahoo Finance link.
- **Local AI quick take**: Run a local AI CLI (`Claude`, `Codex`, or a custom command) from the detail view with built-in presets (`Quick take`, `Technical`, `News & catalysts`) or a custom prompt. Responses stream live and are cached per symbol.
- **Watchlist from prompt (`+ From prompt`)**: Enter a research theme, for example *Taiwan AI server cooling supply chain*. Your local AI CLI researches related stocks or ETFs in the background, every ticker is checked against Yahoo Finance, and you preview and check or uncheck rows before adding them as a new watchlist. Existing lists are left alone. You can also ask for a Markdown research report.
- **AI provider picker (`Claude` / `Codex` / `Custom`)**: Settings detects installed Omarchy agents and switches the provider for this plugin only. It does not change your system default agent.
- **English and Traditional Chinese UI, plus Taiwan short names**: Follows Omarchy's system language by default, or set `Follow system`, `English`, or `繁體中文` in Settings. In `zh-TW`, `.TW` and `.TWO` symbols show official TWSE and TPEx short names, for example `2330.TW` 台積電 and `6488.TWO` 環球晶. Stored files and AI prompts keep Yahoo's English names.
- **Appearance**: Settings follows the current Omarchy theme, and lets you pick a font family and a body size from 8 to 32 px with `-`/`+` buttons.
- **Global and Asian markets, no API key**: Quotes and FX rates come from Yahoo Finance and are cached locally so the panel starts quickly. Asian shorthand includes `TW:2330` → `2330.TW`, `TWO:6488` → `6488.TWO`, `HK:0700` → `0700.HK`, `JP:7203` → `7203.T`, `KR:005930` → `005930.KS`, `SH:600519` → `600519.SS`, `SZ:000001` → `000001.SZ`, `SG:D05` → `D05.SI`, and `AU:BHP` → `BHP.AX`.
- **Optional companion app ([stock-hq-app](https://github.com/siygle/stock-hq-app))**: If it is installed, press `o` or click `Open in app ↗ (o)` for deeper single-symbol research. The link is hidden when the app is not installed.

### Screenshots

![English quotes table with watchlist chips, sortable columns, range bars, and 1D sparklines](preview-table.png)

*Quotes table in English. Header shows advancers, decliners, and average change. Demo list `US`.*

![Traditional Chinese quotes table with TWSE/TPEx short names](docs/previews/quotes-zh-TW.png)

*Same table in 繁體中文. `.TW` / `.TWO` symbols show exchange short names such as 台積電 and 環球晶. Demo list `Taiwan`.*

![NVDA detail view with chart, technical notes, stats, and empty agent panel](preview-detail.png)

*Symbol detail: range chart, technical notes, key stats, and the local AI prompt bar (no AI run in this shot).*

![Settings language, theme, font, and size](docs/previews/settings-en.png)

*Settings: `Follow system` / `English` / `繁體中文`, plus theme, font, and size.*

![Watchlist from prompt form](docs/previews/from-prompt.png)

*`+ From prompt` form, before a research job is started.*

---

## Installation

```sh
omarchy plugin add https://github.com/siygle/omarchy-stock-hq.git --enable
```

The plugin ID `io.github.siygle.stock-hq` coexists with upstream `io.github.5d0tal1gat0r.stocks` and does not overwrite it.

Optional tools:

- An authenticated [`gh`](https://cli.github.com) CLI (`gh auth login`): GitHub Gist watchlist sync
- A local AI CLI (`claude`, `codex`, or custom): symbol quick takes and prompt-generated watchlists

Move the ticker to another bar section (the default is `center`):

```sh
omarchy bar move io.github.siygle.stock-hq --section right
```

Remove the plugin:

```sh
omarchy plugin remove io.github.siygle.stock-hq
```

---

## Controls and navigation

`Esc` closes the panel. `Tab` switches Omarchy panels.

| Area | Action | Result |
|---|---|---|
| Ticker tape | Left-click | Open or close the panel |
| Ticker tape | Middle-click | Refresh quotes now |
| Ticker tape | Right-click or hover | Pause or resume scrolling |
| Quotes table | Click a row, or `j` / `k` then Enter | Open symbol detail |
| Quotes table | Click a column header | Sort (descending → ascending → watchlist order; `Symbol` starts ascending) |
| Quotes table | Right-click a column header | Restore watchlist order |
| Quotes table | Watchlist chips / `+ List` | Switch or create a list. Scroll the chip row, or use `‹` `›`, when lists overflow |
| Quotes table | `+ From prompt` | Generate a new watchlist from a research prompt |
| Quotes table | Enter in the list name field / `Delete list` | Rename the current list, or delete it (hidden when only one list remains) |
| Quotes table | Hover a row → `✎` / `×` | Edit or remove a symbol |
| Quotes table | `Native ⇄` / `USD ⇄` | Cycle display currency (right-click cycles backward) |
| Quotes table | `⟳` / `⚙` | Refresh quotes, or open Settings (language, theme, font, size, AI provider, refresh interval, export and import) |
| Quotes table | `Create sync gist` / `Sync` | Sync watchlists with a private GitHub Gist |
| Detail view | `1D` `5D` `1M` `6M` `1Y` | Switch the chart range and technical window |
| Detail view | AI presets or a custom prompt | Run local AI analysis (`Cancel` stops a running job) |
| Detail view | `Open on Yahoo Finance ↗` | Open the symbol in a browser |
| Detail view | `Esc` or `h` | Return to the quotes table |
| Table or detail | `o` or `Open in app ↗ (o)` | Open the symbol in `stock-hq-app` (shown only when the app is installed) |

---

## Feature details

### Watchlists, export and import, and Gist sync

- Watchlists live in `~/.local/share/omarchy-stock-hq/watchlists.json` (`0600`) and reload when you save the file.
- **Export** and **Import** in Settings write verified private JSON files and will not overwrite a foreign or symlinked target.
- **Gist sync** uses your signed-in `gh` CLI with a private gist. Payloads go over `stdin`, never `argv`. If both the gist and this machine have changes, the gist wins. The active list is remembered per machine and is not stored in the gist. Point at an existing gist with:
  ```sh
  omarchy bar set io.github.siygle.stock-hq gistId https://gist.github.com/<you>/<id>
  ```
- Limits: 50 lists, 200 symbols per list, 32-character symbols, 80-character list names, and 256 KB per file.

### Local AI analysis and watchlist from prompt

Pick `Claude`, `Codex`, or `Custom` in Settings (`agentProvider`). Prompts are sent over `stdin`, never on the process command line. Built-in providers run in a private work folder and treat agent output as untrusted: size limits apply, only allowed markets are accepted, non-HTTPS or credential-bearing source URLs are stripped, and strings render as plain text.

For the exact CLI arguments, timeouts, and work-folder layout, see [Local AI commands and safety](docs/development.md#local-ai-commands-and-safety).

Custom commands (`agentProvider: "custom"`):

```sh
omarchy bar set io.github.siygle.stock-hq agentProvider custom
omarchy bar set io.github.siygle.stock-hq agentCommand '["claude","-p","--allowedTools=WebSearch,WebFetch"]' --json
omarchy bar set io.github.siygle.stock-hq screenerCommand '["codex","--search","exec","--sandbox","workspace-write","--skip-git-repo-check","-"]' --json
omarchy bar set io.github.siygle.stock-hq screenerMaxItems 20
```

Custom quick-take prompts can use `{symbol}`, `{name}`, `{exchange}`, `{currency}`, `{price}`, `{change}`, `{changePct}`, `{dayLow}`, `{dayHigh}`, `{week52Low}`, `{week52High}`, `{volume}`, and `{quote}`.

### UI language and Taiwan short names

- `uiLanguage` defaults to `system` (Omarchy's Setup > Region > Language) and can be set to `en` or `zh-TW` in Settings or on the command line:
  ```sh
  omarchy bar set io.github.siygle.stock-hq uiLanguage zh-TW
  ```
- Unsupported system languages, including `zh-CN`, fall back to English.
- In `zh-TW`, `.TW` and `.TWO` symbols show official short names fetched at most once a day from the TWSE and TPEx OpenAPIs into `~/.local/state/omarchy-stock-hq/tw-names.json` (`0600`). Stored data, Gist sync, and AI `{name}` placeholders keep Yahoo's original names.

### Companion app ([stock-hq-app](https://github.com/siygle/stock-hq-app), optional)

This plugin is fully standalone. When `stock-hq-app` is installed (on `PATH`, at `~/.local/bin/stock-hq-app`, or registered as `stockhq://`), the panel offers `Open in app ↗ (o)` for the current symbol. Hide the link with:

```sh
omarchy bar set io.github.siygle.stock-hq openInApp false --json
```

---

## Configuration and IPC

Settings live in `~/.config/omarchy/shell.json` under `io.github.siygle.stock-hq` and apply immediately.

| Setting | Default | Description |
|---|---|---|
| `watchlistsPath` | `~/.local/share/omarchy-stock-hq/watchlists.json` | Watchlist JSON path |
| `symbols` / `watchlists` | `["AAPL","NVDA","SPCX","GOOGL"]` | Initial symbols, used only when `watchlists.json` does not exist yet |
| `refreshMinutes` | `5` | Quote refresh interval in minutes (minimum `1`) |
| `uiLanguage` | `system` | UI language: `system`, `en`, or `zh-TW` |
| `fontFamily` | `""` (Theme) | `""`, `monospace`, `sans-serif`, `serif`, or a custom family name |
| `fontSize` | `13` | Body font size in px (`8` to `32`, adjustable with `-`/`+` and Reset) |
| `tickerWidth` | `180` | Bar ticker width in px (minimum `80`) |
| `scrollSpeed` | `20` | Ticker scroll speed in px/s (`0` disables scrolling) |
| `compact` | `false` | Hide the price on the bar ticker (show symbol and % change only) |
| `chartRange` | `1d` | Default chart range: `1d`, `5d`, `1mo`, `6mo`, `1y` |
| `currency` | `""` (Native) | Display currency conversion target, for example `USD` or `EUR` |
| `currencies` | `["USD","EUR","GBP","JPY","CHF"]` | Currencies cycled by the currency chip |
| `upColor` / `downColor` | Theme green / red | Hex color override, for example `"#a6e3a1"` |
| `sortKey` / `sortDesc` | `""` / `true` | Active table sort column and direction |
| `gistId` / `gistFile` | `""` / `stocks.json` | GitHub Gist ID or URL, and filename, for sync |
| `agentProvider` | auto (`claude` or `custom`) | AI provider: `claude`, `codex`, or `custom` |
| `agentCommand` | `["claude","-p","--allowedTools=WebSearch,WebFetch"]` | Quick-take command when `agentProvider` is `custom` |
| `agentPrompts` | Quick take / Technical / News & catalysts | Custom preset prompts `[{"name": …, "prompt": …}]` |
| `screenerCommand` | auto | Prompt-watchlist command when `agentProvider` is `custom` |
| `screenerMaxItems` | `20` | Default max-symbol cap for prompt watchlists (`1` to `200`) |
| `openInApp` | `true` | Show `Open in app ↗` when `stock-hq-app` is detected |

### Keybinding commands (IPC)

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

`detail` opens that symbol's detail view. `analyze` does the same and runs the first AI preset. `pause` toggles scrolling, like a right-click on the tape.

---

## Privacy and security

- Watchlists, caches, exports, AI outputs, and prompt-screener reports are owner-only (`0600` files, `0700` directories).
- Sensitive inputs (symbols, watchlist JSON, Gist payloads, AI prompts) are sent over `stdin`, never on process `argv`.
- Network responses and untrusted JSON are size-capped, and external text is drawn with `Text.PlainText`.

For local testing, linting, and architecture details, see the [Development Guide](docs/development.md).

---

## Credits and license

Built on [@5d0tal1gat0r](https://github.com/5d0tal1gat0r)'s [omarchy-stocks](https://github.com/5d0tal1gat0r/omarchy-stocks), which created the original bar ticker tape, Yahoo Finance fetching, FX conversion, chart rendering, and theme integration. This fork adds multi-watchlists, import and export, Gist sync, the dense quotes table, technical analysis, local AI quick takes, prompt-generated watchlists, AI provider switching, English and Traditional Chinese localization with TWSE and TPEx short names, appearance settings, and optional `stock-hq-app` integration.

Licensed under the MIT License. See [LICENSE](LICENSE) (retains the original copyright notice: Copyright (c) 2026 5d0tal1gat0r).
