## 軟體設計插件

本插件負責需求規劃階段：將需求整理為邏輯正確、內容已確認的規格文件，並引導專案選用需求與系統架構的指南，再依架構決定資料模型與契約的指南。軟體生命週期的事項由另外的插件 `speckit-sdlc-*` 負責。

本插件依賴 `agentic-engineering`：安裝本插件時自動一併安裝並啟用；`agentic-engineering` 缺少或停用時，本插件不會載入。

### 技能一覽

+ **記憶初始化** : [`workkit-init-memory`](skills/workkit-init-memory/README.md)，詢問專案採用的需求撰寫方法與架構風格，取得對應的指南與其依據的憲章、知識。
+ **規劃分類** : [`speckit-sdd-prompt`](skills/speckit-sdd-prompt/README.md)，將需求與架構混寫的粗略規劃，分類為名詞、規格與架構的提示詞，並依可閉環運行的邏輯切分變更。
+ **名詞字典** : [`speckit-glossary`](skills/speckit-glossary/README.md)，生成或更新專案共用的 `glossary.md`。
+ **需求規格** : [`speckit-spec`](skills/speckit-spec/README.md)，新增或修訂單次變更的 `NNN/spec.md` 與驗收情境的 `.feature` 檔。
+ **規格釐清與定稿** : [`speckit-spec-clarify`](skills/speckit-spec-clarify/README.md)，於對話中逐題釐清問題、確認章節，並修改 `spec.md`，由草稿成為已確認，同時將變更整合至現行需求 `spec-overview.md`。
+ **系統架構** : [`speckit-architecture`](skills/speckit-architecture/README.md)，依據已確認的 `spec.md` 與 `spec-overview.md`，或架構描述，產生 `arch-overview.md`、`arch-spec.md`、`adr` 與 `contracts.md` 草稿，並比對需求是否超出架構的規劃。
+ **架構釐清與定稿** : [`speckit-architecture-clarify`](skills/speckit-architecture-clarify/README.md)，於對話中確認需求範圍與流程、釐清問題與確認章節，並修改架構文件，由草稿成為定稿。
+ **模組微型規格** : [`speckit-design-module`](skills/speckit-design-module/README.md)，依據已定稿的架構與現行需求，新增或更新各模組的 `micro-spec.md` 草稿，並列出待確認問題。
+ **契約** : [`speckit-design-contract`](skills/speckit-design-contract/README.md)，依據 `micro-spec.md` 與已凍結的契約，分階段新增或更新 `contracts.md` 列出的契約草稿，並列出待確認問題。
+ **設計釐清與凍結** : [`speckit-design-clarify`](skills/speckit-design-clarify/README.md)，於對話中釐清問題、確認設計提案，並核對子系統一個波次的契約，由草稿成為已凍結。
+ **任務清單** : [`speckit-task`](skills/speckit-task/README.md)，依據已確認的 `spec.md` 與已凍結的契約，將單次變更拆解為 `tasks.md`，可依子系統分批。

### 使用順序

1. `/agentic-engineering:workkit-init-project` : 建立專案架構與記憶定義。
2. `/software-design:workkit-init-memory` : 選擇需求撰寫方法與架構風格，複製對應的指南與其依據的憲章、知識，並勾選記憶定義。
3. 執行文件生成技能 : 其餘的指南與規約，於能夠決定後的首次使用時補收錄，見「文獻的取得」。
4. 插件更新後，以 `/agentic-engineering:workkit-select-preset` 更新已收錄的文獻。

### 既有專案的銜接

已有 `spec.md`、但沒有 `spec-overview.md` 的專案，於下一次變更前執行一次：

1. 以 `/agentic-engineering:workkit-select-preset` 更新已收錄的規約，使規格書規約與軟體架構藍圖規約改以 `spec-overview.md` 為現行需求的來源；再以 **預存** 指定 `convention/specification-requirements-overview`，收錄需求總覽規約。
2. 依變更編號由小到大，對每個已確認或已封存的需求目錄執行 `/software-design:speckit-spec-clarify`；技能只整合現行需求，不修改 `spec.md`。
3. 既有的 `arch-spec.md` 於下一次執行 `/software-design:speckit-architecture` 時，將「業務規則與品質約束」的條目改列於需求追蹤，只保留識別碼、摘要與負責的模組。舊版放在需求目錄的 `arch-questions.md` 不會讀取，其中仍需要的答覆須於執行時以架構描述提供。

先前於初始化選擇了 API、資料模型或其他介面指南的專案，已收錄的文獻不受影響，但不代表已決定採用；要沿用時，於執行 `/software-design:speckit-architecture` 時寫入架構描述。既有的 `arch-spec.md` 於下一次更新時，補列各子系統的介面風格與契約標準。

### 階段範圍

本插件只處理需求規劃階段能判斷的事項，不要求使用者提前提供軟體生命週期的資訊。

| 事項 | 本插件的處理 |
|---|---|
| 可行性 | 只確認邏輯可行：需求不矛盾、流程可完成、資料有來源、負責者明確 |
| 實作成本 | 不詢問，填「不適用 : 由軟體生命週期評估」 |
| 預算、人力與時程 | 不詢問；需求已寫明的限制記錄為約束條件 |
| 法規 | 只標示涉及的資料與行為，不判定適用的法規 |
| 資訊安全 | 確認角色權限、稽核紀錄與安全規則，不進行安全審查 |

+ **已確認的意義** : 文件為已確認或已凍結，只代表內容經過確認，不代表核准執行；定稿的技能須於總結說明。
+ **需求改變** : 軟體生命週期的評估結果不寫回規格；需要增補或刪減需求時，才以 `speckit-spec` 修訂。

### 產出文件

以下為各文件的名稱、關係與變更原則，供本插件的技能與使用者撰寫文件時遵循；章節與欄位由專案採用的規約規定，輔助技能產出的 `glossary.md` 於專案未收錄需求規約時，依技能的樣板。

| 文件 | 內容 | 份數 |
|---|---|---|
| `glossary.md` | 專案共用的名詞，包含與系統互動的人員角色與外部系統 | 一個專案一份 |
| `NNN/spec.md` | 單次變更的需求 : 使用者故事、業務規則、功能需求、量化指標與驗收情境 | 一次變更一份 |
| `NNN/US-<編號>.feature`、`NNN/NFR-<編號>.feature` | 以 Gherkin 撰寫的驗收情境 | 選用；一個使用者故事或量化指標一份 |
| `spec-overview.md` | 目前有效的需求全文 : 邏輯邊界、業務規則、功能需求、結構與狀態、量化指標、合規與權限，以及驗收情境所在的檔案 | 一個系統一份 |
| `arch-overview.md` | 系統的邊界與外部互動、子系統的清單與型態、彼此的關係、共用的決策與各子系統文件的路徑 | 一個系統一份 |
| `arch-spec.md` | 子系統目前的架構 : 技術選型、部署單元、模組、資料所有權與外部呼叫 | 一個子系統一份 |
| `adr/NNNN-<決策名稱>.md` | 單一決策的背景、做法、理由與後果 | 一項決策一份 |
| `contracts.md` | 子系統需要的契約、擁有者與凍結狀態 | 一個子系統一份 |
| `schema.md`、`cache.md` | 儲存與快取的規格 | 依 `contracts.md` |
| `micro-spec.md` | 模組的介面與公開方式、資料結構、業務規則與測試矩陣 | 一個模組一份 |
| `api-spec`、`event-spec` | API 與事件契約 | 依 `contracts.md` |
| `cli-spec.md`、`ai-spec.md` | 命令列與 AI 契約 | 依 `contracts.md` |
| `consumption.md` | 外部契約的資料如何轉為內部輸入 | 依 `contracts.md` |
| `ui-spec.md` | 畫面的目的、資料來源、操作邏輯與狀態 | 依 `contracts.md` |
| `tasks.md` | 依使用者故事拆解的工作項 | 一次變更一份 |

+ **副檔名** : Markdown 格式的文件一律標示 `.md`；`api-spec` 與 `event-spec` 不是 Markdown 格式，為文件代號，副檔名依採用的標準決定，例如 OpenAPI 的 `.yaml`、gRPC 的 `.proto`。
+ **驗收情境** : 採用 Agile BDD 且專案已收錄 Gherkin 語法規約時，另存為 `spec.md` 同目錄的 `.feature` 檔，`spec.md` 以情境關聯表列出識別碼、類別、業務規則與檔案；其餘情況寫在 `spec.md`。`.feature` 檔為 `spec.md` 的一部分，一併修訂與封存；需要情境內容的下游文件，經由關聯表讀取。
+ **子系統** : 能獨立部署、擁有自己的資料，並只透過契約與其他部分溝通的單位。前端與後端使用不同技術，不構成拆分子系統的理由。

### 文件關係

箭頭由被參照的文件指向參照它的文件；撰寫文件前，先讀取其上游文件。

```mermaid
flowchart TD
    G["glossary.md"] --> S["NNN/spec.md"]
    G --> O["arch-overview.md"]
    S -->|定稿時整合| V["spec-overview.md"]
    V -->|下一次變更比對| S
    S <-->|可由任一方開始| O
    S --> A["arch-spec.md"]
    V --> A
    O --> A
    O <--> D["adr"]
    A <--> D
    A --> C["contracts.md"]
    D --> C
    C --> W1["第一波 : 內部定錨<br/>micro-spec.md → schema.md → cache.md"]
    V --> W1
    W1 --> W2["第二波 : 外部接口<br/>api-spec、event-spec、cli-spec.md、<br/>ai-spec.md、consumption.md"]
    W2 --> W3["第三波 : 表現預覽<br/>ui-spec.md"]
    S --> T["tasks.md"]
    W1 --> T
    W2 --> T
    W3 --> T
```

+ **需求與架構** : 架構是承載需求的基礎環境，定義系統的邊界與外部系統的互動方式。兩者以 `arch-overview.md` 銜接，可由任一方開始；本文與技能的編號先列需求，為陳述的順序。
  - 需求先行 : 由已確認的 `spec.md` 摘要架構概觀，再撰寫子系統內部的架構。
  - 架構先行 : 以架構描述先建立 `arch-overview.md` 與 `adr`，再於此範圍內定義需求；`arch-spec.md` 與 `contracts.md` 待需求確認後撰寫。`speckit-spec` 目前不讀取架構文件，須由使用者於需求描述提供相關的範圍。
  - 規劃大於目前的需求為正常；需求超出規劃時，由 `speckit-architecture` 判斷為需求冗餘或架構不足並提出建議，使用者決定縮減需求或擴充架構。
+ **變更與現況** : `spec.md` 記錄單次變更，`spec-overview.md` 記錄整個系統目前有效的需求。判斷現行需求時只讀取 `spec-overview.md`，不逐份比對各次變更的 `spec.md`。
+ **系統邊界** : 由 `arch-overview.md` 定義；`spec-overview.md` 只記錄需求的邏輯邊界，即需求要求系統負責與排除的事項。
+ **全程參照** : 所有文件的名詞與 `glossary.md` 一致；引用需求時使用 `spec-overview.md` 的識別碼，由變更編號與 `spec.md` 的識別碼組成，例如 `001/FR-001`。
+ **只參照已凍結的契約** : 前一波的契約全部凍結後，才進入下一波；`contracts.md` 未列出的契約不產出。
+ **內容只定義一次** : 其他文件以識別碼或路徑引用，不重抄。現行需求的全文與閾值以 `spec-overview.md` 為準，產品與版本定義於 `arch-spec.md`，選用理由定義於 `adr`；`arch-spec.md` 對每條需求只寫識別碼、一句摘要與負責的模組。
+ **外部契約** : 只經由 `consumption.md` 轉為內部輸入；`micro-spec.md` 不使用外部契約的名詞。
+ **模組與契約** : 模組定義能力，契約定義對外形式。`micro-spec.md` 只標示操作的公開方式，例如 API 或 CLI；契約以來源操作指回模組，例如 `Order.cancel`，路徑或命令改名時不需修改模組。
+ **第一波的順序** : 查詢、索引、交易與快取的存取模式都來自模組的操作，因此先寫 `micro-spec.md`，再寫 `schema.md` 與 `cache.md`，三者核對一致後一起凍結。沿用既有資料庫時，先讀取現有的結構作為限制條件。

架構相關的文件各回答一個問題：

| 文件 | 回答的問題 | 不寫入 |
|---|---|---|
| `arch-overview.md` | 系統的邊界在哪裡，由哪些子系統組成 | 子系統內部的架構 |
| `arch-spec.md` | 子系統的架構現在是什麼 | 需求的全文與閾值、選用理由、契約的內容與凍結狀態、尚未進行的規劃 |
| `adr` | 為什麼這樣決定 | 架構的完整現況 |
| `contracts.md` | 需要哪些契約，進度為何 | 契約的內容、模組的職責 |

`arch-spec.md` 描述系統的設計；`/agentic-engineering:workkit-generate-architecture` 產出的架構記憶記錄單一程式庫的目錄、執行環境與指令，兩者不互相取代。一個程式庫可實作一個或多個部署單元。

### 文件位置

| 目錄 | 內容 | 預設 |
|---|---|---|
| 需求目錄 | `spec.md`、`questions.md`、`.feature` 檔與 `tasks.md`；一次變更一個，名稱為三位數字的變更編號 | 沒有預設，例如 `docs/001` |
| 需求目錄的上層 | `spec-overview.md`，與各次變更的需求目錄同層 | 依需求目錄，例如 `docs/spec-overview.md` |
| 架構目錄 | `arch-overview.md`、`arch-questions.md`，以及各子系統的目錄；子系統的目錄包含 `arch-spec.md`、`contracts.md`、各契約與 `design-questions.md` | `docs/arch` |
| `adr` | 決策記錄，與架構目錄同層 | `docs/adr` |

### 變更原則

需求增加時，`spec.md` 逐次新增，其他文件更新同一份，使目前的狀態只需讀取一處：

| 文件 | 變更方式 |
|---|---|
| `spec.md`、`tasks.md` | 每次變更新增一份；`spec.md` 併入主線後封存，不再修改 |
| `spec-overview.md` | 更新同一份；於 `spec.md` 定稿時整合，只依使用者確認的清單修改 |
| `arch-overview.md` | 更新同一份；系統範圍、外部互動、子系統或其關係改變時更新 |
| `arch-spec.md`、`contracts.md` 與各契約 | 更新同一份，並於變更日誌記錄對應的變更編號 |
| `adr` | 不改寫原決策；決策改變時另立新記錄，並註明取代關係 |

+ **整合需求** : `spec.md` 定稿時，由 `speckit-spec-clarify` 比對 `spec-overview.md`，列出新增、更新與移除的清單；使用者確認後才寫入，沒有列出的內容不變更。衝突或無法判斷時由使用者決定。
  - 修改既有需求時沿用原識別碼，例如變更 `003` 修改 `001/BR-01`；使用者故事與驗收情境使用本次變更的識別碼。
  - 不再需要的需求，於 `spec.md` 的變更影響寫明移除。
  - 還原與歷史由版本控制處理；整合後請以版本控制檢視差異。
+ **歸屬需求** : `arch-spec.md` 的需求追蹤只列目前有效的業務規則、功能需求與量化指標，每條寫識別碼、一句摘要與負責的模組；移除的需求一併移除。
+ **從源頭修訂** : 併入主線前發現已凍結的內容有缺漏時，退回最早需要修改的文件修訂，再依序檢查下游，不在下游修補；併入主線後，需求的修改另立新編號的變更。
+ **決策改變** : 先另立 `adr`，再更新 `arch-spec.md`，最後檢查 `contracts.md` 列出的契約是否受影響。儲存類型、介面風格或契約標準改變時，受影響的契約改用對應的指南與規約，見「文獻的取得」。
+ **需求未變更的調整** : 只更換產品或調整部署時，不另立 `spec.md`；以架構描述執行 `speckit-architecture`，變更日誌的變更編號填「不適用 : 原因」。
+ **跨子系統的契約** : 只能由擁有者修訂，並通知使用者重新檢查。

### 系統成長

架構文件依結構拆分，不依階段拆分：

| 情況 | 處理方式 |
|---|---|
| 尚無需求，先規劃架構 | 建立 `arch-overview.md` 與 `adr`，不建立 `arch-spec.md` |
| 功能增加，仍在同一子系統 | 更新該子系統的 `arch-spec.md` |
| 需求超出架構的規劃 | 判斷為架構不足時，更新 `arch-overview.md` 後再撰寫 `arch-spec.md`；判斷為需求冗餘時，修訂 `spec.md` |
| 進入新的建置階段 | 更新同一份 `arch-spec.md`，不為階段另立文件 |
| 文件過長 | 將模組的細節移至 `micro-spec.md`，不拆分 `arch-spec.md` |
| 出現新的子系統 | 新增該子系統的 `arch-spec.md`，並更新 `arch-overview.md` |
| 原本獨立的系統合併 | 將各自的 `arch-overview.md` 合併為一份、補上外部呼叫與彼此的契約，並以 `adr` 記錄理由；原有的 `arch-spec.md` 不需重寫 |

例如先建立網站應用程式，之後加入以命令介面操作的主機服務：

| 變更 | `spec.md` | 架構文件 |
|---|---|---|
| 001 建立網站 | 新增 `001` | 新增 `arch-overview.md` 與網站的 `arch-spec.md` |
| 002 網站加入報表查詢 | 新增 `002` | 更新網站的 `arch-spec.md`，加入報表模組 |
| 003 調整報表的篩選條件 | 新增 `003` | 沿用原識別碼；負責的模組與摘要仍相符時不需更新，否則只更新網站 `arch-spec.md` 的需求追蹤 |
| 004 建立主機服務 | 新增 `004` | 新增主機服務的 `arch-spec.md`；`arch-overview.md` 尚未規劃該服務時一併更新 |
| 005 主機服務支援插件 | 新增 `005` | 更新主機服務的 `arch-spec.md`，加入擴充點 |

各次變更的 `spec.md` 定稿時，皆整合至同一份 `spec-overview.md`。

### 技能分工

文件生成技能依上下游切分，每項技能只寫入自己負責的文件；`spec.md`、架構文件與契約，各由產生草稿與定稿的技能先後寫入。目前已提供 `speckit-sdd-prompt`、`speckit-glossary`、`speckit-spec`、`speckit-spec-clarify`、`speckit-architecture`、`speckit-architecture-clarify`、`speckit-design-module`、`speckit-design-contract`、`speckit-design-clarify` 與 `speckit-task`：

| 順序 | 技能 | 指定單位 | 主要依據 | 產出 |
|---|---|---|---|---|
| 1 之前，選用 | `speckit-sdd-prompt` | 一份規劃 | 說明文件、規劃描述；再次執行時另比對 `spec.md` 與 `questions.md` | 名詞、規格與架構的提示詞，以及對照表 |
| 1 | `speckit-glossary` | 專案 | 訪談內容、其他技能列出的新名詞 | `glossary.md` |
| 2 | `speckit-spec` | 一次變更 | 需求描述、`glossary.md`、`spec-overview.md` | `NNN/spec.md` 草稿、`questions.md`，以及選用的 `.feature` 檔 |
| 規格確認前 | `speckit-spec-clarify` | 一次變更 | `questions.md`、使用者的確認、規格書規約、需求總覽規約 | 已確認的 `NNN/spec.md`、同步更新的 `.feature` 檔，以及整合後的 `spec-overview.md` |
| 3，或先於 2 | `speckit-architecture` | 架構目錄，可包含多次變更的需求 | 一份以上已確認的 `spec.md` 與 `spec-overview.md`，或架構描述、既有的架構文件 | `arch-overview.md`、`arch-spec.md`、`adr`、`contracts.md` 草稿，以及 `arch-questions.md` |
| 架構定稿前 | `speckit-architecture-clarify` | 同上 | `arch-questions.md`、使用者的確認、架構規約 | 定稿的 `arch-overview.md`、`arch-spec.md`、`adr`、`contracts.md` |
| 4 | `speckit-design-module` | 子系統的模組，未指定時為受影響的全部 | `spec-overview.md`、`arch-spec.md`、既有的 `micro-spec.md` | `micro-spec.md` 草稿、`design-questions.md` |
| 5，每個階段一次 | `speckit-design-contract` | 一個子系統的一個階段 | `contracts.md`、`micro-spec.md`、前一階段已凍結的契約 | `contracts.md` 列出的契約草稿、`design-questions.md` |
| 每一波凍結前 | `speckit-design-clarify` | 一個子系統的一個波次 | `design-questions.md`、使用者的確認、各契約的規約 | 已凍結的契約，以及 `contracts.md` 的狀態與確認者 |
| 6 | `speckit-task` | 一次變更，可指定子系統 | `spec.md`、`micro-spec.md`、已凍結的契約 | `tasks.md` |

+ **規劃分類** : 只搬移並標示原有的內容，不補寫需求，也不決定技術；切分變更只由本技能負責。提示詞配合其他技能的輸入，其他技能不依賴提示詞與對照表；需求已清楚時，可直接由 `speckit-glossary` 開始。
+ **字典** : 其他技能發現新名詞時只列出，由 `speckit-glossary` 寫入。
+ **規格** : `spec.md` 由兩項技能依序處理，已封存者皆不修改：
  - `speckit-spec` 依據指南詮釋需求，新增 `spec.md`，或修訂尚未併入主線的 `spec.md`；產出一律為草稿，並以流程圖與關卡表整理負責者與處理方式，缺口與其餘問題寫入同目錄的 `questions.md`。撰寫時與 `spec-overview.md` 的現行需求比對衝突，但不修改該檔。
  - `speckit-spec-clarify` 先與使用者確認流程，再釐清其餘問題與確認章節，修改 `spec.md` 並定稿；不新增使用者故事或擴大範圍，需要時退回 `speckit-spec`。定稿時將變更整合至 `spec-overview.md`；已確認而尚未整合的 `spec.md`，可再次執行以單獨整合。
  - `questions.md` 為工作檔，不是下游文件的依據。
+ **架構** : 決定系統的邊界，以及有哪些模組與契約。`adr` 只在有決策時新增，`arch-overview.md` 只在系統範圍、外部互動、子系統或其關係改變時更動；沒有需求時不新增 `arch-spec.md` 與 `contracts.md`。架構文件由兩項技能依序處理：
  - `speckit-architecture` 依據指南詮釋架構，產出一律為草稿；先比對需求是否超出架構的規劃，再以流程圖與關卡表整理各模組、子系統與外部系統的職責及失敗處理，範圍比對、缺口、設計提案與其餘問題寫入架構目錄的 `arch-questions.md`，並記錄本次的需求來源。
  - `speckit-architecture-clarify` 先與使用者確認需求範圍與流程，再釐清其餘問題、確認設計提案與章節，修改架構文件並定稿；不改變需求，也不新增、合併或拆分子系統，需要時退回 `speckit-spec` 或 `speckit-architecture`。
  - 定稿時 `arch-spec.md` 與 `arch-overview.md` 為已凍結，`adr` 為已接受，`contracts.md` 記錄架構階段的確認者；各契約的狀態由後續階段更新。
  - `arch-questions.md` 為工作檔，不是下游文件的依據；仍有待確認的架構假設時保留。
  - 儲存類型、介面風格與契約標準屬於技術設計，由 `speckit-architecture` 依[選項清單](skills/speckit-architecture/references/technology-options.md)提案，並列出後續契約需要的指南與規約；`speckit-architecture-clarify` 於定稿後列出確定的項目與收錄的指令。兩項技能只列出，不收錄，由 `speckit-design-module` 與 `speckit-design-contract` 於首次使用時補收錄。
+ **指定子系統** : 契約以子系統為單位，一份契約可包含多個模組的項目，以 `<模組>.<操作>` 指回模組。產生契約與凍結時每次處理一個子系統；模組與任務可不指定，此時處理受影響的全部子系統。
+ **模組** : 不自行增加模組，依下列狀況處理：
  - `arch-spec.md` 已列出而沒有 `micro-spec.md` 時，產生。
  - 兩者都有，且本次需求對應到該模組時，更新。
  - 需求找不到負責的模組時，停止並退回 `speckit-architecture`。
+ **契約** : 每次只處理一個階段，依序為 儲存（`schema.md`、`cache.md`）、對外介面（`api-spec`、`event-spec`、`cli-spec.md`、`ai-spec.md`、`consumption.md`）、畫面（`ui-spec.md`）；前一階段凍結後才進入下一階段。可指定模組以標示本次受影響的範圍，不覆寫其他模組的內容。
+ **凍結** : 模組與契約的技能產出一律為草稿，由 `speckit-design-clarify` 釐清並凍結：
  - 設計提案、只有使用者知道的問題與上游缺漏，寫入子系統目錄的 `design-questions.md`，一個子系統一份；該檔為工作檔，不是下游文件的依據。
  - `speckit-design-clarify` 依波次處理，第一波的 `micro-spec.md`、`schema.md` 與 `cache.md` 一起凍結。凍結前檢查名詞、需求追蹤、來源操作、跨文件一致與未填內容；使用者確認後，才更新各文件與 `contracts.md` 的狀態。
  - 不改變需求與架構，也不修改已凍結的契約，需要時退回 `speckit-spec`、`speckit-architecture` 或產生該契約草稿的技能。
+ **任務** : 描述應執行的內容，並以識別碼與路徑關聯來源文件，不重抄來源的內容。`tasks.md` 一次變更一份；變更涉及多個子系統時，可於各子系統的契約凍結後分批拆解，寫入同一份。

### 提問原則

產生草稿與定稿的技能皆須遵循，避免重複提問與審查無法結束：

+ **先確認流程** : 以流程圖與關卡表整理負責者、進入條件、通過與不通過後的處理；狀態、權限、衝突與邊界由此推導，不重複提問。
  - 關卡的負責者可以是角色或系統；系統關卡只限會改變狀態的判定，例如鎖定帳號，不含欄位格式檢查。
  - 沒有流程的需求只列操作表。
+ **只問使用者能決定的事** : 不詢問預算、實作成本、適用的法規與技術設計。
  - 需求技能不處理技術設計；架構、模組與契約的技能依指南提案並填入草稿，標示為技能的建議，附依據與代價，由使用者於定稿前一次確認。
  - 架構技能只詢問事實與業務結果，例如既有系統、外部系統的限制，以及失敗後業務上如何處理；模組與契約的技能只詢問事實，業務結果沒有規定時退回需求。
  - 需求超出架構的規劃時，架構技能附上依據與建議，由使用者決定縮減需求或擴充架構；規劃大於需求時不詢問。
+ **法規依事實標示** : 檢查是否涉及個人資料、金額或憑證、具效力的簽核、對外提供資料或受管制的行業。
  - 確定不涉及 : 填「不適用」並寫明事實，於摘要供使用者確認；無法確定時視為涉及。
  - 涉及 : 記錄一筆待確認的假設，驗證人為負責追蹤的人，不視為法規的確認者。
+ **安全規則使用固定範圍** : 需求包含登入或身分驗證時，只檢查失敗上限、解鎖、重設密碼與閒置登出；其餘依需求引用的資訊安全規範。
+ **稽核列為預設規則** : 有關卡的流程，建議記錄操作者、時間與變更的資料，標示為技能的建議，由使用者於確認流程時決定。
+ **必須收斂** : 問題於開始時固定，新疑問記錄為假設；不改變需求的錯誤由技能自行修正；定稿檢核最多兩輪，仍未通過時維持草稿並結束。

### 文獻運用

本插件撰寫與審核文件的技能分為三類：

+ **文件生成技能** : 依三層文獻（憲章、指南、規約）撰寫規格文件，適用下列規則。
+ **輔助技能** : 將上游內容整理成供後續技能使用的文件，以三層文獻為選用的參考：專案已收錄對應的規約與指南時遵循，未收錄時不停止，格式依技能的樣板。目前為 `speckit-glossary`，產出 `glossary.md`；以及 `speckit-sdd-prompt`，產出提示詞與對照表，沒有對應的規約與指南。
+ **審核技能** : 與使用者確認並修改既有的規格文件，不重新詮釋需求，也不重新劃分子系統與模組；確認的方式依技能內附的規則，文件的寫法依專案已收錄的規約與指南，未收錄時停止。目前為 `speckit-spec-clarify`、`speckit-architecture-clarify` 與 `speckit-design-clarify`。

文件生成技能依下列規則生成產出文件：

> 上游文件 × ( 指南，無指南時為憲章 ) × 規約 → 產出文件

| 來源 | 決定的內容 |
|---|---|
| 上游文件 | 寫什麼 : 需求、名詞、架構與契約的內容，見「文件關係」與「技能分工」 |
| 指南或憲章 | 依什麼原則與方法寫 |
| 規約 | 章節、欄位、格式與檢核項目 |

各產出文件對應的指南與規約如下；同一類指南有多種做法時，每份產出文件採用其中一種，例如需求指南為 Agile BDD、Use Case 或 RFC 規格書，API 指南為 RESTful、gRPC 或 GraphQL；六角架構指南可與部署形態的架構指南搭配。規約隨指南與採用的工具、標準擇定；各文獻由誰決定、何時收錄，見「文獻的取得」：

| 產出文件 | 指南 | 規約 |
|---|---|---|
| `NNN/spec.md` | 需求指南 | 規格書規約；採用 Agile BDD 且專案已收錄 Gherkin 語法規約時，加上該規約並另存 `.feature` 檔 |
| `spec-overview.md` | 無，依憲章 | 需求總覽規約 |
| `arch-spec.md` | 架構指南 | 軟體架構藍圖規約 |
| `arch-overview.md` | 架構指南 | 架構總覽規約 |
| `adr` | 架構指南 | ADR 範本規約，MADR 或 Nygard 擇一 |
| `contracts.md` | 架構指南 | 契約清單規約 |
| `schema.md` | 關聯式資料建模指南 | 關聯式資料庫規約 |
| `cache.md` | NoSQL 資料建模指南 | 快取規約 |
| `micro-spec.md` | 模組微型規格指南 | 微型規格規約 |
| `api-spec` | API 指南 | API 契約規約與錯誤碼規約；GraphQL 使用 GraphQL 錯誤碼規約 |
| `event-spec` | 事件契約指南 | 事件契約規約 |
| `cli-spec.md` | CLI 指南 | CLI 契約規約與錯誤碼規約（結束碼） |
| `ai-spec.md` | 無，依憲章 | AI 契約規約 |
| `consumption.md` | 無，依憲章 | 消費對應規約 |
| `ui-spec.md` | 無，依憲章 | 介面規格規約 |
| `tasks.md` | 任務拆解指南 | 任務清單規約 |

+ **優先順序** : 規約與指南規範同一事項時，以規約為準；標示 `NON-NEGOTIABLE` 的條目只能加嚴，不得放寬。
+ **分階段滿足** : 規約要求的內容屬於軟體生命週期時，欄位不留空，填「不適用 : 由軟體生命週期評估」；標示 `NON-NEGOTIABLE` 的條目不得以此延後，仍須完成本階段的識別與記錄。
+ **缺少文獻** : 缺少需求指南或架構指南時停止；缺少其他指南或規約時，依「文獻的取得」補收錄。皆不以自身知識補寫。
+ **章節來源** : 文件生成技能不另備樣板，使用規約提供的空白骨架，使章節結構只有一個來源。
+ **寫入技能** : 技能執行時不讀取本文件；實作文件生成技能時，須將對應的指南、規約與上述規則寫入該技能的 `SKILL.md`。
+ **對應來源** : 指南與規約的搭配由 `docs/guidance/specification-driven-document.md` 決定；該文件修改時，同步修改上表與選項清單。

### 文獻的取得

指南與規約於能夠決定時才收錄，時機依各文獻的決定條件區分，不依其為指南或規約區分：

| 文獻 | 何時能夠決定 | 如何決定 | 收錄者 |
|---|---|---|---|
| 需求指南、架構指南 | 撰寫對應的文件前 | 使用者選擇 | `workkit-init-memory` |
| 關聯式與 NoSQL 資料建模指南、API 指南、CLI 指南、事件契約指南 | 架構定稿 | `contracts.md` 決定是否需要，`arch-spec.md` 決定採用哪一種；由架構技能提案，使用者於定稿時確認 | `speckit-design-contract` |
| 模組微型規格指南、任務拆解指南 | 產出對應的文件時 | 只有一種做法，不需選擇 | `speckit-design-module`、`speckit-task` |
| 規約 | 對應的指南已決定；取決於工具或標準者，另待 `arch-spec.md` 決定 | 依「文獻運用」的對應表；仍有多份可選時，詢問使用者 | 產出該文件的技能 |
| Gherkin 語法規約 | 撰寫採用 Agile BDD 的需求時 | 選用，詢問使用者 | `speckit-spec` |

+ **不於初始化時全部選定** : 初始化早於需求與架構的確認，無法判斷是否需要快取、事件或命令列介面；初始化以專案為單位，也無法表達各子系統採用不同的介面風格。預先收錄未採用的文獻，會使技能無法判斷專案的做法。
+ **已知的限制** : 組織規定的資料庫、介面風格或契約標準，於執行 `speckit-architecture` 時寫入架構描述，由架構採用並記錄；不需先收錄指南。
+ **判定與收錄分開** : 架構文件不依資料模型與契約的指南撰寫，且提案於定稿前可能改變；已收錄的文獻不會自動移除，因此定稿後才由使用該文獻的技能收錄。
+ **必要與選用** : 契約列於 `contracts.md` 後，對應的指南與規約即為必要，不詢問是否引入；Gherkin 語法規約為選用，未引入時驗收情境寫在 `spec.md`。

#### 選項清單

「有哪些做法可選」與「子系統選了什麼」分開記錄：

| 項目 | 內容 | 位置 | 何時增補 |
|---|---|---|---|
| 選項清單 | 各契約可採用的儲存類型、介面風格與契約標準，以及適用條件、指南與規約 | [`technology-options.md`](skills/speckit-architecture/references/technology-options.md)，所有專案共用 | 產出新的指南與規約後 |
| 技術選型 | 子系統採用的產品、儲存類型、介面風格與契約標準 | 各子系統的 `arch-spec.md`，理由寫於 `adr` | 每次架構決策 |

+ **依清單判定** : 技能不寫死可選的做法；依序採用使用者於架構描述指定者、既有的架構、清單中符合適用條件者。清單的排列不代表優先順序。
+ **增補** : 既有的契約類型增加新的格式時，先產出指南與規約並收錄為 `agentic-engineering` 的預存，再於清單加一列，不需修改技能的步驟。
+ **列入條件** : 只列已有指南的做法，不列產品；規約尚無預存者於清單標示，產出契約前須先生成。
+ **專案自行生成的做法** : 不寫入清單，插件更新時會被覆蓋；於架構描述寫明做法，以及指南與規約的識別；識別由架構技能記錄於對應的 `adr`，供後續技能讀取。
+ **全新的契約類型** : 不能只增補清單；須先修改契約清單規約限定的文件類型，以及契約的波次與觸發條件。

#### 取得的步驟

文件生成技能於產出前依下列步驟取得文獻：

1. **確認指南** : 依上表決定所需的指南；沒有對應指南的產出文件略過此步驟。
   - 缺少需求指南或架構指南 → 停止，並提示執行 `/software-design:workkit-init-memory`。
   - 資料模型與契約的指南，依該子系統的 `contracts.md` 與 `arch-spec.md` 決定；專案已收錄多份同類指南時，只採用該子系統決定的一份。
     + 架構未定稿 → 停止，並提示以 `speckit-architecture-clarify` 定稿。
     + 架構已定稿，但沒有決定儲存類型或介面風格 → 停止，並退回 `speckit-architecture`。
2. **決定規約** : 依所需的指南與「文獻運用」的對應表，列出所需的規約。有多份可選時，依 `arch-spec.md` 決定；仍無法決定時，詢問使用者。
3. **檢查專案** : 所需的指南與規約已存在於 `.claude/memory/` 時，直接使用。
4. **補收錄** : 有缺少時，叫用 `/agentic-engineering:workkit-select-preset` 以 `只補缺少` 模式，一次收錄所需的指南與規約，不更新其他已收錄的文獻；由該技能取得使用者的確認。不得以收錄規約的方式帶入未採用的指南。
   - 沒有對應的預存 → 停止，並提示以 `/agentic-engineering:wf-guideline` 或 `/agentic-engineering:wf-convention` 生成。
   - 使用者取消 → 停止，不產出文件。
   - 需求總覽規約由 `speckit-spec` 與規格書規約一併收錄，供 `speckit-spec-clarify` 定稿時使用；`speckit-spec-clarify` 發現未收錄時停止，並列出收錄的指令。
   - Gherkin 語法規約為選用；`speckit-spec` 以 BDD 新增變更而專案未收錄時，詢問使用者是否引入，同意後才收錄，不引入時不停止。也可由使用者以 `/agentic-engineering:workkit-select-preset` 收錄。
5. **讀取文獻** : 收錄完成後，自專案的 `.claude/memory/` 讀取，不讀取插件內的預存。

### 記憶

+ **不自帶記憶** : 憲章、知識、指南與規約由 `agentic-engineering` 的預存提供；本插件只記錄選項對應的識別：需求與架構的做法見 [`options.md`](skills/workkit-init-memory/references/options.md)，資料模型與契約的做法見 [`technology-options.md`](skills/speckit-architecture/references/technology-options.md)。
+ **專案記憶優先** : 文件生成技能參考專案的 `.claude/memory/`，不讀取插件內的預存；專案缺少所需的文獻時，依「文獻的取得」處理。
+ **收錄方式** : 需求指南與架構指南以 `/software-design:workkit-init-memory` 收錄；其他指南與規約由文件生成技能於首次使用時補收錄，也可自行以 `/agentic-engineering:workkit-select-preset` 指定。文獻依據的憲章與知識一併帶入。
+ **讀取順序** : 讀取產出文件對應的指南與規約；兩者未涵蓋或條目需要仲裁時，才讀取其依據的憲章。沒有指南的產出文件，直接讀取規約與其依據的憲章。知識已轉寫為指南與規約的內容，產出時不另行讀取。
