# 專案庫管理（Repository Management）

| 項目 | 內容 |
|---|---|
| 子專案 | `app/repository/` |
| 職責 | 前置檢查、建立索引、篩選批次、取得、呼叫分析子專案、彙整報告；提供五個子專案共用的函式庫 |
| 依據 | `README.md` 目標 G1～G4 與第 1、3、4、6、7 節；`doc/metadata.md` 契約 1.0.0；決議 D5、D6、D8、D10–D13、D16–D21、D23、D25–D27、D29、D32–D36 |
| 憲章 | `.claude/memory/constitution/` 的 SA-1～SA-5，逐條對照見第 21 節 |
| 狀態 | 設計草案，尚未實作。第 18 節的設計決定待專案負責人確認；第 17 節的五個角色都由專案負責人兼任，不記錄姓名，SA-5.2 為部分符合（第 21 節） |
| 最後更新 | 2026-12-09 |

本文件只定義專案庫管理自己的規則。主 `README.md` 與 `doc/metadata.md` 已定義的規則以引用表示，不在此重複，兩者有出入時以被引用的文件為準。術語定義見第 20 節。

## 1. 目的、職責與邊界

### 1.1 目的

給管理者的摘要：

+ 稽核執行者輸入一組名稱結構，專案庫管理就對符合的一批 CodeHub 專案取得最新資料、依序執行四項分析，產出每個專案一份專案報告，以及整批一份批次總覽。
+ 它對主 README 四個目標的貢獻：

| 目標 | 專案庫管理的貢獻 |
|---|---|
| G1 盤點 | ① 建立索引 |
| G2 批次 | ② 篩選批次 |
| G3 健康檢查 | ③ 取得四項分析需要的本地資料；④ 依序呼叫四個分析子專案 |
| G4 報告 | ⑤ 彙整專案報告與批次總覽 |

+ 報告的讀者與用途（誰依報告決定哪些專案要處理）尚未確認，列為假設 A13；目前是否已有人工稽核做法可供對照，列為假設 A14。兩者以早期驗證 V2 確認（第 19 節）。

### 1.2 負責與不負責

| 負責 | 不負責（負責者） |
|---|---|
| 唯一呼叫 CodeHub API 與遠端專案庫的子專案（D16） | 四項分析的規則、門檻與 `data` 內容（各分析子專案） |
| 寫入 `projects.json`、`project.json`、`codehub/*.json`、`cache/git/`、`cache/report/`、`cache/tmp/` | 寫入 `analysis/*.json`（各分析子專案） |
| 依序呼叫四個分析子專案並傳入 `run_id`（D32） | 生態系容器的啟動（第三方函式庫狀態子專案） |
| 提供共用函式庫（第 11 節） | 工具映像檔的內容（`conf/docker/env/`，`README.md` 7.3 節） |
| 在批次總覽記錄稽核軌跡（14.3 節） | 稽核帳號與權杖的核發、範圍與輪替（CodeHub 管理員）；設定檔的建立與保管（稽核執行者） |
| | 報告的發布與分享（稽核執行者，人工） |
| | 稽核發現的修正與處理進度追蹤（各專案的負責團隊，假設 A18） |
| | 定期自動執行（目前由稽核執行者手動執行；是否需要，見假設 A13） |

### 1.3 外部角色與介面

| 外部角色或系統 | 方向 | 交換內容 | 介面 |
|---|---|---|---|
| 稽核執行者 | 輸入 | 名稱結構與選項 | task-fwk 命令（3.3 節）或執行檔（3.1 節） |
| 稽核執行者 | 輸入 | CodeHub 位址與權杖 | `cache/conf/codehub`（`README.md` 第 6 節） |
| 稽核執行者 | 輸出 | 進度與統計（標準輸出）、警告與錯誤（標準錯誤輸出）、結束碼 | 終端機 |
| 報告讀者 | 輸出 | 專案報告與批次總覽 | `cache/report/` 下的 Markdown 與 CSV（第 9 節）；如何送達讀者不在本工具範圍 |
| CodeHub REST API v4 | 讀取 | 專案物件、保護分支、權杖擁有者 | HTTPS（5.2 節），只讀 |
| CodeHub 遠端專案庫 | 讀取 | 分支與提交 | git over HTTPS（7.2 節），只讀 |
| 四個分析子專案 | 雙向 | 呼叫參數與環境變數（送出）；結果檔與結束碼（收回） | 第 8 節 |
| task-fwk 與工具容器 | 執行環境 | 掛載與環境變數 | `README.md` 第 7 節；`doc/task-fwk.md` |

### 1.4 處理流程與專案狀態

`audit` 的處理順序（行為視圖）：

1. 前置檢查、讀取設定、檢查選項（第 4 節）。
2. 取得執行鎖，產生 `run_id`（10.1 節）。
3. 呼叫 `GET /user` 取得執行身分（14.3 節）。
4. ① 建立或沿用索引（第 5 節）。失敗時以結束碼 `1` 結束，不產生報告。
5. ② 篩選批次（第 6 節）。
6. 依批次清單順序，對每個專案先執行 ③ 取得，再執行 ④ 四項分析；一個專案處理完才處理下一個（第 7、8 節，RD17）。
7. ⑤ 彙整（第 9 節）。
8. 釋放執行鎖，刪除暫存（第 10 節）。

專案在一次批次中的狀態（狀態視圖）：

| 狀態 | 事件或條件 | 下一個狀態 | 總覽中的取得結果 | 規則 |
|---|---|---|---|---|
| 索引中 | 分叉、已封存，或同名 | 已排除 | 不列於總覽表；同名者列於例外 | 6.2 節 |
| 索引中 | 不符合任何名稱結構 | 不在批次 | 不列出 | 6.2 節 |
| 索引中 | 符合名稱結構，且沒有同名 | 待處理 | — | 6.2 節 |
| 待處理 | 先前的專案觸發批次中止 | 未處理 | `not_run` | 8.2 節 |
| 待處理 | `path` 未通過防禦檢查，或 git 失敗 | 取得失敗 | `error` | 7.5 節 |
| 待處理 | git 成功，`project.json` 已寫入 | 已取得 | `ok` | 7.5 節 |
| 已取得 | 四項分析都已呼叫或因執行檔不存在而略過 | 已分析 | `ok` | 8.2 節 |
| 已取得 | 某項分析回傳 `2` | 已分析；其後的專案改為未處理 | `ok` | 8.2 節 |
| 取得失敗、未處理、已分析 | ⑤ 彙整 | 已彙整 | — | 第 9 節 |
| 任何狀態 | 收到 SIGINT 或 SIGTERM | 批次中斷，不彙整 | — | 第 13 節 |

結構視圖見第 2 節與 `doc/metadata.md` 第 2、5 節；執行鎖的狀態見 10.1 節。

## 2. 目錄配置

### 2.1 原始碼

```
app/repository/
├── README.md
├── src/
│   ├── repository.sh       執行檔，提供 index、list、audit、clean 子命令（第 3 節）
│   └── lib/
│       ├── common.sh       共用函式庫，五個子專案都載入（第 11 節）
│       ├── codehub.sh       CodeHub API 呼叫：權杖標頭、分頁、重試（5.2 節）
│       ├── index.sh        ① 建立索引
│       ├── batch.sh        ② 篩選批次
│       ├── fetch.sh        ③ 取得
│       ├── analyze.sh      ④ 呼叫分析子專案
│       ├── report.sh       ⑤ 彙整
│       └── clean.sh        執行鎖、暫存與孤兒目錄清理
└── test/
    ├── <主題>.bats         依第 15 節的測試欄分檔
    └── fixtures/           假的設定檔、CodeHub API 回應、本地 bare 專案庫
```

### 2.2 讀寫的 cache 路徑

| 路徑 | 讀寫 | 說明 |
|---|---|---|
| `cache/conf/codehub` | 讀 | 存取設定（`README.md` 第 6 節） |
| `cache/metadata/projects.json` | 讀寫 | 索引（契約 5.1 節） |
| `cache/metadata/<專案名稱>/project.json` | 讀寫 | 專案資訊與取得紀錄（契約 5.2 節） |
| `cache/metadata/<專案名稱>/codehub/*.json` | 寫 | CodeHub API 原始資料（契約 5.3 節） |
| `cache/metadata/<專案名稱>/analysis/*.json` | 讀 | 結果檔，彙整時讀取（契約 5.4 節） |
| `cache/git/<專案名稱>/` | 寫 | 本地專案庫（7.1 節） |
| `cache/report/<專案名稱>/` | 寫 | 專案報告（9.2 節） |
| `cache/report/_runs/<run_id>/` | 寫 | 批次總覽（9.2 節） |
| `cache/tmp/` | 寫 | 執行鎖與暫存（第 10 節） |

`<專案名稱>` 取 CodeHub 的 `path`（`README.md` 4.3 節，D23）。

### 2.3 保留名稱

`projects.json` 與 `_runs` 是 `cache/metadata/`、`cache/report/` 下的固定名稱。`path` 等於保留名稱（不分大小寫）的專案，視為未通過路徑防禦檢查（`README.md` 4.3 節），不建立任何目錄（RD13）。依 CodeHub 文件，`projects.json` 是合法的 `path`，`_runs` 不是（`path` 須以英數字開頭與結尾）（假設 A10，19.1 節）；兩者都保留此檢查。

## 3. 命令介面

### 3.1 執行檔

在工具容器內，以專案根目錄為工作目錄執行：

```bash
bash app/repository/src/repository.sh <子命令> [選項]
```

| 子命令 | 執行步驟 | 選項 |
|---|---|---|
| `index` | ① 重新取得索引 | — |
| `list` | 索引不存在時先執行 ①；再執行 ② 並列出批次清單，不取得、不分析 | `--pattern`（必填）、`--max-projects` |
| `audit` | 1.4 節的完整流程 | `--pattern`（必填）、`--refresh-index`、`--max-projects` |
| `clean` | 列出孤兒目錄與殘留暫存（10.3 節） | `--apply`、`--unlock` |

| 選項 | 說明 |
|---|---|
| `--pattern <結構>` | 名稱結構；可重複指定，或以逗號分隔多個（6.1 節） |
| `--refresh-index` | 不沿用既有索引，重新取得（D20） |
| `--max-projects <N>` | 批次專案數上限，1～1000 的整數，預設 `100`（假設 A11）。`audit` 超過時不執行；`list` 超過時照常列出，並提示 `audit` 會拒絕執行（6.3 節） |
| `--apply` | 刪除 `clean` 列出的目錄 |
| `--unlock` | 移除殘留的執行鎖（10.1 節） |

| 環境變數 | 說明 |
|---|---|
| `AUDIT_CACHE_DIR` | cache 目錄，預設 `<專案根目錄>/cache`；測試時指向暫存目錄 |
| `CLI_REPO_MAPPING_DIR` | 專案根目錄的主機路徑，由 task-fwk 提供，原樣傳給分析子專案 |
| `REPORT_UTC_OFFSET` | 報告顯示時間的時差，格式 `±HH:MM`，範圍 `-12:00`～`+14:00`，預設 `+08:00`（9.6 節） |
| `AUDIT_ANALYSIS_TIMEOUT` | 單一專案單項分析的逾時秒數，1～86400 的整數，預設 `1800`（假設 A12） |

環境變數為空字串時，視同未設定而採用預設值；不在範圍內時以結束碼 `2` 結束。

### 3.2 結束碼

| 結束碼 | 意義 |
|---|---|
| `0` | 完成；每個專案的取得結果為 `ok`，且沒有任何分析結果計為失敗（9.1 節）。分析發現的問題（`fail`、`warn`）屬稽核結果，不影響結束碼 |
| `1` | 完成，但至少一個專案的取得結果為 `error`，或有分析結果計為失敗；或 ① 失敗；或批次中止（8.2 節） |
| `2` | 前置檢查失敗、選項或環境變數錯誤、批次超過上限、或執行鎖被占用；除了 ① 已寫入的索引外，不寫入任何檔案 |
| `3` | 沒有符合名稱結構的專案（D17、RD2）；不取得、不分析、不產生報告 |
| `130`、`143` | 收到 SIGINT、SIGTERM 而中斷；釋放執行鎖、刪除暫存，不產生報告 |

+ `index` 回傳 `0`、`1`、`2`。
+ `list` 回傳 `0`、`1`（① 失敗）、`2`、`3`。
+ `clean` 回傳 `0`、`1`（有目錄刪除失敗，並列出失敗的目錄）、`2`（前置檢查失敗、索引不存在或執行鎖被占用）。

### 3.3 task-fwk 命令（待建立）

| 命令 | 對應 |
|---|---|
| `do audit --pattern=<結構>[,<結構>…] [--refresh-index] [--max-projects=<N>]` | `repository.sh audit` |
| `do repo index` | `repository.sh index` |
| `do repo list --pattern=<結構>[,<結構>…]` | `repository.sh list` |
| `do repo clean [--apply] [--unlock]` | `repository.sh clean` |

命令腳本以 Docker-outside-of-Docker 啟動工具容器（`README.md` 7.4 節），不傳遞權杖；權杖由工具容器內的腳本讀取 `cache/conf/codehub`：

```bash
docker run --rm -i ${CLI_CONF_TTY} \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v "${CLI_REPO_MAPPING_DIR}:/usr/local/repo" \
    -e CLI_REPO_MAPPING_DIR="${CLI_REPO_MAPPING_DIR}" \
    -e REPORT_UTC_OFFSET="${REPORT_UTC_OFFSET}" \
    "${ENV_IMAGE_NAME}" \
    bash app/repository/src/repository.sh audit --pattern "${ATTR_PATTERN}" || exit $?
```

+ 工具映像檔不存在時，命令提示先執行 `do test env`，以結束碼 `2` 結束。
+ 命令名稱不含 `-`、巢狀不超過兩層（`doc/task-fwk.md` F1、F18）。
+ `REPORT_UTC_OFFSET` 於建立命令時加入 `do.rc`；未加入時傳入空字串，依 3.1 節採用預設值。

## 4. 前置檢查與設定讀取

設定檔的位置、格式、解析規則與必要鍵見 `README.md` 第 6 節（D6、D10、D12、D26、D27）。主 README 未定義的情況，補充如下（RD16）：

+ 去除每行行尾的 `\r`（在 Windows 編輯的檔案），以及鍵與值前後的空白。值不去除引號，引號視為值的一部分。
+ 不含 `=` 的非註解行，或同一鍵出現兩次以上，視為格式錯誤。
+ 必要鍵的值為空字串，視同缺少該鍵（D27）。
+ 必要鍵以外的鍵略過，不視為錯誤。

共用函式庫依需要的權限，提供兩個函式（14.1 節）：

+ `audit_preflight`：只確認設定檔存在、可讀取、格式正確且含必要鍵，不保留任何值；四個分析子專案使用。
+ `audit_config_load`：執行同樣的檢查後，把值讀入**不 export** 的 shell 變數 `AUDIT_CODEHUB_URL`、`AUDIT_CODEHUB_TOKEN`；只有專案庫管理使用。子行程（分析子專案、容器）因此不會繼承權杖。

檢查失敗時，在標準錯誤輸出說明缺少什麼以及如何建立設定檔，以結束碼 `2` 結束，不呼叫任何 API，也不寫入任何檔案。

`index`、`list`、`audit` 在讀取設定後、寫入任何檔案前，依序再檢查：

1. `CODEHUB_URL` 符合 `^https?://[^/]+`，否則結束碼 `2`。為 `http://` 時，在標準錯誤輸出警告權杖將以明文傳送，並繼續執行。
2. 選項與環境變數符合 3.1、6.1 節的格式與範圍，否則結束碼 `2`。
3. 需要寫入時取得執行鎖（10.1 節），被占用時結束碼 `2`。

## 5. 建立索引（①）

### 5.1 觸發條件

索引是 CodeHub 專案資料的副本。權威來源是 CodeHub；同步方式是本節的觸發條件，不自動定期更新；報告記錄索引取得時間，讓讀者判斷資料新舊（D20）。

| 情況 | `index` | `list`、`audit` | `audit --refresh-index` |
|---|---|---|---|
| `projects.json` 不存在 | 取得 | 取得 | 取得 |
| `projects.json` 存在且通過 `audit_json_check` | 取得 | 沿用 | 取得 |
| `projects.json` 存在但未通過檢查（損毀或主版本不符） | 取得 | 警告後取得 | 取得 |

### 5.2 CodeHub API 呼叫規則

以下規則適用於本子專案的所有 API 呼叫（①、③、`GET /user`）：

| 項目 | 規則 |
|---|---|
| 位址 | `${AUDIT_CODEHUB_URL%/}/api/v4/...` |
| 權杖 | 以 `ACCESS-TOKEN` 標頭傳送；標頭內容由程序替換（process substitution）以 `curl --header @<檔案>` 讀入，不出現在命令參數中 |
| 逾時 | 連線 10 秒（`--connect-timeout 10`），單一請求 120 秒（`--max-time 120`） |
| 分頁 | `per_page=100`；依回應標頭 `X-Next-Page` 讀取下一頁，標頭為空時結束 |
| 重試 | 網路錯誤（curl 結束碼非 0）、HTTP 429、HTTP 5xx 時重試，最多 3 次，間隔 2、4、8 秒；HTTP 429 帶有 `Retry-After` 時改為等待該秒數，上限 60 秒 |
| 不重試 | 其餘 HTTP 4xx。401、403 表示權杖無效、權限不足或帳號受限（例如密碼過期，19.1 節），訊息提示檢查權杖與範圍，並附上 CodeHub 回應中的 `message`；404 表示專案不存在或不可見 |
| 平行 | 不平行，同一時間只有一個請求（N2） |

### 5.3 取得

呼叫 `GET /projects?per_page=100&order_by=id&sort=asc&page=<n>`，取完整欄位，不使用 `simple=true`（`README.md` 4.1 節）。依 `id` 遞增排序，避免取得期間新增的專案造成換頁時重複或遺漏。

CodeHub 對 offset 分頁可能設有筆數上限；本工具假設索引筆數在上限內（假設 A19），超過時的回應依 5.4 節「任一頁失敗」處理。

### 5.4 寫入

1. 合併各頁回應為一個陣列。
2. 移除機敏欄位 `runners_token`、`import_url`（後者可能含有匯入來源的帳號密碼），並記錄於 `source.removed_fields`（R8、D34、RD11；假設 A2）。
3. 依 `path_with_namespace` 排序，加上信封後以 `audit_json_write` 原子寫入（R2）。

| 情況 | 處理 |
|---|---|
| 任一頁在重試後仍失敗 | 不寫入，既有 `projects.json` 保持不變，結束碼 `1` |
| 取得 0 筆，且既有索引多於 0 筆 | 不覆寫，提示權杖可能失效或權限被收回，結束碼 `1` |
| 取得 0 筆，且沒有既有索引 | 寫入 0 筆的索引；`index` 結束碼 `0`，`list`、`audit` 接著在 ② 得到空批次而以結束碼 `3` 結束 |

## 6. 篩選批次（②）

### 6.1 名稱結構輸入

+ 收集所有 `--pattern` 的值，以逗號分隔，去除每段前後空白，略過空字串，不分大小寫去除重複，保留輸入順序。
+ 處理後的結構須為 1～20 個，每個 1～255 字元，否則結束碼 `2`。
+ 每個結構只能含英數字、`.`、`_`、`-`、`*`、`?`。其他字元（例如 `[`、`/`、空白）會改變 Bash 樣式比對的意義，或不可能出現在 `path` 中，以結束碼 `2` 拒絕。
+ 處理後的結構原樣記錄於 `project.json` 的 `data.matched_patterns`（D29）。

### 6.2 篩選

依 `README.md` 4.2 節的順序：排除分叉與已封存 → 名稱結構比對 → 同名檢查。實作規則：

+ 分叉指 `forked_from_project` 不為 `null`；已封存指 `archived` 為 `true`。
+ 比對以 `shopt -s nocasematch` 後的 `[[ ${path} == ${pattern} ]]` 實作（D19）。
+ 同名檢查以 `path` 轉小寫後分組；同組多於一筆時，整組排除，並在標準錯誤輸出列出各筆的 `path_with_namespace`。
+ 批次清單依 `path` 轉小寫後排序（`LC_ALL=C`），同樣的索引與名稱結構永遠得到同樣的清單與順序（N5）。

### 6.3 批次上限

`audit` 的批次專案數大於 `--max-projects`（預設 `100`）時不執行，以結束碼 `2` 結束，並提示實際數量（RD3）。上限防止誤輸入範圍過大的結構，例如 `*` 會符合索引中全部約 1,000 個專案。

### 6.4 `list` 的輸出

標準輸出為表格，每個專案一列：`path`、`path_with_namespace`、符合的名稱結構。之後列出統計：索引筆數、排除的分叉數、已封存數、同名專案數、批次專案數，以及批次專案數是否超過 `--max-projects`。

## 7. 取得（③）

依 1.4 節，每個專案在 ④ 之前執行。一個專案失敗不影響其他專案（D5）。

### 7.1 本地專案庫的形式

`cache/git/<專案名稱>/` 為 **bare 專案庫**，只含分支，不含標籤與工作目錄（RD1）：

| 項目 | 設定 |
|---|---|
| 取得方式 | `git clone --bare --no-tags` |
| 更新規則 | `remote.origin.fetch` 設為 `+refs/heads/*:refs/heads/*`，`git fetch --prune --no-tags`；遠端已刪除的分支一併刪除 |
| `HEAD` | 指向索引中的 `default_branch` |
| 歷史 | 完整歷史；不使用淺層或部分取得。維護狀態的統計期間尚未定義（`app/maintenance/README.md`），完整歷史可涵蓋任何期間；分析時也不再連線取物件 |

分析子專案以 `git --git-dir=cache/git/<專案名稱>` 唯讀；需要檔案內容時（例如第三方函式庫的清單檔），以 `git show` 或 `git archive` 取出到自己的暫存目錄，不得寫入 `cache/git/`。

### 7.2 git 認證與連線

+ 遠端位址取自索引的 `http_url_to_repo`，不含帳號或權杖，`.git/config` 中不會留下權杖。
+ 權杖以環境變數形式的 git 設定傳入，只存在於該次 git 指令的環境中，不出現在命令參數，也不 export 到 shell（RD6）：
  - `GIT_CONFIG_COUNT=1`
  - `GIT_CONFIG_KEY_0=http.<遠端來源>/.extraHeader`，其中 `<遠端來源>` 為 `http_url_to_repo` 的「協定 + 主機 + 連接埠」
  - `GIT_CONFIG_VALUE_0=Authorization: Basic <base64("oauth2:<權杖>")>`（假設 A5）
+ `http_url_to_repo` 的來源須與 `CODEHUB_URL` 相同，否則不送出權杖，該專案以 `GIT_FAILED` 失敗，訊息說明兩者不一致（假設 A6）。
+ `GIT_TERMINAL_PROMPT=0`，避免等待輸入帳號密碼。
+ 傳輸速度低於 1,000 bytes/s 持續 60 秒即中止（`GIT_HTTP_LOW_SPEED_LIMIT=1000`、`GIT_HTTP_LOW_SPEED_TIME=60`）。
+ git 指令失敗時重試，最多 2 次，間隔 5 秒。

### 7.3 clone 與 fetch

| 本地狀態 | 處理 | `data.fetch.method` |
|---|---|---|
| `cache/git/<專案名稱>/` 不存在 | clone 到 `cache/tmp/<run_id>/git/<專案名稱>/`，成功後 `mv` 到正式位置，不會留下半份本地專案庫 | `clone` |
| 存在、是 bare 專案庫，且 `project.json` 的 `project.id` 與索引相同 | 更新 `remote.origin.url` 為索引中的位址，再 fetch | `fetch` |
| 存在，但 `project.json` 不存在或 `project.id` 與索引不同（此 `path` 改由另一個專案使用） | 輸出警告，刪除該 `path` 的 `cache/git/`、`cache/metadata/`、`cache/report/` 目錄後 clone（RD15） | `clone` |
| 存在，但不是 bare 專案庫 | 輸出警告，刪除後 clone | `clone` |

### 7.4 CodeHub 資料

| 檔案 | 來源 | 規則 |
|---|---|---|
| `codehub/project.json` | 索引中的該筆專案物件，不另呼叫 API；權威來源為索引 | `source.endpoint` 記為 `/api/v4/projects`；機敏欄位已在 ① 移除 |
| `codehub/protected_branches.json` | `GET /projects/:id/protected_branches`，分頁讀取 | `data` 依 `name` 排序（R7）；沒有保護分支時 `data` 為 `[]`、`status` 為 `ok` |

API 失敗只影響該檔案：寫入 `status: error`，`error.code` 為 `CODEHUB_API_FAILED`（404 時為 `PROJECT_NOT_FOUND`）；`project.json` 仍依 git 的結果決定。

### 7.5 `project.json` 與錯誤代碼

每個專案最後寫入 `project.json`（契約 5.2 節）：

| 情況 | `status` | `error.code` | `data.default_branch` |
|---|---|---|---|
| git 成功，專案有提交 | `ok` | — | 索引的 `default_branch` |
| git 成功，專案沒有任何提交（索引的 `empty_repo` 為 `true`，或本地專案庫中沒有任何分支） | `ok` | — | `null` |
| git 回報遠端專案庫不存在 | `error` | `PROJECT_NOT_FOUND` | — |
| 其他 git 失敗，或遠端來源與 `CODEHUB_URL` 不一致 | `error` | `GIT_FAILED` | — |

錯誤代碼（`GIT_FAILED`、`CODEHUB_API_FAILED` 為契約 6.1 節的共用代碼，其餘依契約 6.1 節由本文件定義，RD12）：

| 代碼 | 意義 | 記錄位置 |
|---|---|---|
| `PROJECT_NOT_FOUND` | 遠端專案庫或 API 回應不存在；專案可能已改名、搬移或刪除，重新取得索引即可修正（`README.md` 4.3 節） | `project.json`、`codehub/*.json` |
| `GIT_FAILED` | 其他 git 失敗，包含遠端來源與 `CODEHUB_URL` 不一致 | `project.json` |
| `CODEHUB_API_FAILED` | 其他 API 失敗 | `codehub/*.json` |
| `INVALID_PATH` | `path` 未通過防禦檢查（`README.md` 4.3 節、本文件 2.3 節） | 只記錄於日誌與批次總覽；沒有可寫入的目錄，不寫入任何 JSON |

## 8. 呼叫分析子專案（④）

### 8.1 介面

四個分析子專案都提供同樣介面的執行檔：

```bash
bash app/<分析>/src/<分析>.sh --project <專案名稱> --run-id <run_id>
```

| 項目 | 規定 |
|---|---|
| 工作目錄 | 專案根目錄 |
| 輸入 | `cache/metadata/<專案名稱>/project.json` 及各自需要的上游檔案；本地專案庫以 `git --git-dir=cache/git/<專案名稱>` 唯讀（7.1 節） |
| 輸出 | `cache/metadata/<專案名稱>/analysis/<分析>.json`，信封依契約 4.2、4.3 節，`run_id` 取自參數 |
| 環境變數 | 繼承 `AUDIT_CACHE_DIR`、`CLI_REPO_MAPPING_DIR`；不含權杖 |
| 啟動 | 載入共用函式庫，呼叫 `audit_preflight`，再以 `audit_args_project` 解析參數 |
| 結束碼 | 契約 6.2 節 |

### 8.2 執行順序與結果處理

+ 同一專案依序呼叫 maintenance、protection、branch、dependency；專案與分析都不平行（RD9）。
+ `project.json` 的 `status` 不是 `ok` 時，不呼叫該專案的任何分析。
+ 每項分析以 `timeout ${AUDIT_ANALYSIS_TIMEOUT}` 執行。

| 分析的結束碼 | 處理 |
|---|---|
| `0`、`1` | 繼續；結果以分析寫入的結果檔為準（9.1 節） |
| `2` | 中止批次：不再呼叫任何分析，也不再處理其後的專案；已完成的部分照常彙整，結束碼 `1` |
| 其他（含逾時） | 依契約 6.2 節視為該專案失敗：該項分析結果為 `error`，並記錄結束碼；同一專案的其餘分析照常呼叫 |
| 執行檔不存在 | 不呼叫，輸出警告，結果為 `not_run` 且不計為失敗；讓尚未實作的分析子專案不阻擋其他分析 |

## 9. 彙整（⑤）

### 9.1 結果判定

每個專案的每項分析，依下列順序取第一個符合的條件。只讀結果檔的 `summary`，不解析 `data`（D33）：

| 順序 | 條件 | 結果代碼 | 計為失敗 |
|---|---|---|---|
| 1 | 該專案取得失敗或未處理 | `not_run` | 否（已計入取得結果） |
| 2 | 執行檔不存在 | `not_run` | 否 |
| 3 | 批次中止後未呼叫 | `not_run` | 否（批次中止已使結束碼為 `1`） |
| 4 | 結束碼不是 `0`、`1`（含逾時） | `error` | 是 |
| 5 | 結果檔不存在、未通過 `audit_json_check`，或 `run_id` 與本批次不同 | `not_run`（契約 6.3 節，D32） | 是：已呼叫卻沒有本批次的結果 |
| 6 | `status` 為 `error` | `error` | 是 |
| 7 | `status` 為 `ok` 或 `skipped` | `summary.level`（`pass`、`info`、`warn`、`fail`） | 否 |

### 9.2 輸出檔

```
cache/report/
├── <專案名稱>/                 專案報告：每個專案最新一次稽核的結果，每次執行覆寫
│   ├── report.md
│   ├── metrics.csv
│   └── findings.csv
└── _runs/
    └── <run_id>/               批次總覽：每次批次一個目錄，不覆寫、不自動刪除
        ├── summary.md
        ├── summary.csv
        └── findings.csv        本批次所有專案的 findings
```

報告檔同樣先寫入暫存檔再 `mv`（RD4）。

### 9.3 專案報告 `report.md`

1. 專案資訊：`path`、`path_with_namespace`、`name`、CodeHub 網址、符合的名稱結構、`run_id`、稽核時間、索引取得時間（D20）、取得方式與時間。
2. 總覽表：每項分析一列，列出結果與 `fail`、`warn`、`info` 的件數。
3. 每項分析一節：`metrics` 表、`findings` 表（依 `level` 由重到輕，再依 `rule`、`target` 排序），以及結果檔路徑（D33）。
4. 不含提交者姓名與電子郵件（14.4 節）。

### 9.4 批次總覽 `summary.md`

1. 執行資訊：`run_id`、開始與結束時間、執行身分、`CODEHUB_URL`、名稱結構、索引取得時間、本次是否重新取得索引。執行身分為 `GET /user` 取得的權杖擁有者 `username`；呼叫失敗時記為 `null`（未知），輸出警告，不影響批次（假設 A4）。
2. 統計：索引筆數、排除的分叉數、已封存數、同名專案數、批次專案數、取得成功數與失敗數。
3. 總覽表：每個專案一列，列出取得結果與四項分析的結果，並連結到該專案的 `report.md`。
4. 例外：同名而排除的專案（含各自的 `path_with_namespace`）、取得失敗的專案與錯誤代碼、計為失敗的分析與原因。

### 9.5 CSV 格式

+ UTF-8 含 BOM（RD10），逗號分隔，依 RFC 4180 加引號，換行為 LF，第一列為欄名。
+ 時間欄位與 JSON 相同，為 UTC 的 ISO 8601（R5），不做時差轉換。
+ 沒有值的欄位為空字串。

| 檔案 | 欄位 |
|---|---|
| `metrics.csv` | `run_id`、`analysis`、`key`、`value` |
| `findings.csv` | `run_id`、`path`、`analysis`、`rule`、`level`、`target`、`message` |
| `summary.csv` | `run_id`、`path`、`path_with_namespace`、`name`、`matched_patterns`（以 `;` 分隔）、`fetch`、`fetch_error`、`maintenance`、`protection`、`branch`、`dependency`、`index_generated_at` |

`summary.csv` 中，`fetch` 為 `ok`、`error` 或 `not_run`；`fetch_error` 為 7.5 節的錯誤代碼，取得成功時為空字串；四項分析欄位為 9.1 節的結果代碼。

### 9.6 時間顯示

Markdown 報告中的時間，由 UTC 加上 `REPORT_UTC_OFFSET`（預設 `+08:00`）顯示，格式 `YYYY-MM-DD HH:MM (UTC+08:00)`（D36、RD5；假設 A7）。採固定時差而非時區名稱，工具映像檔不需要時區資料庫，也沒有日光節約時間的換算。

### 9.7 結果標示

| 代碼 | 報告顯示 |
|---|---|
| `pass` | 通過 |
| `info` | 資訊 |
| `warn` | 警告 |
| `fail` | 不合格 |
| `error` | 失敗 |
| `not_run` | 未執行 |

## 10. 執行鎖、暫存與孤兒目錄

### 10.1 執行鎖與 `run_id`

+ 鎖為目錄 `cache/tmp/audit.lock/`，以 `mkdir` 建立（原子操作），內含 `run_id` 檔（RD7）。
+ `index`、`audit`、`clean --apply`，以及需要建立索引的 `list`，在寫入任何檔案前取得鎖。
+ 鎖被占用時，以結束碼 `2` 結束，並顯示占用中的 `run_id`。
+ `run_id` 在取得鎖之後產生。若 `cache/report/_runs/<run_id>/` 已存在（同一秒內連續執行），等到下一秒重新產生。

| 鎖的狀態 | 事件 | 下一個狀態 |
|---|---|---|
| 無 | 命令以 `mkdir` 建立成功 | 持有 |
| 無 | 兩個命令同時建立 | 只有一個成功；另一個看到「持有」，以結束碼 `2` 結束 |
| 持有 | 命令結束、出錯，或收到 SIGINT、SIGTERM，由 `trap` 移除 | 無 |
| 持有 | 程序被 SIGKILL 終止，或主機斷電 | 殘留 |
| 殘留 | 使用者確認沒有其他批次在執行後，執行 `clean --unlock` | 無 |

工具無法分辨「持有」與「殘留」，因此不自動移除鎖。

### 10.2 暫存

每次執行的暫存放在 `cache/tmp/<run_id>/`，結束時（含錯誤與中斷）由 `trap` 刪除。被強制終止而殘留的暫存，由 `clean --apply` 刪除。

### 10.3 孤兒目錄

專案改名、搬移或刪除後，舊目錄會留在 `cache/` 中（`README.md` 4.3 節）。`clean` 以本地索引判定 `cache/git/`、`cache/metadata/`、`cache/report/` 下的每個目錄（保留名稱除外）：

| 原因代碼 | 條件 |
|---|---|
| `not_in_index` | 目錄名稱不等於索引中任何專案的 `path`（不分大小寫） |
| `id_mismatch` | `cache/metadata/<名稱>/project.json` 的 `project.id` 與索引中同名專案的 `id` 不同 |
| `invalid_git_dir` | `cache/git/<名稱>/` 不是 bare 專案庫 |

+ `clean` 預設只列出目錄與原因代碼，不刪除；加上 `--apply` 才刪除列出的目錄與 `cache/tmp/` 下的殘留暫存（RD14）。
+ 索引不存在時，`clean` 以結束碼 `2` 結束，不自動取得索引。判定以本地索引為準，建議先執行 `index`。
+ `_runs/` 下的批次總覽不屬於孤兒，`clean` 不刪除（14.3 節）。

## 11. 共用函式庫 `src/lib/common.sh`

四個分析子專案從自己的執行檔載入：

```bash
source "$(dirname "${BASH_SOURCE[0]}")/../../repository/src/lib/common.sh"
```

+ 函式以 `audit_` 開頭，全域變數以 `AUDIT_` 開頭。
+ 載入時不改變呼叫端的 shell 選項（例如不設定 `set -e`），也不輸出任何內容。
+ 載入時設定 `AUDIT_ROOT`（由函式庫所在位置推得的專案根目錄）與 `AUDIT_CACHE_DIR`（環境變數優先，預設 `${AUDIT_ROOT}/cache`）。

| 函式 | 參數 | 結果 |
|---|---|---|
| `audit_preflight` | — | 第 4 節；失敗時 `exit 2` |
| `audit_config_load` | — | 第 4 節；只供專案庫管理使用 |
| `audit_args_project` | `"$@"` | 解析 `--project`、`--run-id`，設定 `AUDIT_PROJECT_PATH`、`AUDIT_RUN_ID`；缺少參數、`run_id` 不符合 `^[0-9]{8}T[0-9]{6}Z$`，或 `path` 未通過 `audit_path_valid` 時 `exit 2` |
| `audit_project_load` | — | 讀取 `AUDIT_PROJECT_PATH` 的 `project.json`；通過檢查且 `status` 為 `ok` 時設定 `AUDIT_PROJECT_ID`、`AUDIT_DEFAULT_BRANCH`、`AUDIT_GIT_DIR` 並回傳 `0`，否則回傳 `1`，由呼叫端寫入 `INPUT_UNAVAILABLE` |
| `audit_now` | — | 標準輸出：目前的 UTC 時間（R5） |
| `audit_log` | `<INFO\|WARN\|ERROR> <訊息>` | 標準錯誤輸出：`<UTC 時間> [<等級>] <generator>: <訊息>`；訊息中的權杖字串以 `***` 取代 |
| `audit_path_valid` | `<名稱>` | 只含英數字、`_`、`-`、`.`，不是 `.`、`..`，也不是保留名稱（2.3 節）時回傳 `0`，否則 `1` |
| `audit_project_dir` | `<git\|metadata\|report> <名稱>` | 標準輸出：`${AUDIT_CACHE_DIR}/<種類>/<名稱>`；名稱未通過 `audit_path_valid` 時回傳 `1`，不輸出 |
| `audit_json_write` | `<檔案>`；JSON 由標準輸入讀入 | 原子寫入（R2）；JSON 不合法時回傳 `1`，原檔不變，不留下 `.tmp` |
| `audit_json_check` | `<檔案> <schema 識別碼>` | 檔案存在、為合法 JSON、`schema` 相符、`schema_version` 主版本相符、信封必要鍵齊全時回傳 `0`，否則回傳 `1` 並將原因寫入標準錯誤輸出（R9、R10） |
| `audit_json_envelope` | `<schema 識別碼> <status> [<error.code> <error.message>]`；本體由標準輸入讀入 | 標準輸出：完整的專案檔 JSON。本體為含 `data`、`summary`、`source` 的物件，缺少的鍵填 `null`；`generator`、`run_id`、`project` 取自 `AUDIT_GENERATOR`、`AUDIT_RUN_ID`、`AUDIT_PROJECT_ID`、`AUDIT_PROJECT_PATH`；`schema_version` 取自函式庫內的版本表 |

函式庫的 bats 測試放在 `app/repository/test/common.bats`；四個分析子專案的測試也以同一組函式產生與檢查 JSON（R10）。

## 12. 非功能需求

| 編號 | 項目 | 指標與目標 | 量測方式 |
|---|---|---|---|
| N1 | 建立索引的請求數 | 1,000 筆專案時，`GET /projects` 不超過 10 次（每頁 100 筆） | 以假 API 記錄請求次數（RM-03） |
| N2 | CodeHub 負載 | 同一時間最多 1 個 API 請求或 1 個 git 傳輸 | 假 curl、假 git 記錄每次呼叫的起訖時間，任兩次不重疊（RM-33） |
| N3 | 建立索引的時間 | 1,000 筆專案、CodeHub 每頁回應時間 3 秒以內時，① 在 60 秒內完成（假設 A3） | 第一次正式執行時記錄（V3） |
| N4 | 重複取得的時間 | 專案沒有新提交時，單一專案的 ③（fetch 加保護分支 API）在 10 秒內完成（假設 A3） | 第二次正式執行時記錄（V3） |
| N5 | 可重現性 | 同樣的索引與名稱結構，批次清單與順序完全相同 | RM-07 |
| N6 | 中斷安全 | 任何時點中斷，不留下半份 JSON、半份本地專案庫或半份報告 | RM-11、RM-16、RM-18 |
| N7 | 權杖不外洩 | 權杖不出現在 `cache/conf/codehub` 以外的任何檔案、標準輸出、標準錯誤輸出、curl 與 git 的命令參數，以及分析子專案的環境變數 | RM-02 |
| N8 | 可用性 | 不適用：本工具是人工觸發的命令列批次，不是常駐服務，沒有服務時間目標 | — |
| N9 | 復原 | `cache/` 中除設定檔與批次總覽以外的資料遺失時，重新執行一次 `audit` 即可完整重建，人工修復步驟為 0；RPO 不適用。設定檔與批次總覽無法重建，本工具不備份（假設 A17） | RM-34 |

**取捨**：優先保障 CodeHub 負載（N2），犧牲批次總時間。總時間與專案數成正比：以 N4 估計，100 個專案的 ③ 至少需要 1,000 秒（約 17 分鐘），另加四項分析的時間。可接受的範圍是單次批次不超過 `--max-projects`（預設 100）個專案；需要更大批次時由稽核執行者明確放寬。

## 13. 邊界情況

| 類別 | 情境 | 處理 |
|---|---|---|
| 數值上下限 | `--max-projects`、`AUDIT_ANALYSIS_TIMEOUT`、`REPORT_UTC_OFFSET`、名稱結構的數量與長度超出範圍 | 結束碼 `2`（3.1、6.1 節） |
| 數值上下限 | 批次超過 `--max-projects` | `audit` 結束碼 `2`；`list` 照常列出並提示（6.3 節） |
| 數值上下限 | 專案或保護分支超過一頁 | 依 `X-Next-Page` 分頁，無筆數上限 |
| 數值上下限 | 索引筆數超過 CodeHub offset 分頁的上限 | 依 5.4 節「任一頁失敗」處理（假設 A19） |
| 數值上下限 | 索引取得 0 筆 | 5.4 節 |
| 空值 | 設定檔必要鍵的值為空字串 | 視同缺少該鍵，結束碼 `2`（第 4 節） |
| 空值 | 環境變數為空字串 | 視同未設定，採用預設值（3.1 節） |
| 空值 | `--pattern` 處理後為空 | 結束碼 `2`（6.1 節） |
| 空值 | 專案沒有任何提交 | `default_branch` 為 `null`（7.5 節），由分析子專案輸出 `skipped` |
| 空值 | 沒有任何保護分支 | `data` 為 `[]`、`status` 為 `ok`；與取得失敗（`status: error`、`data: null`）區分（7.4 節） |
| 空值 | `GET /user` 失敗 | 執行身分為 `null`，表示未知；與空字串區分（9.4 節） |
| 空值 | `name` 含空白或中文 | 只用於顯示；目錄與比對一律用 `path`（D23） |
| 併發衝突 | 兩個批次同時執行 | 執行鎖，後到者結束碼 `2`（10.1 節） |
| 併發衝突 | 同一秒內連續執行兩個批次 | `run_id` 等到下一秒重新產生（10.1 節） |
| 併發衝突 | 批次執行期間，CodeHub 上的專案被改名或刪除 | 該專案 `PROJECT_NOT_FOUND`，其他專案不受影響 |
| 網路中斷重試 | API 或 git 中斷 | 依 5.2、7.2 節重試；仍失敗時只影響該專案或該檔案 |
| 網路中斷重試 | 重試造成重複送出 | 只有讀取請求，沒有副作用；所有寫入皆為覆寫且原子操作，重複執行結果相同 |
| 網路中斷重試 | 使用者中斷批次（SIGINT、SIGTERM） | 釋放執行鎖、刪除暫存；已完成專案的 JSON 保留，不產生報告，結束碼 `130`、`143` |
| 時區與幣別精度 | JSON、CSV 與 `run_id` | 一律 UTC（R5） |
| 時區與幣別精度 | Markdown 報告 | 固定時差 `REPORT_UTC_OFFSET`（9.6 節） |
| 時區與幣別精度 | 幣別 | 不適用：本工具不處理金額 |
| 歷史資料遷移 | `projects.json` 主版本不符 | 自動重新取得（5.1 節） |
| 歷史資料遷移 | `project.json`、`codehub/*.json` 主版本不符 | 本次取得時覆寫 |
| 歷史資料遷移 | `analysis/*.json` 主版本不符或 `run_id` 不同 | `not_run`（9.1 節） |
| 歷史資料遷移 | `cache/git/` 下是一般（非 bare）專案庫 | 刪除後重新 clone（7.3 節） |
| 歷史資料遷移 | `cache/` 被 task-fwk 的 `--clean` 整個刪除 | `cache/conf/codehub` 一併被刪除，前置檢查以結束碼 `2` 提示重建；批次總覽遺失（N9、假設 A17） |

## 14. 安全與合規

### 14.1 最小權限

| 角色 | 需要的權限 | 不給予 |
|---|---|---|
| CodeHub 稽核帳號 | 受稽核 Group 的 Reporter 角色（假設 A20）；權杖範圍 `read_api`、`read_repository` | `api`、`write_repository` 等寫入範圍；管理員權限。索引只含此帳號可見的專案 |
| 稽核執行者（主機使用者） | 執行 Docker；讀寫專案根目錄 | 能使用 Docker 即等同主機 root（`README.md` 7.4 節），執行主機的帳號須限縮給稽核執行者 |
| 報告讀者 | 讀取報告檔 | 不需要權杖、Docker 或 `cache/` 其他內容；報告如何送達讀者由稽核執行者決定 |
| 專案庫管理 | 讀取權杖（`audit_config_load`）；掛載 `docker.sock` 只為了讓分析子專案啟動生態系容器 | — |
| 分析子專案 | 只確認設定檔存在（`audit_preflight`）；唯讀 `cache/git/` | 權杖 |
| 生態系容器 | 唯讀掛載分析子專案取出的檔案 | 權杖、`docker.sock`、`cache/` 其他內容 |

### 14.2 權杖處理

+ 只存在於 `cache/conf/codehub`（不進入版本控制，D6）、專案庫管理行程中不 export 的變數，以及單次 curl、git 指令的標頭或環境中（5.2、7.2 節）。
+ 不出現在命令參數、JSON（R8）、報告、日誌、`.git/config`，也不傳給分析子專案與容器。
+ 輸出 curl、git 的錯誤內容前，以 `***` 取代權杖字串（`audit_log`）。
+ 建議在 Linux 正式環境將 `cache/conf/codehub` 設為 `600`。

### 14.3 稽核軌跡

識別結果：

+ 對 CodeHub：權杖只有讀取範圍（14.1 節），本工具不修改任何 CodeHub 資料，沒有需要記錄的修改操作。
+ 對執行主機：每次批次覆寫 `cache/` 中的索引、專案資料與專案報告。這些資料都可重建（N9），但報告是稽核結論的依據，因此記錄每次批次由誰、何時、對哪些專案產生。

紀錄位置為 `cache/report/_runs/<run_id>/summary.md`（9.4 節）：

| 稽核軌跡要素 | 記錄內容 |
|---|---|
| 操作者 | 執行身分：權杖擁有者的 CodeHub `username`（假設 A4、A16）。工具容器以 root 執行，取不到主機帳號，因此以 CodeHub 帳號識別 |
| 操作時間 | 批次的開始與結束時間 |
| 被修改的資料 | 批次清單中每個專案的取得結果（其 `cache/` 目錄由專案名稱推得）；本次是否重新取得索引 |
| 其他 | `CODEHUB_URL`、名稱結構、索引取得時間、各專案的分析結果 |

保存：

+ 目標為至少 365 天（假設 A15）。本工具不刪除 `_runs/`，`clean` 也不刪除；超過保存期限的刪除由稽核執行者手動處理。
+ task-fwk 的 `--clean` 會刪除整個 `cache/`，包含批次總覽；是否需要備份見假設 A17。

### 14.4 資料分類與法規

+ 本子專案保存的資料：CodeHub 專案物件，以及本地專案庫（原始碼，和 git 歷史中的提交者姓名與電子郵件）。
+ 提交者姓名與電子郵件屬個人資料；是否適用個人資料保護法規與公司資料分類規範，待資安或法務窗口確認（假設 A8）。確認之前採較嚴格的做法：
  - 專案庫管理產生的報告不含提交者姓名與電子郵件（RM-23）。
  - `cache/` 只存在執行主機，不進入版本控制。
  - 分析子專案若需在結果檔中輸出提交者資訊，須在各自的 README 說明並引用 A8。
+ 原始碼可能含有寫死的密碼等機密。本工具不輸出原始碼內容；`cache/git/` 的存取權限等同執行主機上 `cache/` 的權限。

## 15. 需求與驗收

### 15.1 需求

優先級依 MoSCoW：Must（缺少則本版無法使用）、Should（應納入，可延後）、Could（有餘力時納入）。追溯欄列出服務的目標（G）、依據的決議（D）、設計決定（RD）與規則所在章節。

| 編號 | 需求 | 驗收條件 | 優先級 | 追溯 | 測試 |
|---|---|---|---|---|---|
| RM-01 | 前置檢查 | 設定檔不存在、不可讀、缺少 `CODEHUB_URL` 或 `CODEHUB_TOKEN`、必要鍵的值為空，或同一鍵重複時，每個子命令結束碼為 `2`，`cache/` 下沒有新增或修改的檔案，假 API 沒有收到請求 | Must | G1～G4；D6、D26、D27、RD16；第 4 節 | `preflight.bats` |
| RM-20 | 設定檔解析 | 以 CRLF 換行、鍵值前後有空白、含 `[codehub]` 區段、`#` 與 `;` 註解及其他鍵的設定檔，讀出的 `CODEHUB_URL`、`CODEHUB_TOKEN` 與預期相同 | Must | G1；D10、D26、RD16；第 4 節 | `preflight.bats` |
| RM-21 | 選項與環境變數檢查 | `--max-projects` 為 `0`、`1001`、`abc`，`AUDIT_ANALYSIS_TIMEOUT` 為 `0`、`86401`，`REPORT_UTC_OFFSET` 為 `+8`、`+15:00` 時，結束碼皆為 `2` 且假 API 沒有收到請求；`REPORT_UTC_OFFSET` 為空字串時報告以 `+08:00` 顯示 | Must | G2、G4；3.1 節 | `preflight.bats` |
| RM-22 | 明文傳送警告 | `CODEHUB_URL` 為 `http://codehub.test` 時，標準錯誤輸出含明文傳送的警告，且繼續執行；為 `ftp://codehub.test` 或 `codehub.test` 時結束碼 `2` | Should | G1；第 4 節 | `preflight.bats` |
| RM-02 | 權杖不外洩 | 以假權杖 `chpat-TEST-TOKEN` 執行 `index` 與 `audit`，且假 curl 在錯誤輸出中回顯該權杖時：`cache/` 下除 `cache/conf/codehub` 以外的檔案、標準輸出、標準錯誤輸出、假 curl 與假 git 記錄的命令參數、假分析執行檔記錄的環境變數中，都找不到該字串 | Must | D6、R8、RD6；14.2 節；N7 | `security.bats` |
| RM-23 | 報告不含提交者資訊 | 假本地專案庫的提交者電子郵件 `dev@example.test` 與姓名 `Test Developer`，不出現在 `cache/report/` 下任何檔案 | Must（依假設 A8 調整） | G4；14.4 節 | `report.bats` |
| RM-03 | 索引分頁與欄位 | 假 API 回傳三頁（100、100、5 筆）時，`count` 為 `205`，依 `path_with_namespace` 排序，`runners_token`、`import_url` 不存在且列於 `source.removed_fields`，`GET /projects` 共呼叫 3 次 | Must | G1；D18、D34、RD11；5.3、5.4 節；N1 | `index.bats` |
| RM-04 | 索引失敗不覆寫 | 第二頁持續回傳 HTTP 500 時共請求 4 次（首次加重試 3 次），結束碼 `1`，既有 `projects.json` 的內容不變 | Must | G1；5.2、5.4 節 | `index.bats` |
| RM-05 | 空索引保護 | 既有索引有 10 筆、API 回傳 0 筆時，結束碼 `1`，既有索引不變；沒有既有索引時，`index` 寫入 0 筆的索引且結束碼 `0` | Should | G1；5.4 節 | `index.bats` |
| RM-24 | 索引觸發條件 | 索引存在且有效時，`audit` 不呼叫 `GET /projects`；加上 `--refresh-index`、或索引為不合法 JSON、或 `schema_version` 主版本不同時，會重新取得 | Must | G1；D20；5.1 節 | `index.bats` |
| RM-25 | 不重試的錯誤與限流 | 假 API 回傳 401 時只請求 1 次，結束碼 `1`，訊息提示檢查權杖；回傳 429 並帶 `Retry-After: 1` 時，等待至少 1 秒後重試並成功 | Should | G1；5.2 節 | `index.bats` |
| RM-06 | 名稱結構輸入 | `--pattern " *-ws-* , ,*-WS-*,erp-web-?"` 得到 `*-ws-*`、`erp-web-?` 兩個結構；`--pattern "a[b]"`、21 個結構、或一個 256 字元的結構，結束碼皆為 `2` | Must | G2；D19；6.1 節 | `batch.bats` |
| RM-07 | 篩選與可重現 | 以含分叉、已封存、大小寫不同之同名專案的假索引篩選，批次清單與預期相同，同名專案的 `path_with_namespace` 出現在警告中；同樣輸入執行兩次，輸出完全相同 | Must | G2；D17、D19、D21；6.2 節；N5 | `batch.bats` |
| RM-08 | 沒有符合的專案 | 結束碼 `3`，`cache/git/`、`cache/report/` 下沒有新增目錄 | Must | G2；D17、RD2；3.2 節 | `batch.bats` |
| RM-09 | 批次上限 | 符合 5 個專案、`--max-projects 4` 時，`audit` 結束碼為 `2` 且沒有取得任何專案；`list` 結束碼為 `0`，列出 5 個專案並提示超過上限 | Should | G2；RD3；6.3 節 | `batch.bats` |
| RM-26 | `list` 的輸出 | `list` 不在 `cache/git/`、`cache/report/` 下建立任何目錄；輸出含每個專案的 `path`、`path_with_namespace`、符合的結構，以及 6.4 節的統計 | Should | G2；6.4 節 | `batch.bats` |
| RM-10 | 路徑防禦 | `path` 為 `..`、`projects.json`、`_RUNS` 的專案不建立任何目錄，以 `INVALID_PATH` 列於批次總覽的例外，結束碼 `1`；同批其他專案照常取得 | Must | G3；D23、RD13；2.3、7.5 節 | `fetch.bats` |
| RM-11 | clone 與 fetch | 以本地 bare 專案庫為遠端：第一次為 `clone`；第二次為 `fetch`，且遠端已刪除的分支在本地也被刪除；`project.id` 不同、或目錄不是 bare 專案庫時，刪除後重新 `clone`；clone 中途失敗時，正式位置不存在該目錄 | Must | G3；RD1、RD15；7.1、7.3 節；N6 | `fetch.bats` |
| RM-27 | 遠端來源不一致 | `http_url_to_repo` 的主機與 `CODEHUB_URL` 不同時，該專案為 `GIT_FAILED`，假 git 記錄的環境變數中沒有 `GIT_CONFIG_VALUE_0` | Must | G3；RD6；7.2 節；假設 A6 | `fetch.bats` |
| RM-28 | git 重試與連線設定 | 假 git 前兩次失敗、第三次成功時取得成功；連續失敗時共呼叫 3 次；假 git 記錄的環境變數含 `GIT_TERMINAL_PROMPT=0`、`GIT_HTTP_LOW_SPEED_LIMIT=1000`、`GIT_HTTP_LOW_SPEED_TIME=60` | Should | G3；7.2 節 | `fetch.bats` |
| RM-29 | CodeHub 資料 | 保護分支 API 回傳 `[]` 時，`codehub/protected_branches.json` 的 `data` 為 `[]`、`status` 為 `ok`；持續回傳 500 時該檔為 `status: error`、`CODEHUB_API_FAILED`，`project.json` 仍為 `ok`；`codehub/project.json` 的 `data` 與索引中該筆相同 | Must | G3；D16；7.4 節 | `fetch.bats` |
| RM-30 | 沒有提交的專案 | `empty_repo` 為 `true` 的專案，`project.json` 為 `ok` 且 `default_branch` 為 `null` | Must | G3；7.5 節 | `fetch.bats` |
| RM-12 | 失敗隔離 | 三個專案中一個的遠端不存在時，該專案 `project.json` 為 `status: error`、`PROJECT_NOT_FOUND`，另兩個專案照常分析，結束碼 `1` | Must | G3；D5、RD12；7.5 節 | `audit.bats` |
| RM-13 | 呼叫分析 | 以假分析執行檔分別回傳 `0`、`1`、`2`、`7`、逾時（`AUDIT_ANALYSIS_TIMEOUT=1` 且執行 3 秒）及不存在，處理結果與結果代碼符合 8.2、9.1 節的表格；回傳 `2` 時其後的專案取得結果為 `not_run`；所有分析收到相同的 `--run-id` | Must | G3；D32、D35、RD9；8.2 節 | `analyze.bats` |
| RM-14 | 過期結果 | `run_id` 與本批次不同的結果檔，在報告與 `summary.csv` 中為 `not_run`，且計為失敗使結束碼為 `1` | Must | G4；D32；9.1 節 | `report.bats` |
| RM-15 | 報告內容 | 以固定的假結果產生報告：`report.md` 的時間依 `REPORT_UTC_OFFSET` 顯示，結果以 9.7 節的中文標示；三個 CSV 以 UTF-8 BOM 開頭、欄名與 9.5 節相同、時間為 UTC、可被 RFC 4180 剖析器正確讀回 | Must | G4；D13、D33、D36、RD5、RD10；9.3、9.5～9.7 節 | `report.bats` |
| RM-31 | 批次總覽 | `summary.md` 含 9.4 節列出的執行資訊、統計與例外；`GET /user` 回傳 500 時，執行身分為 `null`、輸出警告、批次照常完成 | Should | G4；RD4；9.4、14.3 節 | `report.bats` |
| RM-16 | 執行鎖與中斷 | 鎖已存在時，`audit` 結束碼為 `2` 並顯示占用的 `run_id`；`clean --unlock` 後可再執行；`audit` 正常結束、出錯或收到 SIGINT 後，鎖與 `cache/tmp/<run_id>/` 都不存在；收到 SIGINT 時結束碼為 `130` 且不產生 `_runs/<run_id>/` | Should | RD7；10.1、10.2 節；N6 | `clean.bats` |
| RM-32 | `run_id` 唯一 | `_runs/` 下預先建立與目前時間同一秒的目錄時，新批次的 `run_id` 晚於該目錄，兩者並存 | Should | G4；10.1 節 | `clean.bats` |
| RM-17 | 孤兒清理 | `clean` 列出 `not_in_index`、`id_mismatch`、`invalid_git_dir` 三種目錄且不刪除；`clean --apply` 只刪除列出的目錄，`_runs/` 保留；索引不存在時 `clean` 結束碼為 `2` 且不呼叫 API | Could | RD14；10.3 節 | `clean.bats` |
| RM-18 | 原子寫入 | `audit_json_write` 收到不合法的 JSON 時回傳 `1`，原檔內容不變，目錄中沒有 `.tmp` 檔 | Must | R2；第 11 節；N6 | `common.bats` |
| RM-19 | 共用函式 | `audit_path_valid`、`audit_json_check`、`audit_json_envelope`、`audit_args_project` 對合法與不合法輸入的結果符合第 11 節的表格 | Must | R9、R10；第 11 節 | `common.bats` |
| RM-33 | 不平行 | 三個專案的 `audit` 中，假 curl 與假 git 記錄的每次呼叫起訖時間，任兩次不重疊 | Must | RD9；N2 | `audit.bats` |
| RM-34 | 可重建 | 執行 `audit` 後，刪除 `cache/` 下 `conf/` 與 `report/_runs/` 以外的內容再執行一次，`summary.csv` 中 `run_id` 與 `index_generated_at` 以外的欄位與前次相同 | Could | N9 | `audit.bats` |

### 15.2 不做（Won't，本版）

| 項目 | 理由 |
|---|---|
| 平行取得與分析 | 與 N2 衝突；需另訂併發上限與失敗重試策略 |
| keyset 分頁 | 索引筆數約 1,000，遠低於 offset 分頁的上限（假設 A19） |
| 定期自動執行 | 是否需要待確認（假設 A13） |
| 跨批次的趨勢報告 | 是否需要待確認（假設 A13）；批次總覽已保留每次的結果，日後可據以產生 |
| 自動判定殘留的執行鎖 | 容器內的程序識別碼不可靠，誤判會造成兩個批次同時寫入（10.1 節） |
| 以 SSH 取得專案 | 需另外管理 SSH 金鑰；HTTPS 加權杖可取得所有可見專案（假設 A5，若被推翻則重新評估） |

### 15.3 實作順序

依 SA-2.8 先處理不確定性最高的核心路徑：

1. 早期驗證 V1（第 19 節）：CodeHub API 與 git 認證的假設若不成立，會改變 ① 與 ③ 的設計。
2. 共用函式庫與前置檢查：RM-01、RM-18～RM-22。
3. ① 建立索引：RM-03～RM-05、RM-24、RM-25。
4. ② 篩選批次：RM-06～RM-09、RM-26。
5. ③ 取得：RM-10、RM-11、RM-27～RM-30。
6. ④ 呼叫分析：RM-12、RM-13。
7. ⑤ 彙整：RM-14、RM-15、RM-23、RM-31；並以實際產出與報告讀者再走查一次（V2）。
8. 執行鎖與清理：RM-16、RM-17、RM-32。
9. 全流程：RM-02、RM-33、RM-34。

### 15.4 測試方式

測試不連線到真正的 CodeHub：

+ curl：以 PATH 前置的假 `curl` 依請求網址回傳 `test/fixtures/` 中的固定回應，並記錄收到的參數與起訖時間。
+ git：以 PATH 前置的包裝程式記錄參數、環境變數與起訖時間後，呼叫真正的 git。假索引的 `http_url_to_repo` 與 `CODEHUB_URL` 使用同一個測試位址（例如 `http://codehub.test`），再以測試用 git 設定的 `url.<本地路徑>.insteadOf` 改寫到暫存目錄中的本地 bare 專案庫；7.2 節的來源檢查照常執行，不需要為測試放寬。
+ 分析子專案：以 `test/fixtures/` 中的假執行檔取代，依測試案例回傳指定的結束碼與結果檔，並記錄收到的參數與環境變數。

## 16. 假設

以下推測尚未證實，以「假設」標示，不作為已確認的事實。負責角色對應的人員見第 17 節（目前都由專案負責人兼任）；驗證後將結果回寫狀態欄。

| 編號 | 假設 | 若不成立的影響 | 驗證方式 | 負責角色 | 狀態 |
|---|---|---|---|---|---|
| A1 | CodeHub 版本支援本文件使用的 API 與欄位：`X-Next-Page`、`order_by=id`、`protected_branches` 的 `allow_force_push`、專案的 `empty_repo` | 分頁或保護狀態資料缺漏 | V1 | CodeHub 管理員 | 證實（19.1 節） |
| A2 | 專案物件中的機敏欄位只有 `runners_token` 與 `import_url` | 其他機敏欄位被寫入索引 | V1：以稽核帳號的權杖取得一個專案物件，逐欄檢視 | CodeHub 管理員 | 證實：以稽核帳號、第 1 頁為範圍（19.1 節） |
| A3 | 正式環境的 CodeHub 每頁回應時間在 3 秒以內，專案約 1,000 筆 | N3、N4 的目標無法達成 | V3 | 稽核執行者 | 未驗證；V1 觀察到每頁 2.67～3.07 秒、稽核帳號可見 426 筆，見 19.1 節 |
| A4 | 只有 `read_api` 範圍的權杖可以呼叫 `GET /user` | 執行身分為 `null`，稽核軌跡缺少操作者 | V1 | CodeHub 管理員 | 證實：稽核帳號的權杖（19.1 節） |
| A5 | git over HTTPS 以 Basic 認證 `oauth2:<權杖>` 可取得專案（未因 SSO 或停用密碼認證而被拒） | 所有專案取得失敗，7.2 節需重新設計 | V1：對一個專案執行 `git ls-remote` | CodeHub 管理員 | 證實：稽核帳號經 http（19.1 節） |
| A6 | 專案的 `http_url_to_repo` 與 `CODEHUB_URL` 為相同的協定、主機與連接埠 | 所有專案因來源不一致而失敗，需改用 CodeHub 的外部網址作為 `CODEHUB_URL` | V1：比對 API 回應與設定檔 | CodeHub 管理員 | 以 IP 設定 `CODEHUB_URL` 時推翻；改用外部網址後成立（19.1 節） |
| A7 | 報告讀者位於 UTC+08:00 | 報告時間需換算，`REPORT_UTC_OFFSET` 預設值需調整 | V2 | 報告讀者代表 | 未驗證 |
| A8 | 在執行主機的 `cache/` 保存原始碼與提交者姓名、電子郵件，符合公司資料分類與個人資料保護規範 | 需限制保存範圍或改變儲存位置；RM-23 的要求可能加嚴或放寬 | V4 | 資安或法務窗口 | 未驗證 |
| A9 | 一個批次的完整 clone 總大小在執行主機的可用空間內 | 取得因磁碟空間不足而失敗 | V3：以 `do repo list` 列出批次後，在 CodeHub 查看各專案的儲存空間用量 | 稽核執行者 | 未驗證 |
| A10 | CodeHub 允許 `path` 為 `projects.json` 或 `_runs` | 若不允許，RM-10 的保留名稱情境不會發生；檢查仍保留，無其他影響 | V1：查 CodeHub 文件，或在測試 Group 嘗試建立 | CodeHub 管理員 | 部分證實：依文件 `projects.json` 允許，`_runs` 不允許（19.1 節） |
| A11 | 一次批次通常不超過 100 個專案 | `--max-projects` 的預設值需調整 | V3：記錄實際的批次大小 | 稽核執行者 | 未驗證 |
| A12 | 單一專案的單項分析在 1,800 秒內完成；第三方函式庫分析需安裝相依套件，耗時最長 | 分析被逾時中止，`AUDIT_ANALYSIS_TIMEOUT` 的預設值需調整 | V3：記錄各分析的耗時 | 稽核執行者 | 未驗證 |
| A13 | 報告讀者是負責多個專案的開發主管，用報告找出需要處理的專案；只需要每個專案的最新結果，不需要定期自動執行與跨批次的趨勢 | 需保存歷史報告、加入趨勢或排程；RD4 與 15.2 節需重新評估 | V2 | 報告讀者代表 | 未驗證 |
| A14 | 目前沒有既有的人工稽核做法、表單或報告格式可供反推需求 | 需比對既有表單，補上遺漏的欄位或規則 | V2：向報告讀者與專案負責人確認 | 專案負責人 | 未驗證 |
| A15 | 批次總覽需保存至少 365 天 | 需調整保存期限，或加入備份 | V4 | 資安或法務窗口 | 未驗證 |
| A16 | 每位稽核執行者使用自己的稽核帳號權杖，不共用 | 執行身分無法對應到人，稽核軌跡失效 | 向 CodeHub 管理員確認權杖的核發方式 | CodeHub 管理員 | 未驗證 |
| A17 | 設定檔與批次總覽不需要備份；設定檔遺失時由稽核執行者重建 | 需加入備份機制，並與 A15 的保存期限一致 | V4 | 專案負責人 | 未驗證 |
| A18 | 稽核發現的修正由各專案的負責團隊處理，本工具不追蹤處理狀態 | 需新增處理狀態的記錄與追蹤 | V2 | 專案負責人 | 未驗證 |
| A19 | 索引筆數不超過 CodeHub offset 分頁的上限 | 無法建立索引，需支援 keyset 分頁 | V1：依 CodeHub 版本查詢分頁上限 | CodeHub 管理員 | 證實：預設上限 50,000 筆，稽核帳號可見 426 筆（19.1 節） |
| A20 | 受稽核 Group 的 Reporter 角色可透過 API 讀取專案的保護分支，並以 git 取得專案（14.1 節） | 稽核帳號需要更高的角色，14.1 節的最小權限需重新評估 | V1 | CodeHub 管理員 | 證實：稽核帳號在探測專案為 Reporter（19.1 節） |
| A21 | CodeHub 的 HTTPS 憑證可由工具映像檔內建的 CA 憑證驗證 | 所有 API 與 git 呼叫因憑證錯誤而失敗，需將簽發憑證的 CA 加入 `conf/docker/env` 的映像檔 | V1 | CodeHub 管理員 | 不適用：CodeHub 只提供 http；改用 HTTPS 時重新驗證（19.1 節） |
| A22 | 在內部網路以 http 傳送權杖可以接受（CodeHub 的外部網址為 http） | 須先為 CodeHub 啟用 HTTPS，或限制執行主機與 CodeHub 之間的網段 | V4 | 資安或法務窗口 | 未驗證 |
| A23 | 稽核帳號的密碼維持未過期；密碼過期時，CodeHub 以 HTTP 403 拒絕該帳號權杖的 API 呼叫（19.1 節） | 批次在 ① 之前失敗，須以瀏覽器登入稽核帳號更新密碼後才能執行 | V1：確認 CodeHub 是否啟用密碼到期政策 | CodeHub 管理員 | 部分證實：密碼過期時 API 回應 403；是否定期過期待確認（19.1 節） |

## 17. 角色與負責人

| 角色 | 職責 | 負責驗證 | 人員 |
|---|---|---|---|
| 專案負責人 | 本工具的需求與設計決定；確認第 18 節的設計決定 | A14、A17、A18 | 專案負責人本人 |
| CodeHub 管理員 | CodeHub 版本與 API 行為；核發稽核帳號與權杖 | A1、A2、A4、A5、A6、A10、A16、A19、A20、A21、A23；V1 | 由專案負責人兼任 |
| 稽核執行者 | 執行批次；保管設定檔；記錄執行時間與容量 | A3、A9、A11、A12；V3 | 由專案負責人兼任 |
| 報告讀者代表 | 確認報告的讀者、用途與格式 | A7、A13；V2 | 由專案負責人兼任 |
| 資安或法務窗口 | 資料分類、個人資料保護、稽核紀錄的保存期限、權杖的傳輸方式 | A8、A15、A22；V4 | 由專案負責人兼任 |

+ 指派（2026-12-09 由專案負責人確認）：五個角色都由專案負責人一人擔任，因此第 16 節的每條假設與第 19 節的每項驗證都由這一人負責。依專案負責人的決定，本文件不記錄姓名。
+ 角色日後改由他人擔任時，只更新本表的人員欄；第 16、19 節以角色指派，不需變更。
+ 這些角色也是邊界（1.2 節）與權限（14.1 節）的依據：稽核帳號與權杖由 CodeHub 管理員核發，稽核執行者只持有自己的權杖，報告讀者不需要任何 CodeHub 或主機權限。
+ 兼任的影響：
  - 權限：同一人兼任 CodeHub 管理員與稽核執行者時，執行批次仍使用 14.1 節的稽核帳號權杖，不使用具管理員權限的帳號；稽核軌跡的操作者（14.3 節）因此是稽核帳號的 `username`。
  - 覆核：V2 的走查與 V4 的合規確認由同一人完成，沒有第二人覆核。A8、A15 的結論記錄於第 16 節時，一併記錄所依據的公司規範或文件，使結論可被事後檢查。

## 18. 設計決定

本文件新增、主 README 與契約未涵蓋的設計決定。專案負責人確認後，依主 README 第 9 節的方式加入決議索引（D39 起），並在本表記錄對應的 D 編號。

| 編號 | 決定 | 理由 | 考慮過的替代方案 | 章節 | 狀態 |
|---|---|---|---|---|---|
| RD1 | 本地專案庫為 bare，只取分支，保留完整歷史 | 分支狀態直接比較 `refs/heads/*`；沒有工作目錄可被誤改；分析時不需再連線 | 一般 clone（需處理工作目錄與遠端追蹤分支）；淺層取得（缺少歷史） | 7.1 | 待確認 |
| RD2 | 沒有符合的專案時，結束碼為 `3` | 讓自動化流程區分「名稱結構打錯」與「完成」；`README.md` 4.2 節只規定提示後結束 | 結束碼 `0` | 3.2 | 待確認 |
| RD3 | 批次上限預設 100 個專案，範圍 1～1000 | 防止 `*` 一次取得全部約 1,000 個專案 | 不設上限 | 6.3 | 待確認（依假設 A11） |
| RD4 | 專案報告每次覆寫；批次總覽每次新增，不自動刪除 | 讀者看專案的最新狀態；批次總覽兼作稽核軌跡 | 每次批次保存完整的專案報告（磁碟用量隨次數成長） | 9.2 | 待確認（依假設 A13） |
| RD5 | 報告以固定時差顯示，預設 `+08:00` | 工具映像檔不需要時區資料庫；沒有日光節約時間的換算 | 以時區名稱顯示（需安裝 tzdata） | 9.6 | 待確認（依假設 A7） |
| RD6 | 權杖不進命令參數、不 export、不進遠端網址；分析子專案拿不到權杖 | 最小權限；行程清單與 `.git/config` 不會洩漏權杖 | 以 `https://oauth2:<權杖>@…` 網址 clone（權杖寫入 `.git/config`） | 4、5.2、7.2 | 待確認 |
| RD7 | 以目錄當執行鎖，殘留時手動解除 | 兩個批次同時寫入同一專案目錄會互相覆寫；工具無法分辨殘留與執行中 | 依程序識別碼自動解除（容器內不可靠） | 10.1 | 待確認 |
| RD8 | task-fwk 命令為 `do audit` 與 `do repo index`、`list`、`clean` | 最常用的稽核只需一層命令；其餘管理動作集中在 `repo` 下 | 全部放在 `do repo` 下 | 3.3 | 待確認 |
| RD9 | 專案與分析都依序執行，不平行 | CodeHub 負載上限（N2）；結果順序固定 | 平行取得（需另訂併發上限與重試策略） | 8.2 | 待確認 |
| RD10 | CSV 以 UTF-8 含 BOM 輸出 | Excel 直接開啟時中文不亂碼 | 不含 BOM（Excel 需經匯入精靈） | 9.5 | 待確認 |
| RD11 | 索引另移除 `import_url` | 可能含匯入來源的帳號密碼 | 只移除契約列出的 `runners_token` | 5.4 | 待確認（依假設 A2） |
| RD12 | 自訂錯誤代碼 `PROJECT_NOT_FOUND`、`INVALID_PATH` | 讓讀者區分「重新取得索引即可修正」與其他失敗 | 一律使用 `GIT_FAILED` | 7.5 | 待確認 |
| RD13 | 保留名稱 `projects.json`、`_runs` 不可作為專案目錄 | 防止專案目錄與工具自己的檔案衝突 | 把工具檔案移到 `path` 不可能使用的名稱下（會改變契約已定的 `projects.json` 位置） | 2.3 | 待確認 |
| RD14 | `clean` 預設只列出，加 `--apply` 才刪除 | 刪除本地專案庫後需要重新 clone，誤刪的成本高 | 直接刪除 | 10.3 | 待確認 |
| RD15 | 同一 `path` 的專案 `id` 改變時，刪除舊目錄後重新 clone | 避免用另一個專案的歷史做分析 | 保留舊目錄並改名 | 7.3 | 待確認 |
| RD16 | 設定檔補充解析規則：去除 `\r` 與前後空白；重複鍵與空值視為錯誤 | 在 Windows 編輯的檔案帶有 `\r`；重複鍵時無法判斷要用哪一個 | 重複鍵以最後一個為準 | 4 | 待確認 |
| RD17 | 每個專案完成取得與分析後，才處理下一個專案 | 分析使用剛取得的資料；批次中止時不浪費後續專案的取得 | 先取得全部專案再分析 | 1.4 | 待確認 |

## 19. 早期驗證

依 SA-5.1，在對應的實作之前完成；結果回寫第 16 節的狀態欄。若驗證推翻假設，依 SA-5.3 評估影響後再修訂本文件。

| 編號 | 驗證內容 | 手段 | 對應假設 | 時機 | 負責角色 | 結果 |
|---|---|---|---|---|---|---|
| V1 | CodeHub API 與 git 認證 | 概念驗證：task-fwk 命令 `do test codehub [--project=<專案>]`（`conf/task/test/codehub/`），以稽核帳號的權杖呼叫 `GET /version`、`GET /personal_access_tokens/self`、`GET /user`、`GET /projects` 第一頁、一個專案的 `protected_branches`，並對該專案執行 `git ls-remote`。只讀，唯讀掛載專案，輸出不含權杖。A10、A19 不由命令判定，依命令輸出的版本與可見專案數查 CodeHub 文件 | A1、A2、A4、A5、A6、A10、A19、A20、A21、A23 | 實作 ① 之前 | CodeHub 管理員、稽核執行者 | 2026-12-09 完成，執行四次，結果見 19.1 節；A23 的密碼政策待確認 |
| V2 | 報告的讀者、用途與格式 | 流程走查：以附錄 A 的範例，與報告讀者逐欄確認讀者、用途、時區與處理分工 | A7、A13、A14、A18 | 實作 ⑤ 之前 | 報告讀者代表、專案負責人 | 未執行 |
| V3 | 時間與容量 | 第一次正式執行時，記錄每頁回應時間、每個專案的取得與分析耗時、批次大小與磁碟用量 | A3、A9、A11、A12 | 第一次正式執行 | 稽核執行者 | 未執行 |
| V4 | 合規 | 向資安或法務窗口確認資料分類、保存期限、備份需求與權杖的傳輸方式 | A8、A15、A17、A22 | 實作 ③ 之前 | 資安或法務窗口 | 未執行 |

### 19.1 V1 執行結果

（範例不收錄執行紀錄；判定的結果見第 16 節的狀態欄。）

## 20. 術語

| 術語 | 定義 | 等價或易混的用語 |
|---|---|---|
| 專案 | CodeHub 上的一個專案（project），以 `id` 識別 | — |
| 專案名稱 | 專案的 `path`（D23） | 不是 `name`；`name` 只用於顯示 |
| 索引 | `cache/metadata/projects.json` | 等價於主 README 的「本地專案索引」 |
| 名稱結構 | 使用者輸入、含 `*`、`?` 的樣式 | 等價於選項 `--pattern` |
| 批次 | 一次 `audit` 執行，以 `run_id` 識別 | — |
| 批次清單 | ② 的結果：本次批次要處理的專案 | — |
| 本地專案庫 | `cache/git/<專案名稱>/` 中的 bare git 專案庫 | 等價於主 README 決議 D2 的「取得的專案」、契約 `data.fetch.git_dir` 的「本地專案庫位置」 |
| 遠端專案庫 | 專案在 CodeHub 上的 git 位址（`http_url_to_repo`） | — |
| 專案庫管理 | 子專案 `app/repository/` 的名稱 | 不可簡稱為「專案庫」 |
| 取得 | ③：更新本地專案庫，並寫入 `codehub/*.json` 與 `project.json` | 不等於 git 的 `fetch`；git 指令一律寫作 clone、fetch |
| 分析 | 四個分析子專案之一，或其對一個專案的一次執行 | — |
| 結果檔 | `cache/metadata/<專案名稱>/analysis/<分析>.json` | 契約的「分析結果」 |
| 結果代碼 | 9.1 節判定的 `pass`、`info`、`warn`、`fail`、`error`、`not_run` | — |
| 不合格 | 結果代碼 `fail`：分析完成，發現違反基準 | 不是「失敗」 |
| 失敗 | 取得或分析沒有完成：取得結果 `error`，或 9.1 節計為失敗的結果 | 不是「不合格」 |
| 執行身分 | 權杖擁有者的 CodeHub `username` | — |
| 執行鎖 | `cache/tmp/audit.lock/`（10.1 節） | — |
| 孤兒目錄 | 10.3 節判定的目錄 | — |
| 保留名稱 | 2.3 節的 `projects.json`、`_runs` | — |
| 專案報告 | `cache/report/<專案名稱>/` 下的檔案 | — |
| 批次總覽 | `cache/report/_runs/<run_id>/` 下的檔案 | — |
| 稽核執行者 | 執行本工具的人（第 17 節） | — |

## 21. 憲章對照

| 條目 | 強度 | 本文件的對應 | 狀態 |
|---|---|---|---|
| SA-1.1 問題與解決方案分離 | 應 | 1.1 節目的；第 15 節每條需求的追溯欄指向目標 | 符合 |
| SA-1.2 根本原因分析 | 應 | 報告讀者與用途列為假設 A13，以 V2 確認 | 待驗證 |
| SA-1.3 康威定律 | 應 | 第 17 節角色；1.2 節不負責項目的負責者；14.1 節權限 | 部分符合：組織分工待 A18 |
| SA-1.4 系統邊界 | 應 | 1.2、1.3 節 | 符合 |
| SA-2.1 明確性 | 必須 | 規則以數值、範圍與條件表述；術語見第 20 節 | 符合 |
| SA-2.2 完整性 | 應 | 各節的情況表、8.2 與 9.1 節、第 13 節 | 符合 |
| SA-2.3 一致性 | 必須 | 第 20 節術語；與主 README、契約的核對見第 22 節 | 符合 |
| SA-2.4 可驗證性 | 必須 | 第 15 節的驗收條件；N3、N4 以 V3 量測 | 符合 |
| SA-2.5 可追蹤性 | 應 | RM、N、A、RD、V 編號；追溯欄連到目標、決議、章節與測試檔 | 符合 |
| SA-2.6 必要性與可行性 | 應 | 追溯欄說明服務的目標；15.2 節不做的項目；可行性的不確定項目列為假設 | 符合 |
| SA-2.7 雙向分解 | 應 | 由上而下：G1～G4 → RM；由下而上：尚無可反推的現行做法（假設 A14），以 V2 確認 | 待驗證 |
| SA-2.8 優先級排序 | 應 | 15.1 節 MoSCoW；15.3 節先處理不確定性最高的 V1 | 符合 |
| SA-3.1 關注點分離 | 應 | 2.1 節模組依步驟拆分；分析規則留在分析子專案 | 符合 |
| SA-3.2 資訊隱藏與抽象化 | 應 | 1.1 節給管理者的摘要；附錄 A 給報告讀者；其餘為開發者視圖 | 符合 |
| SA-3.3 通用語言 | 應 | 第 20 節 | 符合 |
| SA-3.4 多維度建模 | 應 | 結構：第 2 節與契約；行為：1.4 節處理順序；狀態：1.4 節專案狀態、10.1 節執行鎖狀態 | 符合 |
| SA-3.5 單一事實來源 | 應 | 引用主 README 與契約，不重複定義；索引與 `codehub/project.json` 為副本，權威來源與同步方式見 5.1、7.4 節 | 符合 |
| SA-4.1 品質屬性權衡 | 必須 | 第 12 節 N1～N9 與取捨 | 符合 |
| SA-4.2 邊界條件 | 應 | 第 13 節涵蓋六類情境，幣別註明不適用 | 符合 |
| SA-4.3 合規與安全左移 | 必須 | 第 14 節；法規適用待 A8，保存期限待 A15，明文傳輸待 A22 | 部分符合：判定結果待驗證 |
| SA-5.1 早期驗證 | 應 | 第 19 節 V1～V4；附錄 A | 進行中：V1 已完成（19.1 節），A23 的密碼政策待確認；V2～V4 未執行 |
| SA-5.2 假設顯性化 | 必須 | 第 16 節假設；第 17 節角色，五個角色都由專案負責人兼任 | 部分符合：每條假設都指派給專案負責人一人，不是空白或不特定的群體；依其決定不記錄姓名，讀者需另行得知專案負責人是誰 |
| SA-5.3 變更影響分析 | 應 | 第 22 節影響評估 | 符合 |

## 22. 變更說明

（範例不收錄變更紀錄。）

## 附錄 A：報告範例（低保真）

供 V2 走查使用。規則名稱與數值僅為示意，實際內容由各分析子專案定義。

````markdown
# erp-ws-order 稽核報告

| 項目 | 內容 |
|---|---|
| 專案 | erp-ws-order（team-a/backend/erp-ws-order，ERP WS Order） |
| 符合的名稱結構 | *-ws-* |
| 稽核時間 | 2026-12-09 10:30 (UTC+08:00) |
| 索引取得時間 | 2026-12-01 09:00 (UTC+08:00) |
| 取得 | fetch，2026-12-09 10:30 (UTC+08:00) |

## 總覽

| 分析 | 結果 | 不合格 | 警告 | 資訊 |
|---|---|---|---|---|
| 維護狀態 | 警告 | 0 | 1 | 2 |
| 保護狀態 | 不合格 | 1 | 0 | 0 |
| 分支狀態 | 通過 | 0 | 0 | 1 |
| 第三方函式庫 | 未執行 | — | — | — |

## 保護狀態

| 等級 | 規則 | 對象 | 說明 |
|---|---|---|---|
| 不合格 | protection.default_branch_protected | main | 預設分支未受保護 |
````

批次總覽 `summary.md` 的總覽表：

````markdown
| 專案 | 取得 | 維護狀態 | 保護狀態 | 分支狀態 | 第三方函式庫 |
|---|---|---|---|---|---|
| [erp-ws-order](../../erp-ws-order/report.md) | 成功 | 警告 | 不合格 | 通過 | 未執行 |
| erp-ws-billing | 失敗（PROJECT_NOT_FOUND） | 未執行 | 未執行 | 未執行 | 未執行 |
````

走查時確認的問題：

1. 讀者是誰？看完報告要做什麼決定？（A13）
2. 是否已有既有的稽核表單或報告，欄位需要對照？（A14）
3. 時間以 UTC+08:00 顯示是否正確？（A7）
4. 「不合格」的專案由誰處理？是否需要在報告中追蹤處理狀態？（A18）
