# Omarchy Stock HQ

> 由 [5d0tal1gat0r/omarchy-stocks](https://github.com/5d0tal1gat0r/omarchy-stocks) fork 而來。跑馬燈的原始實作歸功於上游作者，見 [致謝](#致謝)。

**Omarchy 工作列上的看盤外掛**：跑馬燈、自選股報價表、個股快覽。不裝別的程式也能完整使用。

目前版本見 [manifest.json](manifest.json)（`0.6.0`）。下面的圖是 2026-10 留下的畫面，標題還是當時的「Stocks」（現在是「Stock HQ」），也還沒有後來加上的清單列、`⚙` / `⟳`，以及「在 App 開啟」。

## 用途

- **工作列跑馬燈**：自選股依主題配色紅綠捲動，例如 `AAPL 305.59 ▲0.42%`。`compact` 打開時不顯示價格。
- **報價總表**（點跑馬燈開啟）：多個自選清單。欄位可排序，包含漲跌、日區間、52 週位置、成交量、1D 走勢小圖。
- **個股快覽**：區間圖（SMA20、近期支撐／壓力）、技術面白話（趨勢、SMA20/50、RSI14、成交量）、完整數據，以及用你電腦上的 AI 工具產生快評。
- 支援台股與其他亞洲市場（`2330.TW` 或 `TW:2330`）。報價與匯率來自 Yahoo Finance，**免 API 金鑰**，並會快取，重開 shell 後先顯示上次資料。
- 自選股存在 JSON 檔，可匯入／匯出，也能用 GitHub gist 同步。
- **依 Prompt 產生追蹤清單**：輸入一個研究主題（例如「台股 AI 伺服器散熱供應鏈」），讓你電腦上的 AI 工具研究後列出相關股票／ETF，預覽、勾選後**新增**成一個清單，不會動到既有清單；可選配產出繁中研究報告。
- **AI 工具切換（Claude / Codex / Custom）**：設定頁自動偵測本機已安裝的 Omarchy AI 工具，一鍵切換，不影響系統預設代理人。
- **繁體中文／英文介面與台股中文簡稱**：跟隨 Omarchy 系統語系或於設定頁單獨切換；繁中介面下 `.TW` / `.TWO` 台股自動顯示 TWSE／TPEx 交易所中文簡稱（例如 `2330.TW` 台積電、`6488.TWO` 環球晶）。

![報價總表：每列一檔股票，含漲跌、日區間條、52 週位置與 1D 走勢](preview-table.png)

*報價總表，提交於 2026-10-10。點欄位標題可排序。圖中還沒有清單 chips、`⚙`、`⟳`。*

![個股快覽：NVDA 圖表、數據與 AI 快評](preview-detail.png)

*個股快覽，同一天的畫面；快評標示 saved 10 Oct 22:45。有 `1D`–`1Y`、Yahoo Finance 連結與 Agent 區塊，還沒有「在 App 開啟 ↗ (o)」。*

![同一組報價總表與個股快覽並排的介紹圖](preview.png)

*2026-10-11 用上面兩張畫面拼成的介紹圖，不是工作列跑馬燈。*

想對單一檔股票做更深入的研究（完整 K 線、技術指標、可追問並存檔的 AI 報告），可以另外裝選配的 [stock-hq-app](https://github.com/siygle/stock-hq-app)，見 [搭配 stock-hq-app（選配）](#搭配-stock-hq-app選配)。不裝也不影響這個外掛。

## 安裝

```sh
omarchy plugin add https://github.com/siygle/omarchy-stock-hq.git --enable
```

外掛 id 是 `io.github.siygle.stock-hq`，會和上游 `io.github.5d0tal1gat0r.stocks` 並存，不會覆蓋。從上游換過來時，用 `omarchy bar set` 把上游的 `symbols` 抄過來，會在清單檔還不存在時成為第一個清單，之後再移除上游外掛。

選配：

- 已登入的 [`gh`](https://cli.github.com) CLI：gist 同步
- AI 命令列工具（`claude`、`codex`、`gemini`…）：AI 快評、依 Prompt 產生追蹤清單

外掛預設在工作列中間。移到右邊：

```sh
omarchy bar move io.github.siygle.stock-hq --section right
```

## 第一次使用

1. 安裝後工作列出現跑馬燈。清單檔還不存在時，預設清單名是 `Main`，代號是 `AAPL`、`NVDA`、`SPCX`、`GOOGL`。
2. **左鍵點跑馬燈**打開面板。`Esc` 關閉，`Tab` 切換面板。
3. 在 `Add symbols` 輸入代號，可一次多個，例如 `tsm, TW:2330`，Enter 加入。
4. 點一列，或 `j` / `k` 移到該列再 Enter，打開個股快覽。`Esc` 或 `h` 回到總表。

查無代號時，該列名稱會顯示 `Not Found`，跑馬燈不會帶上它。

## 常用操作

介面支援英文與繁體中文（可跟隨系統語系或在設定頁切換）；下表以英文介面文字對照說明。

| 位置 | 操作 | 效果 |
|---|---|---|
| 跑馬燈 | 左鍵 | 開／關面板 |
| 跑馬燈 | 中鍵 | 立即更新 |
| 跑馬燈 | 右鍵 | 暫停或繼續捲動 |
| 跑馬燈 | 滑鼠停留 | 停留期間暫停捲動 |
| 總表 | 點一列，或 `j` / `k` 再 Enter | 打開個股快覽 |
| 總表 | 點欄位標題 | 排序。多數欄位是遞減 → 遞增 → 清單原順序；`Symbol` 先遞增。目前排序的標題會標出來，並記住 |
| 總表 | 右鍵欄位標題 | 回到清單原順序 |
| 總表 | 清單 chips / `+ List` | 切換或新增清單。清單很多時可用滾輪或兩側的 `‹` `›` |
| 總表 | `+ From prompt` | 依主題讓 AI 產生一個新清單，見 [依 Prompt 產生追蹤清單](#依-prompt-產生追蹤清單)。執行中這顆會顯示 `Prompt list… 經過時間`，完成後顯示 `Prompt list ready` |
| 總表 | 清單名稱欄按 Enter | 為目前清單改名 |
| 總表 | `Delete list` | 刪除目前清單。只剩一個清單時不會出現 |
| 總表 | 滑過一列，`✎` / `×` | 改寫或移除代號 |
| 總表 | `USD ⇄`（或 `Native ⇄`） | 左鍵下一個幣別，右鍵上一個。`Native` 表示各用原幣別 |
| 總表 | `⟳` | 立即更新報價 |
| 總表 | `⚙` | 打開設定頁：語言（`Follow system` / `English` / `繁體中文`）、跟隨 Omarchy 主題、字型、字級、AI 工具（`Claude` / `Codex` / `Custom`）、更新間隔，以及清單檔的 `Export` / `Import` / `Open JSON ↗`。`Esc` 或 `‹ List` 回到總表 |
| 總表 | `Create sync gist` / `Sync` / `Open gist ↗` | 見 [Gist 同步](#gist-同步) |
| 快覽 | `1D` `5D` `1M` `6M` `1Y` | 圖表區間（會記住）。技術面說明跟著這個區間 |
| 快覽 | AI 預設 chips 或自訂提問 | 對這檔跑 AI 快評。一次只跑一檔，`Cancel` 可中止 |
| 快覽 | `Open on Yahoo Finance ↗` | 用瀏覽器打開 |
| 總表 / 快覽 | `o` 或「在 App 開啟 ↗ (o)」 | **只有裝了 stock-hq-app，而且沒關掉這個連結時才看得到**。沒裝就沒有這個連結，按 `o` 也沒有反應 |

可輸入的亞洲市場簡寫會轉成 Yahoo 代號，例如 `TW:2330` → `2330.TW`、`tw2330` → `2330.TW`、`TWO:6488` → `6488.TWO`、`HK:0700` → `0700.HK`、`JP:7203` → `7203.T`、`KR:005930` → `005930.KS`、`SH:600519` → `600519.SS`、`SZ:000001` → `000001.SZ`、`SG:D05` → `D05.SI`、`AU:BHP` → `BHP.AX`。直接寫 Yahoo 代號（`2330.TW`、`6488.TWO`、`0700.HK`、`7203.T`、`005930.KS`）也可以。

## 搭配 stock-hq-app（選配）

[stock-hq-app](https://github.com/siygle/stock-hq-app) 是另一個桌面程式，用來研究單一檔股票。這個外掛才是主體：它管清單和快速瀏覽。App 不管理自選股。

| | 本外掛（主體） | stock-hq-app（選配） |
|---|---|---|
| 角色 | 清單與快速瀏覽 | 單一檔深入研究 |
| 自選股 | 多清單、gist 同步 | 不讀寫本外掛的清單 |
| 看盤 | 跑馬燈、報價總表、快覽 | 完整 K 線（平移縮放）、技術指標、KEY STATS |
| AI | 快覽裡的快評 | 串流研究報告、可追問、自動存檔 |

- **沒裝 App**：外掛自己運作。不會出現「在 App 開啟 ↗ (o)」，按 `o` 沒有動作，也**不會提示缺少 App**。
- **裝了 App**：每次打開面板會再偵測一次（`openInApp` 沒關掉時）。總表把游標放在一列上，或正在看快覽時，可按 `o`；快覽會出現「在 App 開啟 ↗ (o)」。點下去之後，外掛關掉自己的面板，並請 App 打開該代號。
- 偵測方式：`PATH` 上的 `stock-hq-app`，或可執行的 `~/.local/bin/stock-hq-app`。兩者都沒有時，若已註冊 `x-scheme-handler/stockhq`，則改走 `xdg-open stockhq://symbol/<代號>`。有執行檔時用的是 `stock-hq-app open <代號>`。
- 交給 App 之前會先正規化代號，所以 `TW:2330` 打開的是 `2330.TW`。
- App 沿用本外掛的 `agentCommand` 與 Omarchy 主題，不讀寫 `watchlists.json`。
- 不想顯示連結：`omarchy bar set io.github.siygle.stock-hq openInApp false --json`

## 進階設定

介面選項寫在 `~/.config/omarchy/shell.json` 裡這個外掛的項目，改完即時生效。自選清單不在這個檔裡。抓回來的報價與圖表快取在 `~/.local/state/omarchy-stock-hq/cache.json`。

清單檔、快取、匯出檔與 AI 答案都只有擁有者可讀：檔案 `0600`、資料夾 `0700`。舊版留下的較寬權限會在啟動時收緊。

### 自選清單檔

```sh
$EDITOR ~/.local/share/omarchy-stock-hq/watchlists.json
```

存檔後面板會重新讀取。`⚙` → `Export` 把一份日期檔寫到你選的資料夾，`Import` 讀回一份。

匯出檔一定是你自己的 `0600` 檔案。資料夾裡已經有同名檔、但不是你的（或是捷徑連結）時，不會動它，改存成 `omarchy-stock-hq-日期-XXXXXX.json`；資料夾沒辦法放私密檔（例如不支援權限的隨身碟）時，匯出會失敗並顯示原因。

清單有上限：最多 50 個清單、每個清單 200 個代號、代號 32 字元、清單名稱 80 字元，整個檔案 256 KB。匯入檔或 gist 超過上限時整份不讀，gist 也不會被本機覆蓋。

```json
{
  "version": 1,
  "activeWatchlist": 0,
  "watchlists": [
    { "name": "Main", "symbols": ["AAPL", "NVDA", "SPCX", "GOOGL"] },
    { "name": "Taiwan", "symbols": ["2330.TW", "0050.TW"] }
  ]
}
```

檔案還不存在時，才用設定裡的 `watchlists` 或 `symbols` 建立它。

### Gist 同步

點面板底部的 `Create sync gist`，會建立一個私密 gist（檔名預設 `stocks.json`）並記下 id。也可以指定既有 gist：

```sh
omarchy bar set io.github.siygle.stock-hq gistId https://gist.github.com/<you>/<id>
```

每次更新都會先拉 gist。你在 gist.github.com 上的修改會取代本機清單；在面板裡改清單（或匯入）會推回去。兩邊都改過時，以 gist 為準。目前選中哪一個清單不放進 gist，各台電腦各自記住。

gist 裡可以是和 `watchlists.json` 相同的多清單 JSON，也可以是 `{"symbols": [...]}`、JSON 陣列，或純文字（一行一個代號，或用逗號分隔，`#` 後面是註解）。後面這幾種會變成單一清單 `Main`。

全部透過已登入的 `gh`（`gh auth login`）。外掛不保存 token，gist 內容從 stdin 送給 `gh`，不放在命令列上。

### AI 快評

快覽在背景執行你設定的 AI 命令列工具，把輸出串流顯示成 Markdown。每檔保留最新一份成功的答案，預設路徑是 `~/.cache/omarchy-stocks/agent/<代號>.md`（若設定了 `XDG_CACHE_HOME`，則改放在那下面的 `omarchy-stocks/agent/`）。

提問從 stdin 傳給工具，不放在命令列參數上（其他本機使用者看得到 `ps` 的參數）。舊設定裡單獨的 `"{prompt}"` 參數會被忽略；只有嵌在更大參數裡的 `{prompt}`（例如 `"--prompt={prompt}"`）才會代進參數。

在設定頁的 `Agent` 列選擇要用的工具。選項來自本機已安裝的 Omarchy 代理人（`omarchy-default-agent --installed`），目前支援 `Claude` 與 `Codex`；模型仍由各 CLI 自己決定。這只記在本外掛的 `agentProvider`，不會改系統預設代理人。

```sh
# 設定頁的 Claude / Codex（通常不用手動設）
omarchy bar set io.github.siygle.stock-hq agentProvider claude
omarchy bar set io.github.siygle.stock-hq agentProvider codex
# 自訂工具：先選 Custom，再設命令。提問走 stdin
omarchy bar set io.github.siygle.stock-hq agentProvider custom
omarchy bar set io.github.siygle.stock-hq agentCommand '["claude","-p","--allowedTools=WebSearch,WebFetch"]' --json
# 自訂預設提問
omarchy bar set io.github.siygle.stock-hq agentPrompts '[{"name":"繁中快評","prompt":"用繁體中文分析 {name} ({symbol})，最新報價：{quote}"}]' --json
```

提問可用 `{symbol}` `{name}` `{exchange}` `{currency}` `{price}` `{change}` `{changePct}` `{dayLow}` `{dayHigh}` `{week52Low}` `{week52High}` `{volume}`，以及 `{quote}`（報價欄位加上目前圖表區間的技術面說明，組成 JSON）。

已經寫了 `{quote}` 的提問會照填完的原文送出。沒寫的（例如直接打「這支股票近期的風險？」）會自動在前面加上目前代號與最新報價，所以仍然知道在問哪一檔。

### 依 Prompt 產生追蹤清單

總表清單列的 `+ From prompt` 打開這一頁：

1. 輸入主題，例如 `台股 AI 伺服器散熱供應鏈`。
2. `Max symbols` 是**上限，不是目標**：預設 `20`，可填 1–200。AI 依研究結果決定要列幾檔，超過上限的部分外掛會截掉並註明。這個數字會記住（`screenerMaxItems`）。
3. 要的話勾 `Research report`，另外產生一份繁中研究報告（主題範圍、入選、落選、風險、來源）。
4. 按 `Start research`（或在主題欄按 Enter）。工作在背景跑，可以關掉面板或去看別的清單，回來時進度還在；`Cancel` 可中止。同一時間只會跑一個 AI 行程：快覽的 AI 快評正在跑時不能開始，反之亦然。
5. 完成後進入預覽：每列有代號、名稱、理由、市場與來源數，以及 Yahoo 查價結果（`✓ Yahoo`、`Not found`、`Yahoo error`、`Unsupported type`）。**查無（Not found）或查價失敗的代號預設仍勾選**，加入後總表會顯示 `Not Found`，你可以先取消勾選。指數、加密貨幣等非股票／ETF 標為 `Unsupported type`，預設不勾。
6. 可改清單名稱，按 `Add as list` **新增一個清單**並切過去；已有 50 個清單時不能新增。`Discard` 放棄，不改任何清單。有報告時 `Open report ↗` 用系統預設程式開啟。

之後它就是一般清單，可改名、刪除、匯出、gist 同步（開了 gist 時，新增會推上去，和 `+ List` 一樣）。

**AI 怎麼跑。** 外掛在 `~/.local/share/omarchy-stock-hq/screener/<工作ID>/`（`0700`）建一個新的工作資料夾，`cd` 進去並以獨立 `timeout`（上限 600 秒）執行 AI 工具，把說明與主題從 stdin 傳過去（也存成該資料夾的 `instructions.md`），**不放在命令列參數上**。AI 必須把結果寫成該資料夾裡的 `watchlist.json`（有勾報告時再加 `report.md`）；它印到 stdout 的內容只當進度日誌，以純文字顯示。

**用哪個工具。** 和 AI 快評共用設定頁的 `Agent` 選擇。`Claude` 使用受限模式（`["claude","-p","--restricted","--strict-mcp-config","--tools=WebSearch,WebFetch,Write","--allowedTools=WebSearch,WebFetch,Write"]`）：`--restricted` 將檔案寫入限制在私人工作資料夾內並忽略使用者／專案設定、`--strict-mcp-config` 不載入使用者 MCP server、`--tools` 只開放網頁查詢與寫檔。`Codex` 使用 `["codex","--search","exec","--sandbox","workspace-write","--skip-git-repo-check","-"]`（`-` 表示提問走 stdin；`--search` 開啟即時網頁搜尋；工作資料夾寫檔靠 `workspace-write`，不再使用已移除的 `--full-auto`）。其他工具請在設定頁選 `Custom`，確認它能上網查資料、也能在目前資料夾寫檔，必要時另設 `screenerCommand`：

```sh
# 自訂工具時，可單獨指定依 Prompt 產生清單用的命令
omarchy bar set io.github.siygle.stock-hq agentProvider custom
omarchy bar set io.github.siygle.stock-hq screenerCommand '["codex","--search","exec","--sandbox","workspace-write","--skip-git-repo-check","-"]' --json
# 預設檔數上限
omarchy bar set io.github.siygle.stock-hq screenerMaxItems 30
```

沒有網路搜尋工具的 CLI 也能跑，但結果會差很多。找不到指令時，頁面會說明並停止。

**結果怎麼檢查。** AI 的輸出一律當作不可信資料：

- `watchlist.json` 超過 256 KB、不是合法 JSON（包括包在 Markdown 圍欄裡）、缺 `version` / `name` / `items` 或 `version` 不是 `1` 時，整份不用，並顯示原因；工作資料夾會留著方便檢查。
- 其餘問題只丢掉該列並在預覽註明：代號不合規則、重複、沒有理由、沒有任何 `https` 來源、指數或加密貨幣、清單外的市場（例如 `.L`、`.AS`）。
- 代號必須帶 Yahoo 後綴：上市 `2330.TW`、上櫃 `6488.TWO`、港股四碼 `0700.HK`、美股股別用連字號 `BRK-B`。只有 `market` 是 `TW` / `TWO` 的純數字代號會自動補後綴；其他沒有後綴的（美股除外）直接丢掉，因為 Yahoo 上的裸 `2330` 是另一家公司。
- 允許的市場：`US` `TW` `TWO` `HK` `JP`（含 2024 年後東證英數混合代號如 `285A.T`）`KR` `KQ` `SS` `SZ` `SG` `TH` `ID` `MY` `AU`。股票與 ETF 都可以。
- 名稱、理由都當純文字（清單名 80 字、公司名 128 字、理由 500 字）。來源只收 `https`，會去掉帳密與像 token 的參數，最多 5 筆；外掛不會從預覽開啟這些連結。
- 報告上限 1 MB，只會以檔案開啟，不在面板裡渲染。

**存在哪裡。** 加入的清單和其他清單一樣只有名稱和代號。完整結果（理由、來源、原始主題、清洗註記）另存在 `~/.local/share/omarchy-stock-hq/reports/<YYYYMMDD-HHMMSS>-<6 碼隨機字元>-<ASCII 名稱>.json`（名稱只保留英數字並轉成小寫、以 `-` 相連，最多 40 字；中文等非拉丁字母的名稱一律變成 `watchlist`，例如 `20261201-093015-k3x9qa-watchlist.json`），有報告時同名 `.md`，都是 `0600`（資料夾 `0700`）。存好後工作資料夾會刪掉；結果被拒絕時則保留。關掉 shell 會中斷進行中的工作。

### 介面語言與台股中文簡稱

外掛介面支援 English 與繁體中文（台灣）。預設是「依照系統語系」，跟隨 Omarchy 的 Setup > Region > Language（`~/.config/omarchy/language`）。也可以在設定頁選 `English` 或 `繁體中文`，只改這個外掛、不改系統語言。系統語系不是 `en` 或 `zh-TW` 時（包括 `zh-CN`）會退回英文，不會誤用繁中目錄。產品名稱（Claude、Codex、Omarchy、Stock HQ、JSON）不翻譯。設定頁、清單、報價表欄位、個股頁（統計、技術分析、AI 工具）、依 Prompt 產生清單、Gist 狀態與畫面上的錯誤訊息也都跟著這個語言；日期（星期、月份）依介面語言顯示。不翻譯的內容：股票代號、價格與漲跌箭頭、你自己取的清單名稱、Yahoo 回傳的公司與交易所名稱、送給 AI 工具的提示詞與篩選系統提示詞，以及 watchlists.json、Gist、cache.json 裡存的內容（預設清單名稱如 `Main`、`List 2`、`Prompt list 2026-12-01` 照舊以英文存檔）。成交量單位維持 K/M/B，`1D`、`5D`、`52w` 等縮寫保留。

介面語言是繁體中文時（明確選擇，或依照系統語系解析為 `zh-TW`），`.TW` 與 `.TWO` 代號在報價表與個股頁顯示交易所的中文簡稱（例如 `2330.TW` 台積電、`6488.TWO` 環球晶），只影響顯示：資料裡的名稱、送給 AI 工具的 `{name}`、cache.json、watchlists.json 與 Gist 仍是 Yahoo 的英文名稱。名稱清單來自 TWSE OpenAPI（`exchangeReport/STOCK_DAY_ALL`，上市）與 TPEx OpenAPI（`tpex_mainboard_quotes` 上櫃、`tpex_esb_latest_statistics` 興櫃），存在 `~/.local/state/omarchy-stock-hq/tw-names.json`（0600），一天最多更新一次，失敗時每小時最多重試一次；查不到或下載失敗就顯示 Yahoo 名稱。其他市場與交易所名稱不翻譯。

```sh
omarchy bar set io.github.siygle.stock-hq uiLanguage system
omarchy bar set io.github.siygle.stock-hq uiLanguage en
omarchy bar set io.github.siygle.stock-hq uiLanguage zh-TW
```

### 其他設定

```sh
omarchy bar set io.github.siygle.stock-hq tickerWidth 260
omarchy bar set io.github.siygle.stock-hq scrollSpeed 30
omarchy bar set io.github.siygle.stock-hq currency EUR
omarchy bar set io.github.siygle.stock-hq compact true --json
```

| 設定 | 預設 | 說明 |
|---|---|---|
| `watchlistsPath` | `~/.local/share/omarchy-stock-hq/watchlists.json` | 自選清單檔 |
| `symbols` / `watchlists` | `["AAPL","NVDA","SPCX","GOOGL"]` | 只在清單檔還不存在時用來建立 |
| `refreshMinutes` | `5` | 更新間隔，最少 1。設定頁裡也可以改 |
| `fontFamily` | `""`（跟隨主題／工作列） | `Theme`、`Mono`、`Sans`、`Serif`，或設定頁的 `Custom`（最多 80 字） |
| `fontSize` | `13` | 內文像素，限制在 `11`–`14`，避免表格超出面板 |
| `tickerWidth` | `180` | 跑馬燈寬度（px），最少 80 |
| `scrollSpeed` | `20` | 捲動速度（px/s）。`0` 表示不捲動 |
| `compact` | `false` | 跑馬燈不顯示價格，例如 `AAPL ▲0.42%` |
| `chartRange` | `1d` | `1d` `5d` `1mo` `6mo` `1y`，對應面板上的 `1D` `5D` `1M` `6M` `1Y` |
| `currency` | `""`（原幣別） | 全部換算成這個幣別，例如 `EUR` |
| `currencies` | `["USD","EUR","GBP","JPY","CHF"]` | 幣別 chip 循環的清單 |
| `upColor` / `downColor` | 主題的 green / red | 十六進位色，例如 `"#a6e3a1"`。主題沒有 green 時漲用 `#5fbf6f`，沒有 red 時跌用工作列的 urgent 色 |
| `sortKey` / `sortDesc` | `""` / `true` | 表格排序。`""` 表示清單原順序 |
| `gistId` | `""`（關） | gist id 或 URL |
| `gistFile` | `stocks.json` | gist 裡的檔名 |
| `uiLanguage` | `system`（依照系統語系） | 介面語言：`system`、`en` 或 `zh-TW`。`system` 跟隨 Omarchy 語言；其他語系（包括 `zh-CN`）退回英文 |
| `agentProvider` | 未設（視為 `claude`；若已自訂 `agentCommand` / `screenerCommand` 則視為 `custom`） | 設定頁的工具選擇：`claude`、`codex` 或 `custom`。不改系統預設代理人 |
| `agentCommand` | `["claude","-p","--allowedTools=WebSearch,WebFetch"]` | `custom` 時 AI 快評的參數；提問走 stdin。選 `claude` / `codex` 時由外掛對照表決定 |
| `agentPrompts` | Quick take / Technical / News & catalysts | `[{"name": …, "prompt": …}]` |
| `screenerCommand` | 未設（`custom` 時沿用 `agentCommand`；預設 Claude 指令會加上 `Write`） | `custom` 時依 Prompt 產生清單用的參數；說明走 stdin |
| `screenerMaxItems` | `20` | 依 Prompt 產生清單的檔數上限（1–200），是上限不是目標 |
| `openInApp` | `true` | 裝了 stock-hq-app 時要不要顯示連結 |

### 給快捷鍵用的指令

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

`detail` 打開該代號的快覽。`analyze` 同樣打開，並跑第一個 AI 預設提問。`pause` 是暫停／繼續，和右鍵一樣。

## 常見問題

**需要 API 金鑰嗎？** 不需要。報價與匯率來自 Yahoo Finance。

**一定要裝 stock-hq-app 嗎？** 不用。外掛本身就是完整的看盤工具。

**AI 快評沒反應？** 先在終端機確認設定頁選的工具（預設 `claude`）能直接執行。要換工具，用設定頁的 `Agent` 列，或把 `agentProvider` 設成 `custom` 再改 `agentCommand`。

**我的資料誰讀得到？** 自選清單、快取、匯出檔、AI 答案與依 Prompt 產生的結果都是擁有者專用（檔案 `0600`、資料夾 `0700`）。

**依 Prompt 產生清單失敗，說 the agent did not write watchlist.json？** 你的 AI 工具大概沒有寫檔權限。設定頁選 `Claude` 或 `Codex` 即可；自訂工具請確認它能在目前資料夾寫檔。工作資料夾會保留，可打開看 AI 做了什麼。

**顏色怎麼來？** 跟隨目前主題的 `colors.toml`。可用 `upColor` / `downColor` 自訂。

**怎麼移除？**

```sh
omarchy plugin remove io.github.siygle.stock-hq
```

## 開發

在這個儲存庫的根目錄：

```sh
node --test test/*.test.js
/usr/lib/qt6/bin/qmllint -I /usr/share/omarchy/shell *.qml
omarchy plugin validate "$PWD"
omarchy plugin add "$PWD" --enable
rsync -a --delete --exclude .git ./ ~/.config/omarchy/plugins/io.github.siygle.stock-hq/
omarchy restart shell
qs log -p /usr/share/omarchy/shell --tail 100
```

`omarchy plugin add "$PWD"` 會把一份複本裝進 `~/.config/omarchy/plugins/`。QML 依 shell 行程快取，改完要重啟 shell 才會載入。

`Model.js` 放所有不需要 QML 的邏輯（解析、格式化、匯率、圖表幾何、清單、技術指標、表格、gist 與 agent 指令），可以用 Node 直接測。`Panel.qml` 管狀態，`QuoteTable.qml` 是總表，`DetailView.qml` 是快覽，`ScreenerView.qml` 是依 Prompt 產生清單的頁面，`GistSync.qml`、`AgentRunner.qml` 與 `ScreenerJob.qml` 分別包 `gh`、AI 快評與依 Prompt 產生清單的行程。

`test/*.test.js` 需要 Node 18+；QML 部分（qmllint、`qmltestrunner` offscreen）需要 Qt 6 的 `qmllint` 與 `qmltestrunner`（`/usr/lib/qt6/bin/`），沒有時那幾項會略過或失敗。`test/fixtures/fake-agent-*.sh` 是假的 AI 工具，用來測合法與畸形的 `watchlist.json`。

## 致謝

建立在 [@5d0tal1gat0r](https://github.com/5d0tal1gat0r) 的 [omarchy-stocks](https://github.com/5d0tal1gat0r/omarchy-stocks) 之上。跑馬燈、Yahoo Finance 的抓取與解析、匯率換算、圖表幾何、主題配色與測試都沿用自上游，謝謝。這個 fork 加上多清單與匯入／匯出、亞洲市場代號、報價快取、技術分析、報價總表、AI 快覽與依 Prompt 產生清單、AI 工具切換（Claude / Codex / Custom）、繁體中文介面與台股交易所中文簡稱、gist 同步，以及只有裝了 stock-hq-app 才出現的開啟連結。

## 授權

MIT，見 [LICENSE](LICENSE)。保留 omarchy-stocks 的原始版權聲明（Copyright (c) 2026 5d0tal1gat0r）。
