<!-- 規約文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/specification-api-openapi.md -->
<!-- OpenAPI 3.1 規約 : 依「06 規約組合」的 API 契約規約描述範本撰寫 -->
<!-- 版本 : 採用 OpenAPI 3.1（最新修訂為 3.1.2），與指導文件的範例一致；官方最新為 3.2.1，2026-12-23 依 https://github.com/OAI/OpenAPI-Specification/releases 核對 -->
<!-- 範本基礎 : RESTful API 設計指南；gRPC 與 GraphQL 不以 OpenAPI 描述，另見 specification-api-grpc.md 與 specification-api-graphql.md -->
<!-- 欄位 : 標準的必填欄位依 https://github.com/OAI/OpenAPI-Specification/blob/main/versions/3.1.2.md 核對（2026-12-25）；其餘必填欄位依 RESTful API 設計指南的要求訂定，`x-` 開頭者為本預案訂定的擴充欄位 -->
<!-- 範圍 : 錯誤碼由錯誤碼與 CLI Exit Code 規約承接 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : 規格驅動文件

# OpenAPI 3.1 規約

## 宣告

+ 規約名稱 : OpenAPI 3.1 規約
+ 輸出文件 : `.claude/memory/convention/specification-api-openapi.md`
+ 情境 : OpenAPI 3.1

## 參考文件

+ API 指南 : `.claude/memory/guideline/restful-api-design.md`
+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`
+ 抽象化、建模與結構分解原理憲章 : `.claude/memory/constitution/abstraction-modeling-and-structural-decomposition.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **API 指南** 為範本撰寫基礎，將條目詮釋為 **{{情境}}** 的實行範本。
+ **需求工程與優先級原理憲章** 的 SA-2.1（`api-spec` 的描述，不含錯誤碼）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ **抽象化、建模與結構分解原理憲章** 的 SA-3.6（API 契約）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 契約符合 **{{情境}}** 的驗證規則，以腳本檢核。
+ `api-spec` 的結構與必填欄位如下，依 SA-3.6 寫為條目，以腳本檢核是否填寫。
  - 根層級 : 依序為 `openapi`、`info`、`servers`、`tags`、`security`、`paths`、`components`；`info` 包含 `title`、`version` 與 `description`。
  - 契約狀態 : `info` 的擴充欄位 `x-status`（草稿、已凍結）與 `x-changelog`（版本、日期、變更內容）。
  - 操作 : `operationId`、`summary`、`description`、`tags`、`parameters`、`responses`；有請求主體時加上 `requestBody`；認證方式與根層級不同時加上 `security`。
  - 操作的 `description` 依序寫出前置條件、後置條件與不變量；`operationId` 採小駝峰命名，不重複。
  - 操作的擴充欄位 : `x-client-timeout-ms`（毫秒）、`x-retry-policy`（次數上限、退避的起始值與上限、是否加入抖動）、`x-idempotency`（冪等方式與重複請求的回應，寫入型端點必填）、`x-requirements`（對應的需求識別碼，如 `001/FR-001`）、`x-source-operations`（來源操作的清單）。
  - 回應 : 成功的回應，以及每個適用錯誤的狀態碼與錯誤碼；錯誤回應引用 `components` 中唯一的錯誤結構。
  - 欄位 : 每個輸入欄位依型別寫出格式、長度與範圍；自由文字註明「無格式限制」；唯讀欄位標示 `readOnly`。
  - 共用端點 : 包含健康檢查端點；每個端點列出選填的 `traceparent` 與 `tracestate` 標頭。
+ 來源操作以 `<模組>.<操作>` 標示，如 `Order.cancel`，該操作須存在於對應的 `micro-spec.md`；依 SA-3.6 寫為條目，以腳本檢核。健康檢查等不對應模組操作的端點，`x-source-operations` 填空清單。
+ `micro-spec.md` 中公開方式為 API 的操作，至少對應一個端點；以腳本檢核。
+ 不以 `additionalProperties: false` 拒絕未知欄位；未知欄位忽略，已知欄位違規時拒絕；以腳本檢核。
+ 於 SA-3.6 的條目附上 `api-spec` 的空白骨架，以 `yaml` 程式碼區塊呈現；欄位與順序與上列結構相同，待填內容以加上引號的 `"<待填 : 說明>"` 標示，不填入虛構的內容；此標記為骨架的內容，不視為規約未填寫的標記；完成的文件不得留有 `<待填 :`，以腳本檢核；`x-status` 為已凍結者視為完成。
+ `api-spec` 的每段描述（不含錯誤碼）只有一種解讀，不論由使用者提供或由模型產出，依 SA-2.1 `NON-NEGOTIABLE` 寫為條目，由人工或模型判定；文件未規定、留給實作決定的內容，不屬於有多種解讀。
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 工具與標準版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依 `api-spec` 的內容判定，並寫明由腳本、人工或模型判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
