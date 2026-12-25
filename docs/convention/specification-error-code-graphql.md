<!-- 規約文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/specification-error-code-graphql.md -->
<!-- GraphQL 錯誤碼規約 : 依「06 規約組合」的錯誤碼與 CLI Exit Code 規約描述範本撰寫，不含結束碼；代碼表取材自 GraphQL API 設計指南，因此以該指南為範本基礎 -->
<!-- 代碼來源 : 共通錯誤碼、語意、HTTP 狀態碼與 retryable 取自 GraphQL API 設計指南 SD-3.2 的錯誤碼表；GraphQL 規格不定義 extensions 的內容，代碼屬於自訂 -->
<!-- 標記內容 : 組織有自己的代碼體系時，以組織的定義表取代代碼清單，並修改情境與規約名稱 -->
<!-- 範圍 : 只用於 GraphQL 的 `api-spec`，與 specification-api-graphql.md 並用；RESTful、gRPC 與 `cli-spec.md` 採用通用錯誤碼與 CLI Exit Code 規約 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : 規格驅動文件

# GraphQL 錯誤碼規約

## 宣告

+ 規約名稱 : GraphQL 錯誤碼規約
+ 輸出文件 : `.claude/memory/convention/specification-error-code-graphql.md`
+ 情境 : 以 `errors[].extensions.code` 回報的 GraphQL 錯誤碼體系

## 參考文件

+ API 指南 : `.claude/memory/guideline/graphql-api-design.md`
+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`
+ 介面、契約與抽象設計原理憲章 : `.claude/memory/constitution/interface-contract-and-abstraction-design.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **API 指南** 為範本撰寫基礎，將條目詮釋為 **{{情境}}** 的實行範本；只撰寫與錯誤碼、錯誤回應相關的內容，其餘由 GraphQL 規約承接，包含超時與重試的數值、冪等鍵的作用範圍、保存期限與不佔用鍵的情形、降級欄位的宣告，以及 `transport.md` 的章節結構，不重複撰寫。
+ **需求工程與優先級原理憲章** 的 SA-2.1（錯誤碼）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ **介面、契約與抽象設計原理憲章** 的 SD-3.3（錯誤行為）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ **容錯、可演進性與簡潔性原理憲章** 的 SD-5.4（錯誤分類碼）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 共通錯誤碼的定義表為下列清單，每份契約的意義相同；只寫入此處列出的代碼。
  - 共通錯誤碼（代碼 : 語意；HTTP 狀態碼；`retryable`）
    + GRAPHQL_PARSE_FAILED : 文件語法錯誤；400；false
    + GRAPHQL_VALIDATION_FAILED : 文件不符合 SDL，包含未定義的欄位或引數；400；false
    + INPUT_VALIDATION_FAILED : 輸入值違反型別、長度、範圍或格式；執行前發現為 400，執行中發現為 200；false
    + QUERY_LIMIT_EXCEEDED : 文件超過長度、深度或複雜度上限；400；false
    + UNAUTHENTICATED : 身分驗證失敗；整個請求被拒為 401，單一欄位為 200；false
    + FORBIDDEN : 授權不足；整個請求被拒為 403，單一欄位為 200；false
    + IDEMPOTENCY_KEY_REUSED : 相同的鍵搭配不同的輸入；200；false
    + IDEMPOTENCY_KEY_IN_PROGRESS : 相同的鍵仍在處理中；200；true
    + RATE_LIMITED : 超過限流配額；429；true
    + TIMEOUT : 超過伺服器處理上限；200；true
    + DEPENDENCY_UNAVAILABLE : 欄位的相依服務逾時、失敗或熔斷中；200；true
    + DEPENDENCY_INVALID_RESPONSE : 外部 API 的回應不符合其契約；200；false
    + SERVICE_UNAVAILABLE : 服務暫時無法處理整個請求；503；true
    + INTERNAL_ERROR : 未分類的內部錯誤；執行前發生為 500，執行中發生為 200；false
+ 語意相近的共通錯誤碼依違規的種類區分，不論內容寫於查詢文件或變數；指南並列兩個代碼時，以此為準。
  - 未定義的欄位、引數或輸入欄位為 `GRAPHQL_VALIDATION_FAILED`；已定義的引數或輸入欄位，其值違規為 `INPUT_VALIDATION_FAILED`。
  - 根欄位超過伺服器處理上限為 `TIMEOUT`；單一欄位的相依服務逾時為 `DEPENDENCY_UNAVAILABLE`。
+ HTTP 狀態碼只適用於以 HTTP 傳輸的 Query 與 Mutation；Subscription 經 WebSocket 回報的錯誤只提供 `errors[]` 的內容，不對應 HTTP 狀態碼。
+ `transport.md` 的錯誤碼表列出根欄位描述使用的所有代碼，以及 `GRAPHQL_PARSE_FAILED`、`GRAPHQL_VALIDATION_FAILED` 與 `QUERY_LIMIT_EXCEEDED`；這三個代碼於執行前拒絕整個請求，不逐一列於根欄位；以腳本檢核。
+ 領域錯誤碼由各契約於 `transport.md` 的錯誤章節定義，如 `PRODUCT_NOT_FOUND`、`VERSION_CONFLICT`；依 SD-3.3 寫為條目。
  - 每個代碼列出 語意、發生條件、HTTP 狀態碼與 `retryable`；領域錯誤碼只在執行中發生，HTTP 狀態碼一律為 200。
  - 命名符合 `^[A-Z][A-Z0-9]*(_[A-Z0-9]+)*$`，不與共通錯誤碼重複，也不為共通錯誤碼已涵蓋的情況另立代碼；格式與重複以腳本檢核，涵蓋與否由人工判定。
  - 代碼發布後不改變語意，也不重複使用；由人工判定。
+ 錯誤回應的結構如下，依 SD-3.3 與 SD-5.4 寫為條目，以腳本檢核。
  - 每個錯誤的 `extensions` 包含 `code`、`retryable` 與 `traceId`；得知可重試的時間時加上 `retryAfterMs`。
  - `INPUT_VALIDATION_FAILED` 另包含 `violations`，逐項列出 `field`、`rule` 與 `condition`。
  - `rule` 為 TYPE（型別、必填、列舉值）、LENGTH（文字長度、清單項目數）、RANGE（數值或日期的範圍、跨欄位條件）、FORMAT（文字或自訂純量的格式）；跨欄位條件的 `field` 填包含這些欄位的輸入型別路徑，條件跨多個根欄位引數時填根欄位名稱。
  - 型別、必填、列舉值與自訂純量的格式於執行前驗證；長度、範圍、跨欄位條件，以及 `String` 與 `ID` 的文字格式於執行中驗證；HTTP 狀態碼依此決定。
+ `transport.md` 的錯誤章節寫明呼叫端以 `code` 判斷分支，不解析 `message`，也不以 HTTP 狀態碼 200 視為成功；依 SD-3.3 寫為條目，由人工或模型判定。
+ `TIMEOUT` 代表結果未知；Mutation 只在沿用相同的 `idempotencyKey` 與相同輸入時重試；依指南的 SD-5.1 與 SD-5.2 寫入。
+ 通用錯誤碼規約的代碼未列於上列定義表時不使用，如 `INVALID_ARGUMENT`；兩者同名的 `UNAUTHENTICATED` 依上列定義；同一專案另有 RESTful 或 gRPC 介面時，各介面採用各自的定義表，轉換由介面的邊界處理。
+ 代碼是否在共通定義表或契約的領域錯誤碼中，以腳本檢核；語意是否相符由人工判定。
+ 錯誤碼定義表的每段描述只有一種解讀，不論由使用者提供或由模型產出，依 SA-2.1 `NON-NEGOTIABLE` 寫為條目，由人工或模型判定；文件未規定、留給實作決定的內容，不屬於有多種解讀。
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 工具與標準版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ `api-spec` 由 `schema.graphql`（SDL）與 `transport.md`（傳輸說明）組成；檢核項目依 `api-spec` 的內容判定，並寫明由腳本、人工或模型判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
