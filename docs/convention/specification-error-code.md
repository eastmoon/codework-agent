<!-- 規約文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/specification-error-code.md -->
<!-- 通用錯誤碼與 CLI Exit Code 規約 : 依「06 規約組合」的錯誤碼與 CLI Exit Code 規約描述範本撰寫 -->
<!-- 代碼來源 : 錯誤碼、語意與 HTTP 狀態碼的對應取自 google.rpc.Code（https://github.com/googleapis/googleapis/blob/master/google/rpc/code.proto，2026-12-23 核對），不含表示成功的 OK；499 不是 HTTP 標準的狀態碼 -->
<!-- 結束碼 : 0 為成功、1 為執行失敗、2 為用法錯誤，為命令列程式常見的慣例，不是單一標準的規定 -->
<!-- 標記內容 : 組織有自己的代碼體系時，以組織的定義表取代代碼清單，並修改情境與規約名稱 -->
<!-- 範本基礎 : RESTful API 設計指南與 POSIX CLI 設計指南；專案採用其他介面風格時，將 API 指南的檔名改為 grpc-api-design.md 或 graphql-api-design.md -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : 規格驅動文件

# 通用錯誤碼與 CLI Exit Code 規約

## 宣告

+ 規約名稱 : 通用錯誤碼與 CLI Exit Code 規約
+ 輸出文件 : `.claude/memory/convention/specification-error-code.md`
+ 情境 : 採用 google.rpc.Code 錯誤碼與 0、1、2 結束碼的通用代碼體系

## 參考文件

+ API 指南 : `.claude/memory/guideline/restful-api-design.md`
+ CLI 指南 : `.claude/memory/guideline/posix-cli-design.md`
+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`
+ 介面、契約與抽象設計原理憲章 : `.claude/memory/constitution/interface-contract-and-abstraction-design.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **API 指南**、**CLI 指南** 為範本撰寫基礎，將條目詮釋為 **{{情境}}** 的實行範本。
+ **需求工程與優先級原理憲章** 的 SA-2.1（`cli` 的描述與錯誤碼）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ **介面、契約與抽象設計原理憲章** 的 SD-3.3（錯誤行為）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ **容錯、可演進性與簡潔性原理憲章** 的 SD-5.4（錯誤分類碼）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 錯誤碼與結束碼的定義表為下列清單；只寫入此處列出的代碼。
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
+ 代碼是否在定義表中以腳本檢核；語意是否相符由人工判定。
+ `cli` 與錯誤碼定義表的每段描述只有一種解讀，不論由使用者提供或由模型產出，依 SA-2.1 `NON-NEGOTIABLE` 寫為條目，由人工或模型判定；文件未規定、留給實作決定的內容，不屬於有多種解讀。
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 工具與標準版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依 `api-spec` 與 `cli` 的內容判定，並寫明由腳本、人工或模型判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
