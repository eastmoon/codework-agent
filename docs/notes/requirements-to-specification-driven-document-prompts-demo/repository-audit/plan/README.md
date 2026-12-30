# repository-audit

本專案為開發運維管理應用程式，其目的是專案庫稽核：先將 CodeHub 上所有專案的資訊存於本地，再依使用者輸入的名稱結構篩選出一批專案，逐一對單一專案進行健康檢查。主要功用包括如下：

+ 使用 Shell 腳本遠程取得 CodeHub 專案資訊
+ 經由 Git 工具取得專案
+ 依據子專案需要進行以下分析
  - 維護狀態 ( 專案提交狀態，每周提交次數、每月提交數 )
  - 保護狀態 ( 分支保護設定狀態 )
  - 分支狀態 ( 比對分支提交碼落差、是否合併過、是否可以合併 )
  - 專案第三方函式庫狀態 ( 依據專案應對管理工具判斷，例如 npm outdated )

目標（各子專案 README 的需求以此編號追溯）：

| 編號 | 目標 | 章節 |
|---|---|---|
| G1 | 盤點：將 CodeHub 上權杖可見的所有專案資訊存於本地 | 4.1 節 |
| G2 | 批次：依使用者輸入的名稱結構篩選一批專案，可重複執行 | 4.2 節 |
| G3 | 健康檢查：對批次中的每個專案回答四個稽核問題（維護、保護、分支、第三方函式庫） | 第 3 節 |
| G4 | 報告：以專案為單位輸出報告，供人閱讀（Markdown）與再處理（CSV） | 第 1 節 |

報告的讀者與用途尚未確認，列為 `app/repository/README.md` 的假設 A13。

## 1. 運作流程

```
task-fwk 進入點（do.sh／do.bat）
  └─► 框架容器（task-fwk:latest，掛載主機 docker.sock）
        └─► 工具容器（repo-audit/env，以 Docker-outside-of-Docker 啟動）
              │
              ├─ 前置檢查   cache/conf/codehub 不存在或缺少必要鍵 → 立即終止
              │
              ├─ ① 建立索引   專案庫管理      CodeHub API → cache/metadata/projects.json
              │                              （僅在索引不存在或使用者要求更新時執行）
              ├─ ② 篩選批次   專案庫管理      本地索引 × 名稱結構 → 批次清單（不呼叫 API）
              ├─ ③ 取得       專案庫管理      git clone / fetch → cache/git/<專案名稱>/
              │                              CodeHub API（保護分支等）→ cache/metadata/<專案名稱>/
              ├─ ④ 分析       四個分析子專案  只讀本地資料 → cache/metadata/<專案名稱>/（JSON）
              └─ ⑤ 彙整       專案庫管理      JSON 結果 → cache/report/<專案名稱>/（Markdown、CSV）
                                             批次總覽 → cache/report/_runs/<run_id>/
```

+ 稽核單位是單一專案：各專案的分析結果互相獨立，一個專案失敗不影響同批其他專案，報告也以專案為單位。
+ 只有專案庫管理會呼叫 CodeHub API；四個分析子專案只讀本地資料，可用假資料離線測試。

## 2. 子專案

`app/` 下共五個子專案，皆以 Bash 撰寫、不使用框架、以 bats 測試、產出可執行檔。每個子專案的規則與設計寫在各自的 `README.md`。

| 子專案 | 名稱 | 英文名稱 | 職責 | 讀取 | 寫入 |
|---|---|---|---|---|---|
| `app/repository/` | 專案庫管理 | Repository Management | 前置檢查、建立索引、篩選批次、取得、彙整 | `cache/conf/codehub`、CodeHub API、`cache/metadata/` | `cache/metadata/`、`cache/git/`、`cache/report/` |
| `app/maintenance/` | 維護狀態 | Maintenance Status | 統計提交活動 | `cache/git/` | `cache/metadata/` |
| `app/protection/` | 保護狀態 | Protection Status | 檢查分支保護設定 | `cache/metadata/` | `cache/metadata/` |
| `app/branch/` | 分支狀態 | Branch Status | 比對分支落差、合併狀態、可合併性 | `cache/git/` | `cache/metadata/` |
| `app/dependency/` | 第三方函式庫狀態 | Dependency Status | 檢查相依套件是否過期 | `cache/git/`，並以 Docker-outside-of-Docker 啟動生態系容器執行管理工具 | `cache/metadata/` |

+ 共用的前置檢查與設定讀取做成函式庫檔，放在專案庫管理，另外四個子專案啟動時載入。
+ 各分析子專案先輸出 JSON 中間檔，再由專案庫管理彙整為 Markdown 與 CSV 報告；JSON 結構見 `doc/metadata.md`。

## 3. 分析項目

下表最右欄為預設口徑；合規基準與統計口徑屬子專案功能，完整規則寫在各子專案的 `README.md`。

| 分析項 | 稽核問題 | 資料來源 | 關鍵技術手段 | 預設口徑 |
|---|---|---|---|---|
| 維護狀態 | 專案還活著嗎？ | `cache/git/` | `git log --since` 依日期分桶，計算每週與每月提交數 | 自然週（ISO 週）與自然月；以提交者日期計算；時區、統計分支、合併提交與機器人帳號是否計入，於子專案 README 定義 |
| 保護狀態 | 重要分支有沒有防護？ | `cache/metadata/`（專案庫管理取自 `GET /projects/:id/protected_branches`） | 比對保護設定與合規基準 | 預設分支須受保護、禁止強制推送；基準可由 `conf/` 下的政策檔調整；推送與合併權限層級於子專案 README 定義 |
| 分支狀態 | 分支落差、殭屍分支、能否合併 | `cache/git/` | 領先／落後數：`git rev-list --left-right --count A...B`；是否合併過：`git merge-base --is-ancestor`；能否合併：`git merge-tree --write-tree`（不需工作目錄，git 2.38 以上） | 以預設分支為比較基準；殭屍分支的閒置門檻於子專案 README 定義 |
| 第三方函式庫 | 相依套件過期了嗎？ | `cache/git/` 內的清單檔 | 依清單檔判斷生態系，以 Docker-outside-of-Docker 啟動對應映像檔的同層容器執行：`package.json`→`npm outdated`、`go.mod`→`go list -u -m all`、`pom.xml`→`mvn versions:display-dependency-updates`、`*.csproj`→`dotnet list package --outdated`、`requirements.txt`／`pyproject.toml`→`pip list --outdated` | 安裝相依套件時一律不執行套件腳本（例如 `npm ci --ignore-scripts`）；支援的生態系與私有套件來源認證，於子專案 README 定義 |

## 4. 稽核範圍與批次

### 4.1 本地專案索引

+ 專案庫管理以 CodeHub API `GET /projects` 取得權杖可見的所有專案（目前約 1000 筆），存為 `cache/metadata/projects.json`。API 每頁最多 100 筆，依 `X-Next-Page` 標頭逐頁讀取。
+ 索引不存在時自動取得；已存在則沿用，由使用者明確要求才重新取得。
+ 索引保留 CodeHub 回傳的全部專案，排除動作在篩選批次時才做。排除需要 `archived` 與 `forked_from_project` 欄位，因此建立索引時取完整欄位，不使用 API 的 `simple=true` 精簡回應。
+ 報告記錄索引取得時間，讓讀者知道資料新舊。

### 4.2 篩選批次

批次清單由本地索引依下列順序篩選，每次執行時重新計算，不另存檔，也不呼叫 API，因此可重複執行：

1. 排除分叉（fork）與已封存專案。
2. 以使用者輸入的名稱結構比對專案名稱（`path`，不分大小寫）。語法為萬用字元 `*`、`?`，例如 `*-ws-*`、`erp-web-*`，以 Bash 內建的樣式比對實作。可一次輸入多個結構，結果取聯集。
3. 檢查同名：不應存在不同 Group 但同名的專案。若有 `path` 相同（不分大小寫）的專案，輸出警告並列出各自的完整路徑（`path_with_namespace`），且排除於批次清單。
4. 沒有任何專案留下時，不執行取得與分析，提示後結束。

### 4.3 專案名稱的取值

CodeHub 的專案有四個欄位可以當作名稱：

| 欄位 | 範例 | 唯一範圍 | 可否修改 | 字元 |
|---|---|---|---|---|
| `id` | `1234` | 全站 | 不變 | 數字 |
| `name` | `ERP WS Order` | 同一 Group | 可隨時修改，不影響網址 | 可含空白、中文、大小寫 |
| `path` | `erp-ws-order` | 同一 Group | 可修改，網址隨之改變 | 英數字、`_`、`-`、`.` |
| `path_with_namespace` | `team-a/backend/erp-ws-order` | 全站 | 隨 Group 或 `path` 改變 | 同 `path`，另含 `/` |

本工具依用途取值：

| 用途 | 取值 | 理由 |
|---|---|---|
| `cache/` 下的目錄名稱 | `path` | 字元安全，可直接當目錄名稱與 shell 參數；和 `git clone` 預設建立的目錄名稱一致 |
| 名稱結構比對 | `path`，不分大小寫 | 命名慣例落在網址代稱上；`name` 可能被改成含空白或中文的顯示文字 |
| 同名檢查 | `path`，不分大小寫 | 須與目錄名稱一致才能防止覆寫；Windows 開發機的檔案系統不分大小寫 |
| 呼叫 CodeHub API | `id` | 不必對含 `/` 的完整路徑做網址編碼，也不受改名影響 |
| 報告顯示 | `path`，並附上 `path_with_namespace` 與 `name` | 讓讀者能辨識專案所在的 Group 與顯示名稱 |

邊界情況：

+ **改名或搬移**：`path` 改變後，舊目錄會留在 `cache/` 成為孤兒目錄，新的 `path` 則重新取得。`cache/metadata/<專案名稱>/` 中記錄 `id`，可據此辨認是否為同一專案；孤兒目錄的清理方式於專案庫管理的 README 定義。若本地索引是改名前取得的，該專案的取得會失敗，失敗只影響該專案，重新取得索引即可修正。
+ **防禦檢查**：以 `path` 組成檔案路徑前，先確認只含英數字、`_`、`-`、`.`，不是 `.` 或 `..`，也不是保留名稱 `projects.json`、`_runs`（不分大小寫，見 `app/repository/README.md` 2.3 節）。不符合的專案視為失敗並跳過，避免寫到 `cache/` 以外的位置。
+ **不會互相覆寫**：同名專案已排除於批次，因此同一批次內的 `path` 必定唯一。

### 4.4 名稱結構與報告分類

+ 名稱結構完全由使用者輸入決定，程式不內建任何命名慣例或類型段。
+ 範例：若團隊慣例以 `-ws-` 表示後端伺服器服務、`-web-` 表示前端頁面，可輸入 `*-ws-*` 只篩出後端服務，或同時輸入 `*-ws-*` 與 `*-web-*` 一次檢查兩類。
+ 報告記錄每個專案符合的名稱結構，作為分類欄位；符合多個結構時全部列出。
+ 第三方函式庫分析以清單檔判斷生態系，不從名稱推斷。

## 5. 目錄配置

```
<專案根目錄>/
├── do.sh                       task-fwk 進入點（bash）
├── do.bat                      task-fwk 進入點（Windows cmd、PowerShell）
├── do.rc                       task-fwk 執行期變數（進入版本控制，不放機敏資料）
├── do.yml                      task-fwk 命令目錄設定
├── app/                        子專案
│   ├── repository/             專案庫管理
│   ├── maintenance/            維護狀態
│   ├── protection/             保護狀態
│   ├── branch/                 分支狀態
│   └── dependency/             第三方函式庫狀態
│       （每個子專案含 src/、test/ 與 README.md）
├── conf/                       運維與配置（不含機敏資料，可進版控）
│   ├── task/                   task-fwk 命令，一個子目錄一個命令
│   │   ├── demo/               範例命令（do demo <子命令>）
│   │   └── test/               驗證命令（do test env、do test codehub）
│   └── docker/                 映像檔，一個子目錄一個映像檔
│       └── env/                腳本執行環境（工具映像檔）的 Dockerfile
├── doc/                        文件：task-fwk.md、metadata.md
└── cache/                      不進入版本控制（.gitignore 已排除）
    ├── conf/
    │   └── codehub              存取設定，所有腳本的必要前置
    ├── metadata/
    │   ├── projects.json       本地專案索引
    │   └── <專案名稱>/          中繼產出資料
    ├── git/
    │   └── <專案名稱>/          本地專案庫（bare）
    ├── report/
    │   ├── <專案名稱>/          專案報告
    │   └── _runs/<run_id>/     批次總覽
    └── tmp/                    執行鎖與暫存，批次結束時清除
```

`<專案名稱>` 的取值見 4.3 節。

## 6. 存取設定與前置檢查

+ 設定檔位置固定為 `cache/conf/codehub`。整個 `cache/` 不進入版本控制，因此權杖不會被提交。
+ 格式為 `KEY=VALUE`，相容 ini 格式：

  ```ini
  # CodeHub 存取設定
  [codehub]
  CODEHUB_URL=https://codehub.example.com
  CODEHUB_TOKEN=<存取權杖>
  ```

+ 解析規則：
  - 逐行解析，不用 `source`，避免執行檔案內容。
  - 略過空行，以及 `#`、`;` 開頭的註解行。
  - 略過 `[區段]` 標頭；區段只供閱讀，不影響鍵名。
  - 必要鍵為 `CODEHUB_URL` 與 `CODEHUB_TOKEN`。
+ `CODEHUB_URL` 填 CodeHub 的外部網址，也就是專案 `http_url_to_repo` 使用的協定、主機與連接埠；不使用 IP 或其他別名，也不含帳號資訊。否則所有專案都會因來源不同而取得失敗（`app/repository/README.md` 7.2 節，假設 A6 的 V1 結果）。
+ 每支腳本啟動時，第一件事是確認此檔案存在、可讀取且含必要鍵。任一條件不符就以非零結束碼終止並提示如何建立，不呼叫任何 API，也不寫入任何檔案。缺少必要鍵與檔案不存在視為同等錯誤。
+ 權杖所需權限：`read_api`（建立索引與保護狀態）、`read_repository`（git 取得）。
+ 測試：bats 在暫存目錄建立假的設定檔，以驗證檢查通過與失敗兩條路徑；不提供略過檢查的開關。

## 7. 執行環境

### 7.1 環境角色

| 角色 | 作業系統 | 用途 |
|---|---|---|
| 正式 | Linux | 實際執行稽核 |
| 開發 | Windows（Docker Desktop） | 開發與測試 |

進入點由專案庫命令介面 task-fwk 的 `do.sh`、`do.bat` 提供，使用方式與已確認的限制見 `doc/task-fwk.md`。腳本都在容器內執行，開發機只需要 Docker。`do.sh`、`do.bat` 已做本地修正：在 Git Bash 自動關閉路徑轉換、`do.bat` 傳回容器的結束碼、含雙引號與空白的參數可完整傳入（`doc/task-fwk.md` 第 9 節）。

### 7.2 容器配置

| 層級 | 映像檔 | 執行內容 |
|---|---|---|
| 框架容器 | `task-fwk:latest` | 解析命令，執行 `conf/task/` 下的命令腳本，並啟動工具容器 |
| 工具容器 | `repo-audit/env:latest`，以 `conf/docker/env/Dockerfile` 建置（7.3 節） | 五個子專案的 Bash 腳本、bats 測試 |
| 生態系容器 | 依受稽核專案而定，例如 node、maven、golang、dotnet、python | 第三方函式庫分析的管理工具，由工具容器啟動 |

三者都由主機的 Docker daemon 執行，彼此是同層容器：框架容器與工具容器掛載主機的 `docker.sock` 來啟動下一層容器，這種做法稱為 Docker-outside-of-Docker（DooD），不是在容器內另外執行 daemon 的 Docker-in-Docker（7.4 節）。

### 7.3 工具映像檔

工具映像檔即腳本執行環境，定義於 `conf/docker/env/Dockerfile`：

| 項目 | 內容 |
|---|---|
| 映像檔名稱 | `repo-audit/env:latest`，設定於 `do.rc` 的 `ENV_IMAGE_NAME` |
| 基底 | `alpine:3.24`，工具以 `apk` 安裝 |
| 時區 | `TZ=UTC`，與 JSON 時間一律為 UTC 一致（D36） |
| git | 設定 `safe.directory '*'`，避免 git 拒絕擁有者不同的掛載專案 |
| 工作目錄 | `/usr/local/repo`，專案根目錄掛載於此，與框架容器的 `CLI_REPO_DIR` 相同 |

須包含的工具：

| 工具 | 最低版本 | 實測版本（2026-12-09） | 用途 |
|---|---|---|---|
| bash | 5 | 5.3.9 | 所有腳本 |
| git | 2.38 | 2.54.1 | 取得專案；分支狀態的 `merge-tree --write-tree` |
| curl | — | 8.23.0 | 呼叫 CodeHub API |
| jq | — | 1.8.2 | 解析 API 的 JSON 回應、產出 JSON 中間檔 |
| bats | — | 1.13.0 | 測試 |
| docker CLI | — | 29.9.3 | 啟動生態系容器 |

以 `do test env` 建置並驗證，任一項不通過時結束碼為 `1`：

+ 工具：上表各工具存在，且符合最低版本。
+ 功能：`git merge-tree --write-tree`、jq 運算、bats 執行測試檔、時區為 UTC、git `safe.directory`。
+ 掛載：專案根目錄可讀寫、取得 `CLI_REPO_MAPPING_DIR`、可經由 `docker.sock` 連到主機 daemon，並能以主機路徑掛載專案啟動同層容器（7.4 節）。
+ `--rebuild`：不使用快取並重新拉取基底映像檔，確認 Dockerfile 目前仍可建置。

### 7.4 Docker-outside-of-Docker 注意事項

以下事項於工具映像檔與啟動容器的命令中處理，其中掛載與同層容器由 `do test env` 驗證：

+ **名詞**：掛載主機 `docker.sock` 的做法是 Docker-outside-of-Docker（DooD），也稱為 Docker socket 掛載或同層容器；傳統的 Docker-in-Docker 是在容器內另外執行一個 Docker daemon。判斷依據見 `doc/task-fwk.md` 第 5 節。
+ **掛載路徑**：啟動容器時的掛載來源由主機 daemon 解析，一律使用主機路徑，以 task-fwk 提供的 `CLI_REPO_MAPPING_DIR` 為基準組成，例如 `${CLI_REPO_MAPPING_DIR}/cache/git/<專案名稱>`；不可使用框架容器內的 `/usr/local/repo`。工具容器須取得此值，才能替生態系容器組出掛載路徑。
+ **建置內容路徑**：`docker build` 的建置內容由發出命令的 Docker CLI 讀取後傳給 daemon，因此使用框架容器內的路徑，例如 `${CLI_REPO_DIR}/conf/docker/env`，與掛載相反。
+ **權限**：不需要特權模式；但能存取 `docker.sock` 即等同取得主機的 root 權限，只掛載給需要啟動容器的框架容器與工具容器，生態系容器不掛載。
+ **映像檔快取**：與主機共用，不需另外保存。
+ **清理**：啟動的容器一律加上 `--rm`，避免在主機上留下停止的容器。
+ **私有映像檔與套件來源**：生態系容器若需要私有 registry 或私有套件來源，認證資訊的放置方式須另訂，且不得進入版本控制。

## 8. 相關文件

以下文件記載各部分的詳細規則與設計：

| 文件 | 內容 |
|---|---|
| `doc/metadata.md` | `cache/metadata/` 的 JSON 資料契約：檔案配置與擁有權、通用規則、信封、`summary` 結構、狀態與結束碼、版本演進 |
| `doc/task-fwk.md` | task-fwk 專案庫命令介面：進入點、框架容器、命令目錄與 `main.yml`、Docker-outside-of-Docker 的名詞判斷、已確認的行為與限制、進入點的本地修正 |
| `conf/docker/env/Dockerfile` | 工具映像檔：基底、7.3 節所列工具、時區與 git 設定 |
| `conf/task/test/env/` | `do test env`：建置工具映像檔，並以 `check.sh` 在工具容器內驗證工具、功能、掛載與同層容器 |
| `conf/task/test/codehub/` | `do test codehub`：CodeHub API 與 git 認證的概念驗證（`app/repository/README.md` V1）；`README.md` 為命令描述，`action.psc` 為處理流程的虛擬碼 |
| `app/repository/README.md` | 目的、邊界與專案狀態；命令介面與結束碼；前置檢查、設定讀取、建立索引、篩選批次、取得、彙整的規則；呼叫分析子專案的介面；報告格式與顯示時區；共用函式庫檔的介面；執行鎖與改名後孤兒目錄的清理方式；需求與驗收、假設、角色、待確認的設計決定、早期驗證、術語與憲章對照 |
| `app/maintenance/README.md` | 提交統計口徑與 JSON 輸出格式 |
| `app/protection/README.md` | 合規基準、政策檔格式與 JSON 輸出格式 |
| `app/branch/README.md` | 比較基準、殭屍分支門檻、可合併判斷與 JSON 輸出格式 |
| `app/dependency/README.md` | 支援的生態系、對應映像檔、私有來源認證與 JSON 輸出格式 |

五個子專案都透過 `cache/metadata/` 中的 JSON 檔交換資料，結構以 `doc/metadata.md` 為準；各子專案 README 只定義自己分析結果中 `data` 欄位的細節與 `summary` 的實際項目。

## 9. 決議索引

設計討論（2026-12-09）定案的決議，依編號列出摘要與本文件中的對應章節：

| 編號 | 決議摘要 | 章節 |
|---|---|---|
| D1 | 中繼產出資料放在 `cache/metadata/` | 第 5 節 |
| D2 | 取得的專案放在 `cache/git/` | 第 5 節 |
| D3 | 子專案位於 `app/`，主要撰寫四項分析功能 | 第 2 節 |
| D4 | 輸出報告放在 `cache/report/` | 第 5 節 |
| D5 | 稽核單位為單一專案，以批次方式一次檢查（「同群組」部分已由 D17 取代） | 第 1 節 |
| D6 | 權杖放在 `cache/conf/codehub`；`cache/` 不進入版本控制；此檔案不存在時所有腳本不可執行 | 第 5、6 節 |
| D7 | 分析項與子專案提供英文名稱 | 第 2 節 |
| D8 | 新增子專案「專案庫管理」，負責盤點、取得、彙整與共用前置檢查 | 第 2 節 |
| D9 | 相似名稱依專案名稱結構判斷（「同群」部分已由 D17 取代；`-ws-`、`-web-` 類型段已由 D29 改為範例） | 4.2、4.4 節 |
| D10 | 設定檔採 `KEY=VALUE` 格式，相容 ini 格式 | 第 6 節 |
| D11 | `cache/` 各子目錄以專案名稱區分 | 第 5 節、4.3 節 |
| D12 | 測試在暫存目錄建立假的設定檔，不放寬前置檢查 | 第 6 節 |
| D13 | 各分析先輸出 JSON 中間檔，再彙整為 Markdown 與 CSV 報告 | 第 1、2 節 |
| D14 | 合規基準與統計口徑屬子專案功能，詳細規則寫在子專案 README，預設值見第 3 節 | 第 3、8 節 |
| D15 | Linux 為正式環境、Windows 為開發環境；task-fwk 提供進入點；以容器調用適合的映像檔（原記為 Docker-in-Docker，用語已由 D37 更正） | 第 7 節 |
| D16 | 專案庫管理集中呼叫 CodeHub API；分析子專案只讀本地資料 | 第 1、2 節 |
| D17 | 不使用群組，只依使用者輸入的名稱結構篩選；沒有匹配的專案時不執行 | 4.2 節 |
| D18 | 先取得所有專案資訊存於本地，批次清單從本地索引篩出，可重複執行；同名專案須警告 | 4.1、4.2 節 |
| D19 | 名稱結構採萬用字元比對，可一次輸入多個結構，結果取聯集 | 4.2 節 |
| D20 | 索引不存在時自動取得，之後由使用者要求才更新；報告記錄索引取得時間 | 4.1 節 |
| D21 | 先排除分叉與已封存專案，再做同名檢查；仍同名者警告並排除 | 4.2 節 |
| D22 | 自建工具映像檔，相關設計放在 `conf/docker/` | 7.2、7.3 節 |
| D23 | 專案名稱的取值：目錄、比對、同名檢查用 `path`（不分大小寫），API 用 `id` | 4.3 節 |
| D24 | 子專案目錄名稱：`app/repository/`、`app/maintenance/`、`app/protection/`、`app/branch/`、`app/dependency/` | 第 2、5 節 |
| D25 | 本地專案索引檔名為 `cache/metadata/projects.json` | 4.1 節、第 5 節 |
| D26 | 設定檔逐行解析，不用 `source`；必要鍵為 `CODEHUB_URL` 與 `CODEHUB_TOKEN` | 第 6 節 |
| D27 | 設定檔缺少必要鍵時，視同設定檔不存在，終止執行 | 第 6 節 |
| D28 | 兩層容器：工具容器執行腳本與測試，生態系容器由工具容器啟動（原記為 Docker-in-Docker，用語已由 D37 更正） | 7.2 節 |
| D29 | 名稱結構中的類型段（如 `-ws-`、`-web-`）僅為範例，不內建於程式，實際依使用者輸入決定；報告以各專案符合的名稱結構分類 | 4.4 節 |
| D30 | `cache/metadata/` 的 JSON 資料契約定稿放在 `doc/metadata.md` | 第 8 節 |
| D31 | 不另提供 JSON Schema 檔；共用函式庫以 jq 檢查信封，bats 測試共用同一組函式 | `doc/metadata.md` 第 3 節 |
| D32 | 以 `run_id` 判斷過期結果，彙整只採用本次批次的結果 | `doc/metadata.md` 4.2、6.3 節 |
| D33 | 彙整只讀分析結果的 `summary`，不解析 `data`；報告附上各 JSON 檔路徑 | `doc/metadata.md` 第 1 節 |
| D34 | 索引保存 CodeHub 回傳的完整專案物件，寫入前移除機敏欄位並記錄 | `doc/metadata.md` 5.1 節 |
| D35 | 結束碼：`0` 完成或不適用、`1` 專案層級失敗、`2` 前置檢查失敗 | `doc/metadata.md` 6.2 節 |
| D36 | JSON 內的時間一律為 UTC | `doc/metadata.md` 第 3 節 |
| D37 | 掛載主機 `docker.sock` 的容器調用方式正名為 Docker-outside-of-Docker（DooD），不是傳統的 Docker-in-Docker；不需特權模式，掛載路徑一律使用主機路徑（`CLI_REPO_MAPPING_DIR`） | 7.2、7.4 節；`doc/task-fwk.md` 第 5 節 |
| D38 | 腳本執行環境（工具映像檔）放在 `conf/docker/env/`，以 `Dockerfile` 定義，基底 `alpine:3.24`；映像檔名稱 `repo-audit/env:latest` 設定於 `do.rc`；以 task-fwk 命令 `do test env` 建置並驗證 | 7.2、7.3 節 |
