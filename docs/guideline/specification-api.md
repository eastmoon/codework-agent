<!-- 指南文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份指南，每份指南綁定一個方向 -->
<!-- 生成方式 : /agentic-engineering:wf-guideline docs/guideline/specification-api.md -->
<!-- 選用 : 工作流會生成本檔的所有章節；專案只採用一個方向時，只以該章節的內容執行 /agentic-engineering:workkit-generate-guideline -->
<!-- RESTful API 設計指南 : 依「05 指南組合」的 API 指南描述範本撰寫，方向為 RESTful -->
<!-- gRPC API 設計指南 : 依「05 指南組合」的 API 指南描述範本撰寫，方向為 gRPC -->
<!-- GraphQL API 設計指南 : 依「05 指南組合」的 API 指南描述範本撰寫，方向為 GraphQL -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域；位於第一個一級標題之前，工作流不予執行，由 wf-preset-agentic-engineering-memory 收錄預存時對應至預存目錄的領域欄 -->

+ 領域 : 規格驅動文件

# RESTful API 設計指南

## 宣告

+ 指南名稱 : RESTful API 設計指南
+ 輸出文件 : `.claude/memory/guideline/restful-api-design.md`
+ 方向 : RESTful

## 參考文件

+ 介面、契約與抽象設計原理憲章 : `.claude/memory/constitution/interface-contract-and-abstraction-design.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 防禦性編程、錯誤處理與資源安全原理憲章 : `.claude/memory/constitution/defensive-programming-error-handling-and-resource-safety.md`
+ 網路通訊與資訊安全原理知識 : `.claude/memory/knowledge/network-communication-and-information-security.md`
+ 分散式系統與微服務架構原理知識 : `.claude/memory/knowledge/distributed-systems-and-microservice-architecture.md`
+ 軟體工程、測試與可觀測性原理知識 : `.claude/memory/knowledge/software-engineering-testing-and-observability.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 「契約」章節的詮釋內容如下
  - 僅採用 **介面、契約與抽象設計原理憲章** 的 SD-3.2（API 的邊界驗證）、SD-3.6（跨服務 API）為條目。
+ 「容錯與可觀測性」章節的詮釋內容如下
  - 僅採用 **容錯、可演進性與簡潔性原理憲章** 的 SD-5.1（API 呼叫的超時）、SD-5.1（API 呼叫的重試、熔斷與降級）、SD-5.2（寫入型 API）、SD-5.4（健康檢查端點與追蹤上下文傳遞）為條目。
+ 「輸入驗證」章節的詮釋內容如下
  - 僅採用 **防禦性編程、錯誤處理與資源安全原理憲章** 的 CW-5.1（外部 API 的輸入）、CW-5.1（使用者介面的輸入）為條目。
+ 基於 **{{方向}}** 說明每個條目的實行方式，並提供轉譯示範；不只重述原則名稱。
+ 以 **網路通訊與資訊安全原理知識** 的 CS-3.1「網路協定堆疊」、CS-3.2「安全與密碼學基礎」名詞撰寫條目；**網路通訊與資訊安全原理知識** 不作為條目。
+ 以 **分散式系統與微服務架構原理知識** 的 SE-2.4「分散式交易」、SE-2.5「高可用與容錯機制」、SE-2.8「冪等性」名詞撰寫條目；**分散式系統與微服務架構原理知識** 不作為條目。
+ 以 **軟體工程、測試與可觀測性原理知識** 的 SE-3.4「可觀測性三大支柱」名詞撰寫條目；**軟體工程、測試與可觀測性原理知識** 不作為條目。
+ 條目作用於契約文件：寫出端點、欄位、型別與錯誤碼；不規定伺服器內部的處理方式。
+ 示範須寫明超時與輸入限制；片段省略的內容，於指南註明不代表契約可以省略。
+ SD-5.1（API 呼叫的重試）的錯誤性質：`429`、`502`、`503`、`504` 為暫時性；`400`、`401`、`403`、`404`、`409`、`412`、`422` 為非暫時性，唯首次請求仍在處理中的 `409` 為暫時性；`500` 不視為暫時性。
+ SD-5.2（寫入型 API）的 `POST` 與 `PATCH` 必填標頭 `Idempotency-Key`；`If-Match` 僅用於防止並行覆寫，不取代 `Idempotency-Key`，兩者並用時先判定 `Idempotency-Key`。
+ SD-5.4（追蹤上下文傳遞）採用 W3C Trace Context 的 `traceparent` 與 `tracestate`，皆為選填；兩者僅供觀測，無效時依該標準忽略，不回傳 `400`。此為指南自訂的例外，憲章未收錄；於指南註明與 CW-5.1、AR-1 的差異及採用 W3C 的理由，不稱為 AR-1 的例外：
  - `traceparent` 未提供或格式不符時，連同 `tracestate` 整個捨棄，開始新的 Trace，不得部分修正。
  - 僅 `tracestate` 格式不符時，捨棄 `tracestate`，`traceparent` 照常使用。
  - `traceparent` 接受高於 `00` 的版本，`ff` 除外；全為 0 的 Trace ID 或親代 Span ID 不合法。
+ 納入條目「衝突」所列的仲裁規則 AR-1、AR-2，不另行取捨。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 條目名稱後以括號標示面向者，只撰寫該面向；未列出的憲章條目由其他文件承接或仍由憲章規範，不寫入。指名的憲章條目未寫入指南時，逐一列於總結並說明原因。

# gRPC API 設計指南

## 宣告

+ 指南名稱 : gRPC API 設計指南
+ 輸出文件 : `.claude/memory/guideline/grpc-api-design.md`
+ 方向 : gRPC

## 參考文件

+ 介面、契約與抽象設計原理憲章 : `.claude/memory/constitution/interface-contract-and-abstraction-design.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 防禦性編程、錯誤處理與資源安全原理憲章 : `.claude/memory/constitution/defensive-programming-error-handling-and-resource-safety.md`
+ 網路通訊與資訊安全原理知識 : `.claude/memory/knowledge/network-communication-and-information-security.md`
+ 分散式系統與微服務架構原理知識 : `.claude/memory/knowledge/distributed-systems-and-microservice-architecture.md`
+ 軟體工程、測試與可觀測性原理知識 : `.claude/memory/knowledge/software-engineering-testing-and-observability.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 「契約」章節的詮釋內容如下
  - 僅採用 **介面、契約與抽象設計原理憲章** 的 SD-3.2（API 的邊界驗證）、SD-3.6（跨服務 API）為條目。
+ 「容錯與可觀測性」章節的詮釋內容如下
  - 僅採用 **容錯、可演進性與簡潔性原理憲章** 的 SD-5.1（API 呼叫的超時）、SD-5.1（API 呼叫的重試、熔斷與降級）、SD-5.2（寫入型 API）、SD-5.4（健康檢查端點與追蹤上下文傳遞）為條目。
+ 「輸入驗證」章節的詮釋內容如下
  - 僅採用 **防禦性編程、錯誤處理與資源安全原理憲章** 的 CW-5.1（外部 API 的輸入）、CW-5.1（使用者介面的輸入）為條目。
+ 基於 **{{方向}}** 說明每個條目的實行方式，並提供轉譯示範；不只重述原則名稱。
+ 以 **網路通訊與資訊安全原理知識** 的 CS-3.1「網路協定堆疊」、CS-3.2「安全與密碼學基礎」名詞撰寫條目；**網路通訊與資訊安全原理知識** 不作為條目。
+ 以 **分散式系統與微服務架構原理知識** 的 SE-2.4「分散式交易」、SE-2.5「高可用與容錯機制」、SE-2.8「冪等性」名詞撰寫條目；**分散式系統與微服務架構原理知識** 不作為條目。
+ 以 **軟體工程、測試與可觀測性原理知識** 的 SE-3.4「可觀測性三大支柱」名詞撰寫條目；**軟體工程、測試與可觀測性原理知識** 不作為條目。
+ 條目作用於契約文件：寫出端點、欄位、型別與錯誤碼；不規定伺服器內部的處理方式。
+ 示範須寫明超時與輸入限制；片段省略的內容，於指南註明不代表契約可以省略。
+ SD-5.1（API 呼叫的重試）的重試判定包含 `INTERNAL` 與 `UNKNOWN`，兩者不重試。
+ SD-5.2（寫入型 API）以請求訊息的必填欄位 `request_id` 識別重複請求；相同的 `request_id` 與相同內容仍在處理中時，回傳 `UNAVAILABLE`，附 `reason` 為 `REQUEST_IN_PROGRESS` 的 `google.rpc.ErrorInfo` 與 `google.rpc.RetryInfo`。
+ SD-5.4（追蹤上下文傳遞）採用 W3C Trace Context 的 `traceparent` 與 `tracestate`，皆為選填；兩者僅供觀測，無效時依該標準忽略，不回傳 `INVALID_ARGUMENT`。此為指南自訂的例外，憲章未收錄；於指南註明與 CW-5.1、AR-1 的差異及採用 W3C 的理由，不稱為 AR-1 的例外：
  - `traceparent` 未提供或格式不符時，連同 `tracestate` 整個捨棄，開始新的 Trace，不得部分修正。
  - 僅 `tracestate` 格式不符時，捨棄 `tracestate`，`traceparent` 照常使用。
  - 服務回傳的錯誤附 `google.rpc.RequestInfo`，以其 `request_id` 填入 Trace ID，並註明與作為冪等鍵的 `request_id` 意義不同。
+ 納入條目「衝突」所列的仲裁規則 AR-1、AR-2，不另行取捨。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 條目名稱後以括號標示面向者，只撰寫該面向；未列出的憲章條目由其他文件承接或仍由憲章規範，不寫入。指名的憲章條目未寫入指南時，逐一列於總結並說明原因。

# GraphQL API 設計指南

## 宣告

+ 指南名稱 : GraphQL API 設計指南
+ 輸出文件 : `.claude/memory/guideline/graphql-api-design.md`
+ 方向 : GraphQL

## 參考文件

+ 介面、契約與抽象設計原理憲章 : `.claude/memory/constitution/interface-contract-and-abstraction-design.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 防禦性編程、錯誤處理與資源安全原理憲章 : `.claude/memory/constitution/defensive-programming-error-handling-and-resource-safety.md`
+ 網路通訊與資訊安全原理知識 : `.claude/memory/knowledge/network-communication-and-information-security.md`
+ 分散式系統與微服務架構原理知識 : `.claude/memory/knowledge/distributed-systems-and-microservice-architecture.md`
+ 軟體工程、測試與可觀測性原理知識 : `.claude/memory/knowledge/software-engineering-testing-and-observability.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 「契約」章節的詮釋內容如下
  - 僅採用 **介面、契約與抽象設計原理憲章** 的 SD-3.2（API 的邊界驗證）、SD-3.6（跨服務 API）為條目。
+ 「容錯與可觀測性」章節的詮釋內容如下
  - 僅採用 **容錯、可演進性與簡潔性原理憲章** 的 SD-5.1（API 呼叫的超時）、SD-5.1（API 呼叫的重試、熔斷與降級）、SD-5.2（寫入型 API）、SD-5.4（健康檢查端點與追蹤上下文傳遞）為條目。
+ 「輸入驗證」章節的詮釋內容如下
  - 僅採用 **防禦性編程、錯誤處理與資源安全原理憲章** 的 CW-5.1（外部 API 的輸入）、CW-5.1（使用者介面的輸入）為條目。
+ 基於 **{{方向}}** 說明每個條目的實行方式，並提供轉譯示範；不只重述原則名稱。
+ 以 **網路通訊與資訊安全原理知識** 的 CS-3.1「網路協定堆疊」、CS-3.2「安全與密碼學基礎」名詞撰寫條目；**網路通訊與資訊安全原理知識** 不作為條目。
+ 以 **分散式系統與微服務架構原理知識** 的 SE-2.4「分散式交易」、SE-2.5「高可用與容錯機制」、SE-2.8「冪等性」名詞撰寫條目；**分散式系統與微服務架構原理知識** 不作為條目。
+ 以 **軟體工程、測試與可觀測性原理知識** 的 SE-3.4「可觀測性三大支柱」名詞撰寫條目；**軟體工程、測試與可觀測性原理知識** 不作為條目。
+ 條目作用於契約文件：寫出端點、欄位、型別與錯誤碼；不規定伺服器內部的處理方式。
+ 示範須寫明超時與輸入限制；片段省略的內容，於指南註明不代表契約可以省略。
+ SD-5.2（寫入型 API）的每個 Mutation 輸入型別必填 `idempotencyKey`；版本比對僅用於防止並行覆寫，不取代 `idempotencyKey`。
+ SD-5.4（追蹤上下文傳遞）採用 W3C Trace Context 的 `traceparent` 與 `tracestate`，皆為選填；兩者僅供觀測，無效時依該標準忽略，不回報錯誤。此為指南自訂的例外，憲章未收錄；於指南註明與 CW-5.1、AR-1 的差異及採用 W3C 的理由，不稱為 AR-1 的例外：
  - `traceparent` 未提供或格式不符時，連同 `tracestate` 整個捨棄，開始新的 Trace，不得部分修正。
  - 僅 `tracestate` 格式不符時，捨棄 `tracestate`，`traceparent` 照常使用。
+ 納入條目「衝突」所列的仲裁規則 AR-1、AR-2，不另行取捨。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 條目名稱後以括號標示面向者，只撰寫該面向；未列出的憲章條目由其他文件承接或仍由憲章規範，不寫入。指名的憲章條目未寫入指南時，逐一列於總結並說明原因。
