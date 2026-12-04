# Omarchy Stock HQ

[English](../README.md) · **繁體中文** · [開發指南](development.md)

> 由 [5d0tal1gat0r/omarchy-stocks](https://github.com/5d0tal1gat0r/omarchy-stocks) fork 而來。跑馬燈的原始實作歸功於上游作者，見 [致謝與授權](#致謝與授權)。

**Omarchy 工作列上的看盤外掛**：跑馬燈、自選股報價表、個股快覽。不裝別的程式也能完整使用，也不需要 API 金鑰。

目前版本見 [manifest.json](../manifest.json)（`0.7.0`）· 外掛 ID：`io.github.siygle.stock-hq`

![英文介面的報價總表與個股快覽，示範清單](../preview.png)

*示範資料（公開代號組成的 `US` / `Taiwan` / `Demo` 清單）。工作列跑馬燈：*

![工作列跑馬燈目前顯示的單一代號](previews/bar-ticker.png)

---

## 核心功能

- **工作列跑馬燈**：自選股依主題配色紅綠捲動，例如 `AAPL 305.59 ▲0.42%`。`compact` 精簡模式只顯示代號與漲跌幅。滑鼠停留或右鍵可暫停，中鍵立即更新。
- **多清單報價總表**（點跑馬燈開啟）：以鍵盤也能操作的總表。用清單 chips 切換清單；清單很多時可捲動該列，或按 `‹` `›`。可新增、改名、刪除清單，也可匯出、匯入，或與 GitHub Gist 同步。表頭顯示漲跌家數與平均漲跌，例如 `▲4 ▼2 平均 +0.31%`。欄位可排序，包含最新價、漲跌、漲跌幅、日區間條、開盤跳空、日振幅、52 週位置、距 52 週高點、成交量、1D 走勢小圖與最後成交時間。顯示幣別可在原幣、`USD`、`EUR`、`GBP`、`JPY`、`CHF` 之間切換。查無的代號會顯示 `Not Found`，且不會出現在跑馬燈上。
- **個股快覽**：`1D` / `5D` / `1M` / `6M` / `1Y` 走勢圖（SMA20、近期支撐與壓力）、技術面白話（趨勢、SMA20/50、RSI14、成交量）、完整數據與 Yahoo Finance 連結。
- **本機 AI 快評**：在快覽頁直接呼叫本機 AI CLI（`Claude`、`Codex` 或自訂指令），內建「快速觀點」「技術面」「新聞與催化劑」或自訂提問。回應會即時串流，並依代號快取。
- **依 Prompt 產生追蹤清單（`+ From prompt`，繁中介面為 `+ 用提示詞建立`）**：輸入研究主題，例如「台股 AI 伺服器散熱供應鏈」，讓本機 AI 工具在背景研究相關股票或 ETF，向 Yahoo Finance 逐一核對代號，預覽並勾選或取消後，**新增**成一個獨立清單，不會改到既有清單。也可另外產出 Markdown 研究報告。
- **AI 工具切換（`Claude` / `Codex` / `Custom`）**：設定頁會偵測本機已安裝的 Omarchy AI 工具，並只切換這個外掛使用的工具，不會改系統預設代理人。
- **繁體中文與英文介面，以及台股中文簡稱**：預設跟隨 Omarchy 系統語系，也可在設定頁選 `依照系統語系`、`English` 或 `繁體中文`。繁中介面下，`.TW` 與 `.TWO` 代號會顯示 TWSE 與 TPEx 官方簡稱，例如 `2330.TW` 台積電、`6488.TWO` 環球晶。資料檔與 AI 提示詞仍保留 Yahoo 英文名稱。
- **外觀**：設定頁跟隨目前的 Omarchy 主題，也可選擇字型，以及用 `−`/`+` 調整 8 到 32 px 的內文字級。
- **台股與亞洲市場（免 API 金鑰）**：報價與匯率來自 Yahoo Finance，並在本機快取，開啟較快。支援亞洲市場簡寫：`TW:2330` → `2330.TW`、`TWO:6488` → `6488.TWO`、`HK:0700` → `0700.HK`、`JP:7203` → `7203.T`、`KR:005930` → `005930.KS`、`SH:600519` → `600519.SS`、`SZ:000001` → `000001.SZ`、`SG:D05` → `D05.SI`、`AU:BHP` → `BHP.AX`。
- **選配桌面端 [stock-hq-app](https://github.com/siygle/stock-hq-app)**：已安裝時可按 `o` 或點「在 App 開啟 ↗ (o)」做單股深入研究。沒裝時這個連結會完全隱藏。

### 畫面預覽

![英文報價總表：清單 chips、可排序欄位、日區間條與 1D 走勢](../preview-table.png)

*英文介面的報價總表。表頭有漲跌家數與平均漲跌。示範清單 `US`。*

![繁中報價總表，顯示上市櫃中文簡稱](previews/quotes-zh-TW.png)

*繁體中文介面。`.TW` / `.TWO` 顯示交易所簡稱，例如台積電、環球晶。示範清單 `Taiwan`。*

![台積電個股快覽：走勢圖、技術分析、數據與 AI 輸入列](previews/detail-zh-TW.png)

*個股快覽。此圖未執行 AI。*

![設定頁：語言、主題、字型、字級](previews/settings-zh-TW.png)

*設定頁可選 `依照系統語系` / `English` / `繁體中文`，也可改主題、字型和字級。*

![用提示詞建立清單的表單](previews/from-prompt.png)

*`+ 用提示詞建立` 的表單（此圖為英文介面），尚未開始研究。*

---

## 安裝

```sh
omarchy plugin add https://github.com/siygle/omarchy-stock-hq.git --enable
```

外掛 ID 為 `io.github.siygle.stock-hq`，會與上游 `io.github.5d0tal1gat0r.stocks` 並存，不會覆蓋它。

選配工具：

- 已登入的 [`gh`](https://cli.github.com) CLI（`gh auth login`）：用 GitHub Gist 同步清單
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

`Esc` 關閉面板。`Tab` 切換 Omarchy 的面板。

介面支援英文與繁體中文。下表以英文介面文字對照說明。

| 位置 | 操作 | 效果 |
|---|---|---|
| 跑馬燈 | 左鍵 | 開或關面板 |
| 跑馬燈 | 中鍵 | 立即更新報價 |
| 跑馬燈 | 右鍵或滑鼠停留 | 暫停或繼續捲動 |
| 總表 | 點一列，或 `j` / `k` 再 Enter | 打開個股快覽 |
| 總表 | 點欄位標題 | 排序（遞減 → 遞增 → 清單原順序；`Symbol` 先遞增） |
| 總表 | 右鍵欄位標題 | 回到清單原順序 |
| 總表 | 清單 chips / `+ List` | 切換或新增清單。清單很多時可捲動該列，或按 `‹` `›` |
| 總表 | `+ From prompt` | 依研究主題產生一個新清單 |
| 總表 | 清單名稱欄按 Enter / `Delete list` | 為目前清單改名，或刪除它（只剩一個清單時不顯示） |
| 總表 | 滑過一列，`✎` / `×` | 改寫或移除代號 |
| 總表 | `Native ⇄` / `USD ⇄` | 切換顯示幣別（右鍵往回切） |
| 總表 | `⟳` / `⚙` | 立即更新報價，或打開設定頁（語言、主題、字型、字級、AI 工具、更新間隔、匯出與匯入） |
| 總表 | `Create sync gist` / `Sync` | 與私密 GitHub Gist 同步清單 |
| 快覽 | `1D` `5D` `1M` `6M` `1Y` | 切換圖表與技術分析區間 |
| 快覽 | AI 預設提問或自訂提問 | 跑本機 AI 快評（`Cancel` 可中止） |
| 快覽 | `Open on Yahoo Finance ↗` | 用瀏覽器打開該代號 |
| 快覽 | `Esc` 或 `h` | 回到報價總表 |
| 總表或快覽 | `o` 或「在 App 開啟 ↗ (o)」 | 用 `stock-hq-app` 開啟該代號（僅在已安裝時顯示） |

---

## 功能說明

### 自選清單、匯出與匯入、Gist 同步

- 自選清單存在 `~/.local/share/omarchy-stock-hq/watchlists.json`（`0600`），存檔後面板會重新讀取。
- 設定頁的 **Export** 與 **Import** 會寫入通過檢查的私人 JSON 檔，不會覆蓋他人的檔案或符號連結。
- **Gist 同步**透過已登入的 `gh` CLI 存取私密 gist。內容走 `stdin`，不進命令列參數。若 gist 與這台電腦都有修改，以 gist 為準。目前選中哪一個清單由各台電腦各自記住，不會寫進 gist。指定既有 gist：
  ```sh
  omarchy bar set io.github.siygle.stock-hq gistId https://gist.github.com/<you>/<id>
  ```
- 上限：最多 50 個清單、每個清單 200 個代號、代號 32 字元、清單名 80 字元、單檔 256 KB。

### 本機 AI 快評與依 Prompt 產生追蹤清單

在設定頁選擇 `Claude`、`Codex` 或 `Custom`（記於 `agentProvider`）。提問都走 `stdin`，不放在行程命令列上。內建工具會在私人工作資料夾中執行，並把 AI 產出視為不可信資料：有大小上限、只接受允許的市場、來源只保留去掉憑證的 `https` 連結，文字以純文字顯示。

實際的命令列參數、逾時與工作資料夾配置見 [本機 AI 指令與安全](development.md#local-ai-commands-and-safety)。

自訂指令（`agentProvider: "custom"`）：

```sh
omarchy bar set io.github.siygle.stock-hq agentProvider custom
omarchy bar set io.github.siygle.stock-hq agentCommand '["claude","-p","--allowedTools=WebSearch,WebFetch"]' --json
omarchy bar set io.github.siygle.stock-hq screenerCommand '["codex","--search","exec","--sandbox","workspace-write","--skip-git-repo-check","-"]' --json
omarchy bar set io.github.siygle.stock-hq screenerMaxItems 20
```

快評提問可用這些變數：`{symbol}`、`{name}`、`{exchange}`、`{currency}`、`{price}`、`{change}`、`{changePct}`、`{dayLow}`、`{dayHigh}`、`{week52Low}`、`{week52High}`、`{volume}` 與 `{quote}`。

### 介面語言與台股中文簡稱

- `uiLanguage` 預設為 `system`（跟隨 Omarchy 的 Setup > Region > Language），也可在設定頁或以指令設成 `en` 或 `zh-TW`：
  ```sh
  omarchy bar set io.github.siygle.stock-hq uiLanguage zh-TW
  ```
- 系統語系不是 `en` 或 `zh-TW` 時（包括 `zh-CN`）會退回英文。
- 繁體中文介面下，`.TW` 與 `.TWO` 代號會顯示來自 TWSE 與 TPEx OpenAPI 的官方中文簡稱，快取於 `~/.local/state/omarchy-stock-hq/tw-names.json`（`0600`，每天最多更新一次）。資料檔、Gist 與 AI `{name}` 仍保留 Yahoo 英文名稱。

### 搭配 stock-hq-app（選配）

外掛本身即可獨立運作。若系統已安裝 [stock-hq-app](https://github.com/siygle/stock-hq-app)（在 `PATH` 上、位於 `~/.local/bin/stock-hq-app`，或已註冊 `stockhq://`），介面會顯示「在 App 開啟 ↗ (o)」。若不想顯示：

```sh
omarchy bar set io.github.siygle.stock-hq openInApp false --json
```

---

## 進階設定與快捷鍵指令

設定存在 `~/.config/omarchy/shell.json` 的 `io.github.siygle.stock-hq` 項目，修改後立即生效。

| 設定 | 預設 | 說明 |
|---|---|---|
| `watchlistsPath` | `~/.local/share/omarchy-stock-hq/watchlists.json` | 自選清單檔路徑 |
| `symbols` / `watchlists` | `["AAPL","NVDA","SPCX","GOOGL"]` | 僅在清單檔尚未建立時使用 |
| `refreshMinutes` | `5` | 更新間隔（分鐘，最少 `1`） |
| `uiLanguage` | `system` | 介面語言：`system`、`en` 或 `zh-TW` |
| `fontFamily` | `""`（跟隨主題） | `""`、`monospace`、`sans-serif`、`serif` 或自訂字型 |
| `fontSize` | `13` | 內文字級（`8` 到 `32` px，可用 `−`/`+` 逐級調整與重設） |
| `tickerWidth` | `180` | 跑馬燈寬度（px，最少 `80`） |
| `scrollSpeed` | `20` | 捲動速度（px/s，`0` 不捲動） |
| `compact` | `false` | 跑馬燈只顯示代號與漲跌幅 |
| `chartRange` | `1d` | 預設區間：`1d`、`5d`、`1mo`、`6mo`、`1y` |
| `currency` | `""`（原幣別） | 顯示換算幣別，例如 `USD` 或 `EUR` |
| `currencies` | `["USD","EUR","GBP","JPY","CHF"]` | 幣別 chip 循環清單 |
| `upColor` / `downColor` | 主題綠／紅 | 十六進位色碼，例如 `"#a6e3a1"` |
| `sortKey` / `sortDesc` | `""` / `true` | 報價表排序欄位與方向 |
| `gistId` / `gistFile` | `""` / `stocks.json` | Gist ID 或 URL，以及檔名 |
| `agentProvider` | 自動（`claude` 或 `custom`） | AI 工具：`claude`、`codex` 或 `custom` |
| `agentCommand` | `["claude","-p","--allowedTools=WebSearch,WebFetch"]` | `custom` 時的快評指令 |
| `agentPrompts` | Quick take / Technical / News & catalysts | 自訂預設提問 `[{"name": …, "prompt": …}]` |
| `screenerCommand` | 自動 | `custom` 時依 Prompt 產生清單的指令 |
| `screenerMaxItems` | `20` | 依 Prompt 產生清單的檔數上限（`1` 到 `200`） |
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

`detail` 會打開該代號的快覽。`analyze` 同樣打開，並跑第一個 AI 預設提問。`pause` 是暫停或繼續捲動，和在跑馬燈上按右鍵一樣。

---

## 隱私與安全

- 自選清單、快取、匯出檔、AI 答案與研究報告皆僅擁有者可讀（檔案 `0600`、資料夾 `0700`）。
- 敏感輸入（代號、清單 JSON、Gist 內容、AI 提問）皆走 `stdin`，不暴露在行程命令列參數。
- 網路回應與不可信 JSON 皆有大小上限，外部文字以 `Text.PlainText` 顯示。

開發、測試與專案架構請見 [開發指南](development.md)。

---

## 致謝與授權

建立在 [@5d0tal1gat0r](https://github.com/5d0tal1gat0r) 的 [omarchy-stocks](https://github.com/5d0tal1gat0r/omarchy-stocks) 之上。上游提供了工作列跑馬燈、Yahoo Finance 抓取、匯率換算、圖表繪製與主題整合。這個 fork 加上多清單與匯入匯出、Gist 同步、密集報價總表、技術分析、本機 AI 快評、依 Prompt 產生清單、AI 工具切換、繁體中文與英文介面與台股交易所中文簡稱、外觀設定，以及選配的 `stock-hq-app` 連結。

以 MIT 授權釋出，見 [LICENSE](../LICENSE)（保留上游版權聲明：Copyright (c) 2026 5d0tal1gat0r）。
