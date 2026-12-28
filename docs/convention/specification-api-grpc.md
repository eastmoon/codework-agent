<!-- 規約文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/specification-api-grpc.md -->
<!-- gRPC Protocol Buffers 規約 : 依「06 規約組合」的 API 契約規約描述範本撰寫 -->
<!-- 版本 : 採用 proto3，與 gRPC API 設計指南的示範一致；官方最新的 Edition 為 2024，2026-12-25 依 https://protobuf.dev/editions/overview/ 核對；採用 Edition 時須改寫語法宣告與欄位存在性 -->
<!-- 結構 : 檔案的排列順序與命名依 https://protobuf.dev/programming-guides/style/ 核對；service config 的欄位依 https://github.com/grpc/grpc-proto/blob/master/grpc/service_config/service_config.proto 核對（2026-12-25） -->
<!-- 範本基礎 : gRPC API 設計指南；方法註解的欄位名稱與契約狀態由本預案訂定 -->
<!-- 範圍 : 錯誤碼由錯誤碼與 CLI Exit Code 規約承接 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : 規格驅動文件

# gRPC Protocol Buffers 規約

## 宣告

+ 規約名稱 : gRPC Protocol Buffers 規約
+ 輸出文件 : `.claude/memory/convention/specification-api-grpc.md`
+ 情境 : gRPC；契約以 Protocol Buffers proto3 撰寫

## 參考文件

+ API 指南 : `.claude/memory/guideline/grpc-api-design.md`
+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`
+ 抽象化、建模與結構分解原理憲章 : `.claude/memory/constitution/abstraction-modeling-and-structural-decomposition.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **API 指南** 為範本撰寫基礎，將條目詮釋為 **{{情境}}** 的實行範本。
+ **需求工程與優先級原理憲章** 的 SA-2.1（`api-spec` 的描述，不含錯誤碼）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ **抽象化、建模與結構分解原理憲章** 的 SA-3.6（API 契約）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 契約符合 **{{情境}}** 的語法，以腳本檢核。
+ `api-spec` 由 `.proto` 檔與 `service_config.json` 組成，結構與必填內容如下，依 SA-3.6 寫為條目，以腳本檢核是否填寫。
  - `.proto` 檔 : 檔名採 `lower_snake_case.proto`；依序為 檔案說明、`syntax = "proto3";`、`package`、`import`（依字母排序）、檔案選項、`service`、`message` 與 `enum`。
  - 檔案說明 : 以檔案開頭的註解依序列出 用途、版本、狀態（草稿、已凍結）、變更日誌（版本、日期、變更內容）、共用中繼資料、單則訊息的大小上限與健康檢查。
  - 共用中繼資料 : 身分驗證的鍵、選填的 `traceparent` 與 `tracestate`，以及追蹤上下文無效時的處理。
  - 健康檢查 : 採用 `grpc.health.v1.Health`；列出可查詢的服務名稱、`SERVING` 與 `NOT_SERVING` 的條件，以及截止時間。
  - `package` : 名稱以主版本結尾，如 `shop.order.v1`；不相容的變更另立新版套件。
  - 方法的註解 : 依序為 用途、前置條件、後置條件、失敗時、截止時間、重試、冪等、錯誤碼、需求、來源操作；沒有內容時填「不適用 : 原因」。
  - 方法註解的「錯誤碼」列出每個狀態碼、發生條件與錯誤細節的型別或 `reason`，並包含 `DEADLINE_EXCEEDED`；「需求」填對應的識別碼，如 `001/FR-001`。
  - 方法的選項 : `idempotency_level` 為 `NO_SIDE_EFFECTS` 或 `IDEMPOTENT`；寫入型方法的請求包含 `string request_id`。
  - 串流方法的註解另列 到期後如何接續、訊息數上限，以及中斷時已處理訊息的判定方式。
  - 欄位的註解 : 必填或選填、長度、範圍與格式；選填欄位寫明未填時的行為；自由文字註明「無格式限制」；回應欄位以相同方式註明。
  - 列舉 : 編號 `0` 為 `_UNSPECIFIED`，值的名稱以列舉名稱為前綴。
  - 移除的欄位以 `reserved` 保留編號與名稱。
  - `service_config.json` : `methodConfig` 涵蓋每個方法，並列出 `timeout`；可重試的方法另列 `retryPolicy` 的 `maxAttempts`、`initialBackoff`、`maxBackoff`、`backoffMultiplier` 與 `retryableStatusCodes`。
+ 來源操作以 `<模組>.<操作>` 標示，如 `Order.cancel`，該操作須存在於對應的 `micro-spec.md`；依 SA-3.6 寫為條目，以腳本檢核。
+ `micro-spec.md` 中公開方式為 API 的操作，至少對應一個方法；以腳本檢核。
+ `service_config.json` 的 `timeout` 與方法註解的截止時間一致；只有標示冪等的方法可設定 `retryPolicy`；以腳本檢核。
+ 未知的欄位編號忽略，已知欄位違規時回傳 `INVALID_ARGUMENT`；依指南的合併條目寫入，契約是否寫明由人工或模型判定。
+ 於 SA-3.6 的條目附上 `api-spec` 的空白骨架，`.proto` 以 `protobuf` 程式碼區塊、`service_config.json` 以 `json` 程式碼區塊呈現；內容的順序與上列結構相同，待填內容以 `<待填 : 說明>` 標示，不填入虛構的內容；此標記為骨架的內容，不視為規約未填寫的標記，骨架不需通過語法驗證；完成的文件不得留有 `<待填 :`，以腳本檢核；狀態為已凍結者視為完成。
+ `api-spec` 的每段描述（不含錯誤碼）只有一種解讀，不論由使用者提供或由模型產出，依 SA-2.1 `NON-NEGOTIABLE` 寫為條目，由人工或模型判定；文件未規定、留給實作決定的內容，不屬於有多種解讀。
+ 錯誤碼的代碼與意義由錯誤碼規約定義；`api-spec` 只列出適用的錯誤碼與發生條件。
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 工具與標準版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依 `api-spec` 的內容判定，並寫明由腳本、人工或模型判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
