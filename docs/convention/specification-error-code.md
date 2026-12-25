<!-- 規約文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/specification-error-code.md -->
<!-- 通用錯誤碼與 CLI Exit Code 規約 : 依「06 規約組合」的錯誤碼與 CLI Exit Code 規約描述範本撰寫 -->
<!-- 代碼來源 : 錯誤碼、語意與 HTTP 狀態碼的對應取自 google.rpc.Code（https://github.com/googleapis/googleapis/blob/master/google/rpc/code.proto，2026-12-23 核對），不含表示成功的 OK；499 不是 HTTP 標準的狀態碼 -->
<!-- 結束碼 : 0 為成功、1 為執行失敗、2 為用法錯誤，為命令列程式常見的慣例，不是單一標準的規定 -->
<!-- 標記內容 : 組織有自己的代碼體系時，以組織的定義表取代代碼清單，並修改情境與規約名稱 -->
<!-- 範本基礎 : 憲章條目；本規約不取材自指南，專案沒有 API 或 CLI 指南時仍可生成 -->
<!-- 適用 : 錯誤碼適用於 RESTful 與 gRPC 的 `api-spec`，結束碼適用於 `cli-spec.md`；GraphQL 的錯誤碼採用 specification-error-code-graphql.md，該專案有 `cli-spec.md` 時仍以本規約規定結束碼 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : 規格驅動文件

# 通用錯誤碼與 CLI Exit Code 規約

## 宣告

+ 規約名稱 : 通用錯誤碼與 CLI Exit Code 規約
+ 輸出文件 : `.claude/memory/convention/specification-error-code.md`
+ 情境 : 採用 google.rpc.Code 錯誤碼與 0、1、2 結束碼的通用代碼體系

## 參考文件

+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`
+ 介面、契約與抽象設計原理憲章 : `.claude/memory/constitution/interface-contract-and-abstraction-design.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 本規約不取材自指南；以下列憲章條目為範本撰寫基礎，將條目詮釋為 **{{情境}}** 的實行範本。
+ 適用範圍 : 錯誤碼適用於 RESTful 或 gRPC 的 `api-spec`，結束碼適用於 `cli-spec.md`；專案沒有的產出物，對應的部分不適用，不判定為違反。適用範圍寫於治理段落，並於各條目標明適用的部分。
+ **需求工程與優先級原理憲章** 的 SA-2.1（`cli-spec.md` 的描述與錯誤碼）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目不寫為條目。
+ **介面、契約與抽象設計原理憲章** 的 SD-3.3（錯誤行為）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目不寫為條目。
+ **容錯、可演進性與簡潔性原理憲章** 的 SD-5.4（錯誤分類碼）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目不寫為條目。
+ 錯誤碼與結束碼的定義表為下列清單；規約只寫入此處列出的代碼。
  - 錯誤碼（代碼 : 語意；對應的 HTTP 狀態碼）
    + CANCELLED : 作業被取消，通常由呼叫者取消；499
    + UNKNOWN : 未知的錯誤，或來源未提供足夠的錯誤資訊；500
    + INVALID_ARGUMENT : 引數無效，與系統狀態無關；400
    + DEADLINE_EXCEEDED : 作業完成前已逾期；改變狀態的作業可能已經完成；504
    + NOT_FOUND : 找不到要求的實體；404
    + ALREADY_EXISTS : 要建立的實體已存在；409
    + PERMISSION_DENIED : 已識別的呼叫者沒有執行作業的權限；403
    + UNAUTHENTICATED : 沒有有效的身分驗證憑證；401
    + RESOURCE_EXHAUSTED : 資源已耗盡，如配額或儲存空間；429
    + FAILED_PRECONDITION : 系統狀態不符合作業的前提，狀態修正前不宜重試；400
    + ABORTED : 作業中止，通常因並行衝突，宜由較高的層級重試；409
    + OUT_OF_RANGE : 作業超出有效範圍，系統狀態改變後可能成立；400
    + UNIMPLEMENTED : 作業未實作、不支援或未啟用；501
    + INTERNAL : 內部錯誤，系統預期的不變量被破壞；500
    + UNAVAILABLE : 服務暫時無法使用，可延後重試；非冪等的作業不一定能安全重試；503
    + DATA_LOSS : 無法復原的資料遺失或損毀；500
  - 結束碼（代碼 : 語意）
    + 0 : 執行成功
    + 1 : 執行失敗
    + 2 : 命令用法錯誤，如未定義的選項或無效的引數
+ HTTP 狀態碼只用於 RESTful，為預設的對應，專屬錯誤碼依其對應的錯誤碼決定；gRPC 不使用此欄，不列檢核項目。契約適用的 API 指南已規定 HTTP 狀態碼或 gRPC 狀態碼的情形，以指南為準，不判定為語意不符。依 SD-3.3 寫為條目，由人工對照該指南判定。
+ `api-spec` 中採用契約錯誤結構的每個錯誤標示錯誤碼，`cli-spec.md` 的每種結束情形標示結束碼；錯誤碼使用定義表的代碼或契約的專屬錯誤碼，結束碼只使用定義表的代碼。依 SD-5.4 寫為條目，強度維持「應」。
  - 沒有契約錯誤結構的回應不標示錯誤碼，如健康檢查的回應，以及閘道或代理產生的回應。
+ 契約可另列專屬錯誤碼，用於通用代碼無法區分的情形，如 `ORDER_NOT_FOUND`；是否需要另列由契約決定，不列檢核項目。規約不列舉專屬錯誤碼，下列規則依 SD-3.3 寫為條目：
  - 名稱符合 `^[A-Z][A-Z0-9]*(_[A-Z0-9]+)*$`，且不與定義表的代碼同名；同一代碼在 `api-spec` 各處的語意，以及對應的定義表錯誤碼相同。
  - 發布後不改變語意；由人工對照前一版 `api-spec` 判定。
  - 每個專屬錯誤碼對應一個定義表的錯誤碼，且語意不超出該代碼的範圍。
  - RESTful : 錯誤回應的代碼欄位填專屬錯誤碼，並於回應的說明以「專屬錯誤碼（對應的錯誤碼）: 發生條件」列出，如 `ORDER_NOT_FOUND（NOT_FOUND）: 訂單不存在`；直接使用定義表的錯誤碼時，以「錯誤碼 : 發生條件」列出。
  - gRPC : 狀態碼使用定義表的錯誤碼，專屬錯誤碼填於 `google.rpc.ErrorInfo` 的 `reason`，兩者一併列於方法的註解。
+ 代碼是否在定義表中，以及專屬錯誤碼的命名與是否列出對應的代碼，以腳本檢核；語意與對應是否相符由人工判定。
+ `cli-spec.md` 的描述，以及 `api-spec` 中錯誤碼的發生條件，每段只有一種解讀，不論由使用者提供或由模型產出，依 SA-2.1 `NON-NEGOTIABLE` 寫為條目，由人工或模型判定；文件未規定、留給實作決定的內容，不屬於有多種解讀。
+ 條目保留憲章的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 工具與標準版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依 `api-spec` 與 `cli-spec.md` 的內容判定，並寫明由腳本、人工或模型判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
