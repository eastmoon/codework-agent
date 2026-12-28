<!-- 規約文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/specification-event-asyncapi.md -->
<!-- AsyncAPI 3.0 規約 : 依「06 規約組合」的事件契約規約描述範本撰寫 -->
<!-- 版本 : 採用 AsyncAPI 3.0，與指導文件的範例一致；官方最新為 3.1.0，2026-12-23 依 https://github.com/asyncapi/spec/releases 核對 -->
<!-- 欄位 : 標準的必填欄位依 https://github.com/asyncapi/spec/blob/v3.0.0/spec/asyncapi.md 核對（2026-12-25）；其餘必填欄位依非同步事件契約指南的要求訂定，`x-` 開頭者為本預案訂定的擴充欄位 -->
<!-- 範本基礎 : 非同步事件契約指南 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : 規格驅動文件

# AsyncAPI 3.0 規約

## 宣告

+ 規約名稱 : AsyncAPI 3.0 規約
+ 輸出文件 : `.claude/memory/convention/specification-event-asyncapi.md`
+ 情境 : AsyncAPI 3.0

## 參考文件

+ 事件契約指南 : `.claude/memory/guideline/asynchronous-event-contract.md`
+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`
+ 抽象化、建模與結構分解原理憲章 : `.claude/memory/constitution/abstraction-modeling-and-structural-decomposition.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **事件契約指南** 為範本撰寫基礎，將條目詮釋為 **{{情境}}** 的實行範本。
+ **需求工程與優先級原理憲章** 的 SA-2.1（`event-spec` 的描述）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ **抽象化、建模與結構分解原理憲章** 的 SA-3.6（事件契約）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 契約符合 **{{情境}}** 的驗證規則，以腳本檢核。
+ `event-spec` 的結構與必填欄位如下，依 SA-3.6 寫為條目，以腳本檢核是否填寫。
  - 根層級 : 依序為 `asyncapi`、`info`、`defaultContentType`、`servers`、`channels`、`operations`、`components`；`info` 包含 `title`、`version` 與 `description`。
  - 契約狀態 : `info` 的擴充欄位 `x-status`（草稿、已凍結）與 `x-changelog`（版本、日期、變更內容）。
  - 通道 : `address`、`messages`、`description`；`address` 為 `<事件名稱>.v<主要版本>`，失敗通道加上 `.failed`。
  - 操作 : `action`、`channel`、`messages`、`summary`；`action` 以撰寫契約的應用程式為準，發布事件為 `send`，取用事件為 `receive`。
  - 訊息 : `name`、`title`、`summary`、`description`、`contentType`、`payload`、`correlationId`、`examples`；`description` 依序寫出前置條件、後置條件、不變量與補償事件，並以 `PRE-\d+`、`POST-\d+`、`INV-\d+` 編號。
  - 事件名稱 : 以過去式陳述已發生的事實，如 `order.created`。
  - 欄位 : 每個欄位寫出是否必填、型別、長度、範圍與格式；包含事件識別碼、事件版本、發生時間與關聯識別碼；失敗紀錄同樣列為訊息。
  - 訊息的擴充欄位 : `x-timeouts`（發送確認、單次處理、失敗紀錄、等待回覆）、`x-retry-policy`（各錯誤碼是否重試、次數上限、退避、用盡後的去處）、`x-delivery`（投遞語意、去重欄位、去重紀錄與通道的保留期限、順序欄位）、`x-logs`（日誌名稱、等級、記錄方、觸發時機）、`x-requirements`（對應的需求識別碼，如 `001/FR-001`）、`x-source-operations`（來源操作的清單；發布的事件填觸發的操作，取用的事件填處理的操作）。
+ 來源操作以 `<模組>.<操作>` 標示，如 `Order.cancel`，該操作須存在於對應的 `micro-spec.md`；依 SA-3.6 寫為條目，以腳本檢核。
+ `micro-spec.md` 中公開方式為事件的操作，至少對應一則訊息；以腳本檢核。
+ 於 SA-3.6 的條目附上 `event-spec` 的空白骨架，以 `yaml` 程式碼區塊呈現；欄位與順序與上列結構相同，待填內容以加上引號的 `"<待填 : 說明>"` 標示，不填入虛構的內容；此標記為骨架的內容，不視為規約未填寫的標記；完成的文件不得留有 `<待填 :`，以腳本檢核；`x-status` 為已凍結者視為完成。
+ `event-spec` 的每段描述只有一種解讀，不論由使用者提供或由模型產出，依 SA-2.1 `NON-NEGOTIABLE` 寫為條目，由人工或模型判定；文件未規定、留給實作決定的內容，不屬於有多種解讀。
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 工具與標準版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依 `event-spec` 的內容判定，並寫明由腳本、人工或模型判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
