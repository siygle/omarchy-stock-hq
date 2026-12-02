# Omarchy Stock HQ

[English](../README.md) · **繁體中文** · [開發指南](development.md)

> 由 [5d0tal1gat0r/omarchy-stocks](https://github.com/5d0tal1gat0r/omarchy-stocks) fork 而來。跑馬燈的原始實作歸功於上游作者，見 [致謝與授權](#致謝與授權)。

**Omarchy 工作列上的看盤外掛**：跑馬燈、自選股報價表、個股快覽。不裝別的程式也能完整使用。

目前版本見 [manifest.json](../manifest.json)（`0.7.0`）· 外掛 ID：`io.github.siygle.stock-hq`

![同一組報價總表與個股快覽並排的介紹圖](../preview.png)

---

## 核心功能

- **工作列跑馬燈**：自選股依主題配色紅綠捲動，例如 `AAPL 305.59 ▲0.42%`。支援 `compact` 精簡模式（不顯示價格）、滑鼠停留／右鍵暫停、中鍵立即更新。
- **多清單報價總表**（點跑馬燈開啟）：支援多個自選清單（新增、改名、刪除、匯入／匯出、GitHub Gist 同步）。欄位可排序，包含漲跌、日區間條、開盤跳空、日振幅、52 週位置、距 52 週高點、成交量、1D 走勢小圖與最後成交時間，並支援即時幣別換算（原幣 / `USD` / `EUR` / `GBP` / `JPY` / `CHF`）。
- **個股快覽**：`1D` / `5D` / `1M` / `6M` / `1Y` 走勢圖（SMA20、近期支撐／壓力）、技術面白話（趨勢、SMA20/50、RSI14、支撐／壓力、成交量）、完整數據與 Yahoo Finance 快速連結。
- **本機 AI 快評**：在快覽頁直接呼叫本機 AI CLI（`Claude`、`Codex` 或自訂指令），內建「快速觀點」「技術面」「新聞與催化劑」或自訂提問，即時串流顯示並依代號快取。
- **依 Prompt 產生追蹤清單（`+ From prompt`）**：輸入研究主題（例如「台股 AI 伺服器散熱供應鏈」），讓本機 AI 工具在背景研究相關股票／ETF、向 Yahoo Finance 逐一核對代號，預覽勾選後**新增**成獨立清單，不動到既有清單；可選配產出繁中研究報告。
- **AI 工具切換（`Claude` / `Codex` / `Custom`）**：設定頁自動偵測本機已安裝的 Omarchy AI 工具（`omarchy-default-agent --installed`），一鍵切換，不影響系統預設代理人。
- **繁體中文／英文介面與台股中文簡稱**：預設跟隨 Omarchy 系統語系，也可於設定頁單獨切換（`依照系統語系` / `English` / `繁體中文`）。繁中介面下 `.TW` 與 `.TWO` 台股自動顯示 TWSE／TPEx 交易所中文簡稱（例如 `2330.TW` 台積電、`6488.TWO` 環球晶），資料與 AI 提示詞則維持 Yahoo 英文名稱。
- **台股與亞洲市場支援（免 API 金鑰）**：報價與匯率來自 Yahoo Finance 並於本機快取，支援亞洲市場簡寫（`TW:2330`、`TWO:6488`、`HK:0700`、`JP:7203`、`KR:005930`、`SH:600519`、`SZ:000001`、`SG:D05`、`AU:BHP`）。
- **選配桌面端 [stock-hq-app](https://github.com/siygle/stock-hq-app)**：已安裝時可按 `o` 或點「在 App 開啟 ↗ (o)」進入單股深度研究（完整 K 線、技術指標、可追問 AI 報告）；沒裝時完全隱藏，不影響外掛使用。

### 畫面預覽

![報價總表：每列一檔股票，含漲跌、日區間條、52 週位置與 1D 走勢](../preview-table.png)

*報價總表（早期預覽；新版另加入清單 chips、`+ 用提示詞建立`、`⚙` 設定與 `⟳` 重新整理）。*

![個股快覽：NVDA 圖表、數據與 AI 快評](../preview-detail.png)

*個股快覽：區間走勢圖、技術分析、關鍵數據與本機 AI 快評。*

---

## 安裝

```sh
omarchy plugin add https://github.com/siygle/omarchy-stock-hq.git --enable
```

外掛 ID 為 `io.github.siygle.stock-hq`，會與上游 `io.github.5d0tal1gat0r.stocks` 並存而不覆蓋。

選配工具：
- 已登入的 [`gh`](https://cli.github.com) CLI：Gist 清單同步
- 本機 AI 命令列工具（`claude`、`codex` 或自訂）：個股 AI 快評、依 Prompt 產生追蹤清單

移動跑馬燈位置（預設在中間）：

```sh
omarchy bar move io.github.siygle.stock-hq --section right
```

移除外掛：

```sh
omarchy plugin remove io.github.siygle.stock-hq
```

---

## 常用操作

介面支援英文與繁體中文（可跟隨系統語系或在設定頁切換）；下表以英文介面文字對照說明。

| 位置 | 操作 | 效果 |
|---|---|---|
| 跑馬燈 | 左鍵 | 開／關面板 |
| 跑馬燈 | 中鍵 | 立即更新 |
| 跑馬燈 | 右鍵／滑鼠停留 | 暫停或繼續捲動 |
| 總表 | 點一列，或 `j` / `k` 再 Enter | 打開個股快覽 |
| 總表 | 點欄位標題 | 排序（遞減 → 遞增 → 清單原順序；`Symbol` 先遞增） |
| 總表 | 右鍵欄位標題 | 回到清單原順序 |
| 總表 | 清單 chips / `+ List` | 切換或新增清單 |
| 總表 | `+ From prompt` | 依主題讓 AI 產生新清單（背景執行、不影響既有清單） |
| 總表 | 滑過一列，`✎` / `×` | 改寫或移除代號 |
| 總表 | `Native ⇄` / `USD ⇄` | 切換顯示幣別（右鍵往回切） |
| 總表 | `⟳` / `⚙` | 立即更新報價／打開設定頁（語言、主題、字型、字級、AI 工具、更新間隔、匯出／匯入） |
| 總表 | `Create sync gist` / `Sync` | 與私密 GitHub Gist 同步清單 |
| 快覽 | `1D` `5D` `1M` `6M` `1Y` | 切換圖表與技術分析區間 |
| 快覽 | AI 預設 chips 或自訂提問 | 跑本機 AI 快評（`Cancel` 可中止） |
| 快覽 | `Esc` 或 `h` | 回到報價總表 |
| 總表 / 快覽 | `o` 或「在 App 開啟 ↗ (o)」 | 用 `stock-hq-app` 開啟該代號（僅在已安裝時顯示） |

---

## 功能說明

### 自選清單、匯出／匯入與 Gist 同步

- 自選清單存於 `~/.local/share/omarchy-stock-hq/watchlists.json`（`0600`），編輯存檔後自動重新讀取。
- 設定頁的 `Export` / `Import` 會以安全的暫存流程寫入 `0600` 私人檔案，絕不覆蓋他人檔案或符號連結。
- **Gist 同步**透過已登入的 `gh` CLI 存取私密 gist（內容走 `stdin`，不進命令列參數）。指定既有 gist：
  ```sh
  omarchy bar set io.github.siygle.stock-hq gistId https://gist.github.com/<you>/<id>
  ```
- 上限：最多 50 個清單、每清單 200 個代號、代號 32 字元、清單名 80 字元、單檔 256 KB。

### 本機 AI 快評與依 Prompt 產生追蹤清單

在設定頁 `Agent` 列選擇 `Claude`、`Codex` 或 `Custom`（記於 `agentProvider`，不更動系統預設代理人）。所有提問皆走 `stdin`，不進命令列參數：

- **Claude**：
  - AI 快評：`["claude", "-p", "--allowedTools=WebSearch,WebFetch"]`
  - 依 Prompt 產生清單：`["claude", "-p", "--restricted", "--strict-mcp-config", "--tools=WebSearch,WebFetch,Write", "--allowedTools=WebSearch,WebFetch,Write"]`（`--restricted` 將寫檔限於私人工作資料夾並忽略使用者／專案設定、`--strict-mcp-config` 停用使用者 MCP server、`--tools` 僅開放網頁搜尋／讀取與寫檔）。
- **Codex**：
  - AI 快評：`["codex", "--search", "exec", "--sandbox", "read-only", "--skip-git-repo-check", "-"]`
  - 依 Prompt 產生清單：`["codex", "--search", "exec", "--sandbox", "workspace-write", "--skip-git-repo-check", "-"]`

依 Prompt 產生清單會在全新 `0700` 工作資料夾（`~/.local/share/omarchy-stock-hq/screener/<工作ID>/`）中以獨立 `timeout`（600 秒上限）執行。AI 產出的 `watchlist.json`（≤ 256 KB）與選配 `report.md`（≤ 1 MB）皆視為不可信資料：拒絕符號連結、檢查允許市場（`US` `TW` `TWO` `HK` `JP` 含 2024 年後東證英數混合代號如 `285A.T`、`KR` `KQ` `SS` `SZ` `SG` `TH` `ID` `MY` `AU`）、來源僅留去敏後的 `https` 連結、所有文字以純文字顯示。完整結果與報告存於 `~/.local/share/omarchy-stock-hq/reports/`（`0600`）。

自訂指令範例（`agentProvider: "custom"`）：

```sh
omarchy bar set io.github.siygle.stock-hq agentProvider custom
omarchy bar set io.github.siygle.stock-hq agentCommand '["claude","-p","--allowedTools=WebSearch,WebFetch"]' --json
omarchy bar set io.github.siygle.stock-hq screenerCommand '["codex","--search","exec","--sandbox","workspace-write","--skip-git-repo-check","-"]' --json
omarchy bar set io.github.siygle.stock-hq screenerMaxItems 20
```

快評提問支援變數：`{symbol}` `{name}` `{exchange}` `{currency}` `{price}` `{change}` `{changePct}` `{dayLow}` `{dayHigh}` `{week52Low}` `{week52High}` `{volume}` 與 `{quote}`。

### 介面語言與台股中文簡稱

- `uiLanguage` 預設 `system`（跟隨 Omarchy 系統語言），也可在設定頁或以指令切換：
  ```sh
  omarchy bar set io.github.siygle.stock-hq uiLanguage zh-TW
  ```
- 非 `en` / `zh-TW` 的系統語系（包括 `zh-CN`）會退回英文。
- 繁體中文介面下，`.TW` 與 `.TWO` 代號會顯示來自 TWSE OpenAPI 與 TPEx OpenAPI 的官方中文簡稱（快取於 `~/.local/state/omarchy-stock-hq/tw-names.json`，`0600`，每日最多更新一次）；資料檔、Gist 與 AI `{name}` 仍保留 Yahoo 英文名稱。

### 搭配 stock-hq-app（選配）

外掛本身即可獨立運作。若系統已安裝 [stock-hq-app](https://github.com/siygle/stock-hq-app)（`PATH`、`~/.local/bin/stock-hq-app` 或已註冊 `stockhq://`），介面會顯示「在 App 開啟 ↗ (o)」。若不想顯示：

```sh
omarchy bar set io.github.siygle.stock-hq openInApp false --json
```

---

## 進階設定與快捷鍵指令

設定存在 `~/.config/omarchy/shell.json` 的 `io.github.siygle.stock-hq` 項目，修改後即時生效：

| 設定 | 預設 | 說明 |
|---|---|---|
| `watchlistsPath` | `~/.local/share/omarchy-stock-hq/watchlists.json` | 自選清單檔路徑 |
| `symbols` / `watchlists` | `["AAPL","NVDA","SPCX","GOOGL"]` | 僅在清單檔尚未建立時使用 |
| `refreshMinutes` | `5` | 更新間隔（分鐘，最少 `1`） |
| `uiLanguage` | `system` | 介面語言：`system`、`en` 或 `zh-TW` |
| `fontFamily` | `""`（跟隨主題） | `""`、`monospace`、`sans-serif`、`serif` 或自訂字型 |
| `fontSize` | `13` | 內文字級（`8`–`32` px，可用 `−`/`+` 逐級調整與重設） |
| `tickerWidth` | `180` | 跑馬燈寬度（px，最少 `80`） |
| `scrollSpeed` | `20` | 捲動速度（px/s，`0` 不捲動） |
| `compact` | `false` | 跑馬燈僅顯示代號與漲跌幅 |
| `chartRange` | `1d` | 預設區間：`1d`、`5d`、`1mo`、`6mo`、`1y` |
| `currency` | `""`（原幣別） | 顯示換算幣別（如 `USD`、`EUR`） |
| `currencies` | `["USD","EUR","GBP","JPY","CHF"]` | 幣別 chip 循環清單 |
| `upColor` / `downColor` | 主題綠／紅 | 十六進位色碼（如 `"#a6e3a1"`） |
| `sortKey` / `sortDesc` | `""` / `true` | 報價表排序欄位與方向 |
| `gistId` / `gistFile` | `""` / `stocks.json` | Gist ID/URL 與檔名 |
| `agentProvider` | 自動（`claude` 或 `custom`） | AI 工具：`claude`、`codex` 或 `custom` |
| `agentCommand` | `["claude","-p","--allowedTools=WebSearch,WebFetch"]` | `custom` 時的快評指令 |
| `agentPrompts` | Quick take / Technical / News & catalysts | 自訂預設提問 `[{"name": …, "prompt": …}]` |
| `screenerCommand` | 自動 | `custom` 時依 Prompt 產生清單指令 |
| `screenerMaxItems` | `20` | 依 Prompt 產生清單檔數上限（`1`–`200`） |
| `openInApp` | `true` | 偵測到 `stock-hq-app` 時是否顯示開啟連結 |

### 快捷鍵用 IPC 指令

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

## 隱私與安全

- 自選清單、快取、匯出檔、AI 答案與研究報告皆僅擁有者可讀（檔案 `0600`、資料夾 `0700`）。
- 敏感輸入（代號、清單 JSON、Gist 內容、AI 提問）皆走 `stdin`，不暴露在行程命令列參數。
- 網路回應與不可信 JSON 皆受嚴格大小與逾時上限保護，所有外部文字以 `Text.PlainText` 顯示。

開發、測試與專案架構請見 [開發指南](development.md)。

---

## 致謝與授權

建立在 [@5d0tal1gat0r](https://github.com/5d0tal1gat0r) 的 [omarchy-stocks](https://github.com/5d0tal1gat0r/omarchy-stocks) 之上。這個 fork 加上多清單與匯入／匯出、亞洲市場代號、報價快取、技術分析、報價總表、AI 快覽與依 Prompt 產生清單、AI 工具切換（Claude / Codex / Custom）、繁體中文介面與台股交易所中文簡稱、Gist 同步，以及選配的 `stock-hq-app` 連結。

以 MIT 授權釋出，見 [LICENSE](../LICENSE)（保留上游版權聲明：Copyright (c) 2026 5d0tal1gat0r）。
