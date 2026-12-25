# gRPC API 設計指南

+ 依據 : 介面、契約與抽象設計原理憲章, 容錯、可演進性與簡潔性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 網路通訊與資訊安全原理知識, 分散式系統與微服務架構原理知識, 軟體工程、測試與可觀測性原理知識

## 適用範圍

+ 本指南作用於 gRPC API 的契約文件，包含 `.proto` 檔、方法的錯誤碼與截止時間說明，以及隨契約提供給呼叫端的 service config。
+ 契約文件寫出下列內容，本指南不規定伺服器內部的處理方式：
  - 端點 : 方法的完整路徑 `/套件.服務/方法` 與呼叫模式（一元、伺服器串流、用戶端串流、雙向串流）。
  - 欄位與型別 : 請求與回應訊息的欄位、欄位編號、型別與限制，以及使用的中繼資料（Metadata）鍵。
  - 錯誤碼 : 每個方法可能回傳的 gRPC 狀態碼、發生條件與錯誤細節（Error Details）型別。
+ 強度依憲章：標題加註（NON-NEGOTIABLE）者為必須；未標示者為應；加註（可選手法）者為建議。
+ 示範中的服務名稱、時間、次數與長度皆為示意值，實際數值由各 API 的契約文件決定。片段僅呈現該條目的重點，未列出的截止時間、輸入限制與錯誤碼不代表契約可以省略。

## 契約

### SD-3.2 契約式設計（API 的邊界驗證）

契約應讓呼叫端只讀 `.proto` 與方法說明，就得知呼叫成立的條件、完成後的保證與失敗時的錯誤碼。收到違規輸入時的拒絕行為見「輸入驗證」章節。

+ 前置條件 : 應寫於欄位或方法的註解，隨 `.proto` 交付。Protobuf 的型別只表達線路上的編碼，`int32` 不表達「大於 0」，`string` 不表達長度與格式，這些限制應另行寫出。
+ 後置條件與不變量 : 應寫於方法註解，說明狀態碼為 `OK` 時成立的結果，以及失敗時資源維持的狀態。
+ 欄位存在性 : proto3 的純量欄位未填時讀到預設值，無法與明確填入 `0` 或空字串區分。必填且預設值為合法值的欄位、以及「未填」具有獨立意義的欄位，應宣告為 `optional`。
+ 列舉 : 編號 `0` 應保留給 `_UNSPECIFIED`，並於註解寫明請求中填入此值時視為未填。
+ 錯誤碼 : 每個方法應列出可能回傳的狀態碼與條件，並依下表選用；避免以 `UNKNOWN` 或 `INTERNAL` 回報可指明條件的失敗，亦避免以 `OK` 搭配回應內的錯誤欄位表示失敗。

| 不成立的條件 | 狀態碼 | 錯誤細節 |
| --- | --- | --- |
| 欄位本身不合法，與系統狀態無關 | `INVALID_ARGUMENT` | `google.rpc.BadRequest` |
| 欄位合法，但資源目前的狀態不允許此操作 | `FAILED_PRECONDITION` | `google.rpc.ErrorInfo` |
| 指定的資源不存在 | `NOT_FOUND` | `google.rpc.ErrorInfo` |
| 要建立的資源已由另一個操作建立 | `ALREADY_EXISTS` | `google.rpc.ErrorInfo` |
| 版本比對不符（樂觀鎖） | `ABORTED` | `google.rpc.ErrorInfo` |
| 未通過身分驗證 | `UNAUTHENTICATED` | 無 |
| 已通過身分驗證，但授權不足 | `PERMISSION_DENIED` | 無 |

+ 錯誤細節 : 同一狀態碼對應多個條件時，應以 `ErrorInfo.reason` 的固定代碼區分，並於契約列出全部代碼。呼叫端依狀態碼與 `reason` 分支，不應解析狀態訊息的文字。
+ 追蹤識別 : 服務回傳的每個錯誤皆應另附 `google.rpc.RequestInfo`，以其 `request_id` 填入 Trace ID（32 個小寫十六進位字元），使呼叫端回報的錯誤可對應至日誌與 Trace。此欄位與請求訊息中作為 Idempotency Key 的 `request_id` 同名但意義不同，契約應註明。由 gRPC 程式庫自行產生的錯誤不附此細節。
+ 理由 : 呼叫端由產生的存根（Stub）呼叫服務，看不到伺服器實作；條件未寫入契約時，只能從失敗結果反推。

轉譯示範：

```protobuf
service OrderService {
  // 取消訂單。
  // 前置條件：訂單存在，且狀態為 PENDING 或 PAID。
  // 後置條件：回傳 OK 時，訂單狀態為 CANCELLED。
  // 失敗時：訂單狀態不變；DEADLINE_EXCEEDED 時結果未知。
  // 截止時間：2 秒（含重試）。
  // 錯誤碼：
  //   INVALID_ARGUMENT     order_id 或 request_id 格式不符（BadRequest）
  //   NOT_FOUND            訂單不存在（reason: ORDER_NOT_FOUND）
  //   FAILED_PRECONDITION  訂單已出貨（reason: ORDER_ALREADY_SHIPPED）
  //                        request_id 已用於不同內容（reason: REQUEST_ID_REUSED）
  //   UNAVAILABLE          服務暫時不可用，或相同 request_id 仍在處理中（reason: REQUEST_IN_PROGRESS）
  //   DEADLINE_EXCEEDED    結果未知，以相同的 request_id 重送
  rpc CancelOrder(CancelOrderRequest) returns (CancelOrderResponse) {
    option idempotency_level = IDEMPOTENT;
  }
}
```

反例：

```protobuf
// 呼叫端不知道何時可取消；失敗時仍收到 OK，須解析 error_message 才能分辨原因。
rpc CancelOrder(CancelOrderRequest) returns (CancelOrderResponse);

message CancelOrderResponse {
  bool success = 1;
  string error_message = 2;
}
```

### SD-3.6 Postel 法則（跨服務 API）

Protobuf 以欄位編號辨識欄位，解析器略過未知的欄位編號。契約應利用此特性維持新舊版本相容：發送端嚴格依契約送出，接收端只對可安全忽略的未知欄位寬容。

+ 發送端嚴格 :
  - 請求與回應應僅填入契約定義的欄位與中繼資料鍵，值應符合契約寫明的型別與限制。
  - 避免以 `map<string, string> extra`、`google.protobuf.Struct` 或說明不明的 `bytes` 欄位傳送契約未定義的內容。
+ 接收端寬容 :
  - 請求或回應含有未知的欄位編號或未知的中繼資料鍵時，應忽略並繼續處理，不應因此回傳 `INVALID_ARGUMENT`。
  - 寬容不含已知欄位的違規，見下方仲裁。
+ 可安全忽略的判定 : 新增欄位時，應確認舊版接收端忽略它之後，結果對發送端仍然正確，並於註解寫明未填時的行為。忽略後會改變操作結果的欄位（例如「只試算、不執行」的 `dry_run`）不屬於可安全忽略，應改以新方法或新版套件提供。
+ 欄位演進 :
  - 相容的變更 : 以新編號新增可安全忽略的欄位、新增方法、新增服務。
  - 不相容的變更 : 變更既有欄位的編號、型別或語意，移除仍有呼叫端依賴的欄位或方法，更改套件、服務或方法的名稱。不相容的變更應以新版套件提供（例如由 `shop.order.v1` 改為 `shop.order.v2`）。
  - 移除欄位時，應以 `reserved` 保留其編號與名稱，不應重新使用。
  - 為既有的列舉欄位新增值、或為既有的 `oneof` 新增分支時，舊版接收端收到的是已知欄位的未定義值，或看似未填的 `oneof`，不屬於未知擴充欄位；除非契約已寫明接收端遇到此情形的處理方式，應視為不相容的變更。
+ 仲裁（AR-1 寬容輸入 ⇄ 快速失敗） : 寬容僅限可安全忽略的未知擴充欄位；除僅供觀測的追蹤上下文外（本指南自訂的例外，見 SD-5.4），已知欄位違反型別、範圍或格式時，必須一律快速失敗，不得做猜測式修正，要求見「輸入驗證」章節。
+ 理由 : 跨服務呼叫的雙方不一定同時升級；欄位編號被重用時，舊版會以舊語意解讀新資料，而解析過程不會出現錯誤。

轉譯示範：

```protobuf
syntax = "proto3";

package shop.order.v1;

message CreateOrderRequest {
  reserved 4;
  reserved "coupon";

  string request_id = 1;
  string customer_id = 2;
  repeated OrderItem items = 3;

  // 新增欄位。未填時不套用優惠；不支援此欄位的版本會忽略它，
  // 呼叫端以回應的 applied_promo_code 確認是否已套用。
  optional string promo_code = 5;
}
```

反例：

```protobuf
message CreateOrderRequest {
  string request_id = 1;
  string customer_id = 2;
  repeated OrderItem items = 3;
  string promo_code = 4;  // 重用已移除欄位 coupon 的編號，舊版以 coupon 的語意解讀
}
```

## 容錯與可觀測性

### SD-5.1 為失敗而設計：超時（API 呼叫的超時）（NON-NEGOTIABLE）

gRPC 的超時以截止時間（Deadline）表達，隨呼叫由用戶端傳至伺服器；呼叫端未設定時，gRPC 不會自行套用期限。

+ 每次 RPC 呼叫皆必須設定截止時間，包含一元、三種串流、健康檢查與內部服務之間的呼叫。
+ 契約必須為每個方法寫明截止時間的數值，不得出現未寫明截止時間的方法。
+ 截止時間必須涵蓋整次呼叫，包含所有重試與退避的等待時間。
+ 串流方法不得以連線需長時間維持為由省略截止時間；契約須寫明到期後如何重新建立串流，例如以上次收到的位置欄位接續。
+ 契約必須列出 `DEADLINE_EXCEEDED`，並寫明其意義為結果未知：伺服器可能已完成操作。寫入型方法到期後的處理依 SD-5.2，以相同的 `request_id` 重送。
+ 隨契約提供 service config 時，每個方法須有對應的 `timeout`；呼叫端另行設定截止時間時，以兩者較短者生效。
+ 仲裁（AR-2 全面容錯 ⇄ 適度設計） : 超時為所有外部呼叫的必備項，不得以適度設計或簡潔性為由省略。

轉譯示範：

```protobuf
// 截止時間：2 秒（含重試）。
// DEADLINE_EXCEEDED：結果未知，以相同的 request_id 重送。
rpc CreateOrder(CreateOrderRequest) returns (CreateOrderResponse);

// 截止時間：10 分鐘。到期後以最後收到的 OrderEvent.cursor
// 填入 WatchOrderRequest.after_cursor，重新建立串流。
rpc WatchOrder(WatchOrderRequest) returns (stream OrderEvent);
```

反例：

```protobuf
// 未寫截止時間；伺服器無回應時，呼叫端持續等待，串流永不結束。
rpc WatchOrder(WatchOrderRequest) returns (stream OrderEvent);
```

### SD-5.1 為失敗而設計：有限重試（API 呼叫的重試）

契約應寫明哪些方法、在哪些狀態碼下可重試，讓各呼叫端採用一致的重試條件，而非自行判斷。

+ 可重試的條件 : 應同時符合「狀態碼代表暫時性錯誤」與「方法具冪等性」；任一不符時不應重試。
+ 冪等性標示 : 每個方法應以 `idempotency_level` 標示。查詢標為 `NO_SIDE_EFFECTS`；符合 SD-5.2 的寫入標為 `IDEMPOTENT`。未標示的方法視為不可重試。
+ 狀態碼的重試判定應依下表寫入契約：

| 狀態碼 | 是否重試 | 說明 |
| --- | --- | --- |
| `UNAVAILABLE` | 可重試 | 暫時無法連線、服務暫時不可用，或相同 `request_id` 仍在處理中（見 SD-5.2），於退避後重試；附有 `RetryInfo` 時，等待時間不應短於 `retry_delay` |
| `RESOURCE_EXHAUSTED` | 僅於附有 `google.rpc.RetryInfo` 時重試 | 因限流而拒絕，等待 `retry_delay` 後再送；無 `RetryInfo` 時視為非暫時性錯誤 |
| `DEADLINE_EXCEEDED` | 不在同一次呼叫內重試 | 截止時間已用盡；另行發起有次數上限的新呼叫，寫入沿用相同的 `request_id` |
| `ABORTED` | 不重送原請求 | 版本已改變，重新讀取後以新的操作送出 |
| `INVALID_ARGUMENT`、`NOT_FOUND`、`ALREADY_EXISTS`、`FAILED_PRECONDITION`、`UNAUTHENTICATED`、`PERMISSION_DENIED` | 不重試 | 非暫時性錯誤，重送相同請求不會成功 |
| `INTERNAL`、`UNKNOWN` | 不重試 | 性質不明，不視為暫時性錯誤；寫入型方法的結果可能未知，處理依 SD-5.2 |

+ 次數與退避 : 重試應有次數上限並搭配指數退避。以 service config 提供時，應設定 `maxAttempts`（含首次呼叫）、`initialBackoff`、`maxBackoff` 與 `backoffMultiplier`，並只將可重試的狀態碼列入 `retryableStatusCodes`。
+ 重試的層級 : 同一呼叫應只由一層負責重試；已採用 service config 重試時，避免應用程式再對相同狀態碼套一層重試，使次數相乘。
+ 串流 : 已收到回應的串流不會由 service config 重試；契約應寫明以位置欄位接續的方式。
+ 仲裁（AR-2 全面容錯 ⇄ 適度設計） : 重試應僅用於暫時性錯誤且具冪等性的操作。

轉譯示範：

```protobuf
// 截止時間：2 秒（含重試）。
rpc GetOrder(GetOrderRequest) returns (GetOrderResponse) {
  option idempotency_level = NO_SIDE_EFFECTS;
}
```

```json
{
  "methodConfig": [
    {
      "name": [{ "service": "shop.order.v1.OrderService", "method": "GetOrder" }],
      "timeout": "2s",
      "retryPolicy": {
        "maxAttempts": 3,
        "initialBackoff": "0.1s",
        "maxBackoff": "1s",
        "backoffMultiplier": 2,
        "retryableStatusCodes": ["UNAVAILABLE"]
      }
    }
  ]
}
```

反例：`"retryableStatusCodes": ["UNAVAILABLE", "INVALID_ARGUMENT", "INTERNAL"]` 套用於沒有 `request_id` 的 `CreateOrder`；驗證失敗的請求被反覆送出，已建立的訂單可能重複建立。

### SD-5.1 為失敗而設計：熔斷與優雅降級（API 呼叫的熔斷與降級）（可選手法）

採用與否可依相依服務的關鍵性與失敗影響範圍決定；採用時，契約盡量讓呼叫端能分辨降級結果與正常結果。

+ 降級 : 非關鍵相依服務失敗時，可回傳 `OK` 與部分結果，並以專用欄位標示缺少的部分。盡量避免只回傳空集合，使呼叫端無法分辨「沒有資料」與「暫時取不到」。
+ 熔斷 : 熔斷開啟而無法提供結果時，可回傳 `UNAVAILABLE`，並以 `google.rpc.RetryInfo` 告知建議的等待時間。
+ 關鍵相依服務失敗、回應的後置條件無法成立時，不屬於降級，依 SD-3.2 回傳錯誤碼。
+ 仲裁（AR-2 全面容錯 ⇄ 適度設計） : 熔斷與降級可依相依服務的關鍵性與失敗影響範圍決定是否採用，不需對所有方法一律套用。

轉譯示範：

```protobuf
message GetProductPageResponse {
  Product product = 1;
  repeated Product recommendations = 2;

  // 本次因降級而未提供的部分；為空時表示內容完整。
  repeated Section degraded_sections = 3;

  enum Section {
    SECTION_UNSPECIFIED = 0;
    SECTION_RECOMMENDATIONS = 1;
  }
}
```

反例：推薦服務失敗時回傳空的 `recommendations`，契約未說明此情形，呼叫端顯示「沒有推薦商品」。

### SD-5.2 冪等性設計（寫入型 API）

HTTP/2 上的 gRPC 呼叫一律使用 POST，呼叫端無法由 HTTP 方法判斷冪等性；冪等性應由契約的欄位與說明表達。

+ 所有寫入型方法皆應為冪等，包含建立、更新、刪除、狀態轉移，以及 Saga 的補償方法與 TCC 的 Confirm、Cancel 方法。
+ 唯一請求 ID : 寫入型方法的請求訊息應包含 `string request_id` 欄位，作為 Idempotency Key。契約應寫明：
  - 由呼叫端為每個邏輯操作產生一次，格式為 UUID；重送時沿用相同的值。
  - 為必填，未填時回傳 `INVALID_ARGUMENT`。
  - 重複收到相同的 `request_id` 與相同內容時，回傳與首次相同的結果，不產生額外的狀態變更，亦不回傳 `ALREADY_EXISTS`。
  - `request_id` 相同但內容不同時，回傳 `FAILED_PRECONDITION`，`reason` 為 `REQUEST_ID_REUSED`。
  - 相同的 `request_id` 與相同內容仍在處理中時，回傳 `UNAVAILABLE`，附 `reason` 為 `REQUEST_IN_PROGRESS` 的 `ErrorInfo` 與 `RetryInfo`；呼叫端等待後以相同的 `request_id` 重送。
  - 識別重複請求的保存期限；期限應長於呼叫端可能重送的時間。
+ 欄位位置 : `request_id` 應置於請求訊息，避免置於中繼資料，使其出現在 `.proto` 並一併接受驗證。
+ 樂觀鎖 : 更新既有資源且需防止並行覆寫時，應另以 `etag` 或版本欄位比對，不符時回傳 `ABORTED`。版本欄位處理並行競爭，不取代 `request_id`：只有版本欄位時，重送已成功的請求會收到 `ABORTED`，與首次結果不同。
+ 用戶端串流與雙向串流 : 每則寫入訊息應各自帶有識別欄位，契約應寫明串流中斷後，如何得知哪些訊息已被處理。
+ 理由 : 截止時間到期或連線中斷時，呼叫端無法得知伺服器是否已完成；冪等的方法可安全重送，不會重複建單或重複扣款，也因此符合 SD-5.1「有限重試」的條件。

轉譯示範：

```protobuf
// 建立訂單。
// 冪等：相同 request_id 於 24 小時內重送時，回傳首次建立的訂單。
// 截止時間：2 秒（含重試）。
// 錯誤碼：
//   INVALID_ARGUMENT     欄位不符限制（BadRequest）
//   FAILED_PRECONDITION  request_id 已用於不同內容（reason: REQUEST_ID_REUSED）
//   UNAVAILABLE          服務暫時不可用，或相同 request_id 仍在處理中（reason: REQUEST_IN_PROGRESS）
//   DEADLINE_EXCEEDED    結果未知，以相同的 request_id 重送
rpc CreateOrder(CreateOrderRequest) returns (CreateOrderResponse) {
  option idempotency_level = IDEMPOTENT;
}

// Saga 補償：退回 charge_id 的款項。重送時回傳同一筆退款，不重複退款。
// 截止時間：5 秒（含重試）。
rpc RefundCharge(RefundChargeRequest) returns (RefundChargeResponse) {
  option idempotency_level = IDEMPOTENT;
}

message RefundChargeRequest {
  string request_id = 1;  // 必填，UUID
  string charge_id = 2;   // 必填，UUID
}
```

反例：`CreateOrderRequest` 沒有請求識別欄位；呼叫端收到 `DEADLINE_EXCEEDED` 後重送，建立兩筆訂單。

### SD-5.4 可觀測性內建（健康檢查端點與追蹤上下文傳遞）

健康檢查與追蹤上下文應於契約設計階段一併定義，並採用既有的標準介面，避免各服務自訂方法或欄位。

+ 健康檢查端點 :
  - 每個 gRPC 伺服器應提供標準服務 `grpc.health.v1.Health`，不應另行自訂 `Ping` 之類的方法。
  - 契約應列出 `HealthCheckRequest.service` 可填入的值：空字串代表整個伺服器，完整服務名稱（例如 `shop.order.v1.OrderService`）代表個別服務。
  - 契約應寫明各服務回報 `SERVING` 與 `NOT_SERVING` 的條件；以 `Check` 查詢未登錄的服務名稱時，狀態碼為 `NOT_FOUND`。
  - 健康檢查的呼叫同樣受 SD-5.1「超時」約束。
+ 追蹤上下文傳遞（Context Propagation） :
  - 契約應列出中繼資料鍵 `traceparent` 與 `tracestate`，格式依 W3C Trace Context，並適用於所有方法。
  - 呼叫端應於每次呼叫帶上 `traceparent`；服務再呼叫其他服務時，應傳遞同一 Trace ID，使各 Span 歸屬於同一個 Trace。
  - Trace ID 與 Span ID 不應定義為請求或回應訊息的欄位；它們描述呼叫本身，不屬於業務資料。
  - 契約必須寫明無效的追蹤上下文不拒絕呼叫，並依 W3C Trace Context 處理。此為本指南自訂的例外，憲章的 CW-5.1 與 AR-1 未收錄：CW-5.1 要求已知欄位格式不符時立即拒絕，本指南改採 W3C Trace Context 的規定予以忽略，因為追蹤上下文僅供觀測，不影響業務結果。此例外不適用於業務資料、身分驗證與授權資訊。
    + `traceparent` 未提供或格式不符 : 整個捨棄，連同 `tracestate` 一併忽略，開始新的 Trace；不得部分修正，不回傳 `INVALID_ARGUMENT`。
    + 僅 `tracestate` 格式不符 : 捨棄 `tracestate`，`traceparent` 照常使用。
  - 串流方法的 `traceparent` 於建立串流時傳遞一次；需個別追蹤串流中的訊息時，契約應另行說明。

轉譯示範：

```text
端點     : /grpc.health.v1.Health/Check
請求     : service = "shop.order.v1.OrderService"
回應     : status = SERVING      可接受請求
           status = NOT_SERVING  啟動中、停止中，或無法處理任何訂單請求
錯誤碼   : NOT_FOUND             服務名稱未登錄
截止時間 : 1 秒

中繼資料（所有方法）
traceparent : 00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01
tracestate  : 選填

traceparent 未提供或格式不符 : 忽略兩者，開始新的 Trace
tracestate 格式不符          : 僅忽略 tracestate
```

反例：在 `CreateOrderRequest` 加入 `string trace_id = 9;`；每個訊息都須重複定義，且通用的檢測程式不會讀取此欄位，呼叫鏈在此中斷。

## 輸入驗證

### CW-5.1、SD-3.2、SD-3.6 不信任外部輸入與快速失敗（外部 API 的輸入）（NON-NEGOTIABLE）

請求訊息跨越信任邊界，經 Protobuf 成功解碼不代表內容合法。契約必須為每個欄位寫出可驗證的限制，並寫明違反時的錯誤。

+ 驗證項目 : 契約必須為每個請求欄位與所用的中繼資料鍵寫明型別、長度、範圍與格式四項；某項對該型別沒有意義時不需列出，但不得以「依實作而定」代替。

| 項目 | 契約須寫明的內容 |
| --- | --- |
| 型別 | 具體的 Protobuf 型別；固定選項使用 `enum`，時間使用 `google.protobuf.Timestamp`；使用 `google.protobuf.Any` 時列出允許的 `type_url` |
| 長度 | `string` 的字元數上限、`bytes` 的位元組數上限、`repeated` 與 `map` 的筆數上限；串流方法另列訊息數上限 |
| 範圍 | 數值的上下限；`enum` 只能為已定義且非 `_UNSPECIFIED` 的值；時間的允許區間 |
| 格式 | `string` 的格式，例如 UUID 或 ISO 4217 幣別代碼；作為請求目的地的 URL 須列出允許的主機，以防範 SSRF |

+ 快速失敗 : 任一已知欄位或契約列出的中繼資料鍵違反限制時，必須立即回傳 `INVALID_ARGUMENT`，不得變更任何狀態，不得回傳 `OK` 或部分結果。身分驗證憑證（例如 `authorization`）不合法時同樣必須立即拒絕，狀態碼依 SD-3.2 的錯誤碼表為 `UNAUTHENTICATED`。僅供觀測的追蹤上下文為本指南自訂的例外，無效時忽略，見 SD-5.4。
+ 明確錯誤 : 錯誤細節須為 `google.rpc.BadRequest`，每筆 `field_violations` 以 `field` 指出欄位路徑（中繼資料則為鍵名）、以 `description` 指出不成立的條件。`description` 不得包含密碼、權杖等機密值。
+ 不做猜測式修正 : 契約不得定義截斷過長字串、將負數改為 0、將未定義的列舉值改為預設值之類的行為。選填欄位未填時採用契約寫明的預設值，不屬於猜測式修正。
+ 線路層的限制 : 欄位的線路型別不符時，解析器可能將其視為未知欄位而略過，接收端看到的是「未填」；必填欄位須能判斷是否已填，做法見 SD-3.2 的欄位存在性。
+ 訊息大小 : 契約須寫明單則訊息的大小上限；超過上限時的狀態碼為 `RESOURCE_EXHAUSTED`，且不附 `RetryInfo`。
+ 串流 : 用戶端串流與雙向串流的每則訊息皆須驗證；任一則違規時，以 `INVALID_ARGUMENT` 結束整個串流。先前訊息是否已生效，須於契約寫明。
+ 回應方向 : 呼叫端收到的回應同為外部 API 的輸入；契約須以相同方式寫明回應欄位的限制，使呼叫端得以驗證。
+ 仲裁（AR-1 寬容輸入 ⇄ 快速失敗） : 未知的欄位編號依 SD-3.6 忽略；除僅供觀測的追蹤上下文外（本指南自訂的例外，見 SD-5.4），已知欄位違規一律快速失敗。
+ 理由 : 避免髒資料污染內部狀態；限制寫於契約，呼叫端送出前即可檢查，失敗時也能對應到欄位。

轉譯示範：

```protobuf
message OrderItem {
  // 必填。UUID。
  string product_id = 1;

  // 必填。1 至 999。
  optional int32 quantity = 2;
}

message CreateOrderRequest {
  string request_id = 1;         // 必填。UUID。
  string customer_id = 2;        // 必填。UUID。
  repeated OrderItem items = 3;  // 必填。1 至 100 筆。
}
```

```text
請求     : items[0].quantity = -1
狀態碼   : INVALID_ARGUMENT
錯誤細節 : google.rpc.BadRequest
  field_violations {
    field: "items[0].quantity"
    description: "必須介於 1 至 999"
  }
```

反例：

```protobuf
message OrderItem {
  string product_id = 1;
  string quantity = 2;  // 以字串傳數量；收到 "3個" 時擷取數字 3 後繼續處理
}
```

### CW-5.1 不信任外部輸入與快速失敗（使用者介面的輸入）（NON-NEGOTIABLE）

瀏覽器無法直接呼叫 gRPC 服務，使用者輸入經 gRPC-Web 代理或中介的後端服務轉為 Protobuf 訊息；轉換只改變傳輸格式，不改變內容是否可信。

+ 介面端已驗證、經代理轉送或來自內部服務，皆不得作為放寬契約限制的理由；同一方法對所有來源須適用相同的限制與錯誤碼。
+ 由使用者自由輸入的 `string` 欄位必須寫明長度上限與允許的格式；內容為純文字時須註明，使顯示端依輸出情境編碼，以防範 XSS。
+ 固定選項的介面控制項（例如下拉選單）對應的欄位須使用 `enum` 或列出允許值，不得假設介面只會送出合法選項。
+ 金額、數量與日期須以結構化型別傳遞，不得將使用者輸入的原始文字交由伺服器猜測格式。
+ 使用者身分不得由請求訊息的欄位宣告，須取自通過身分驗證的憑證；契約須寫明所用的中繼資料鍵，例如 `authorization`。
+ `field_violations` 的 `field` 必須對應契約中的欄位路徑，使介面得以標示對應的輸入框；`description` 供開發者閱讀，介面須顯示在地化文字時，契約須另提供固定代碼。
+ 經 gRPC-Web 提供的方法，契約須註明可由瀏覽器呼叫，且呼叫模式只能為一元或伺服器串流。

轉譯示範：

```protobuf
// 可由瀏覽器經 gRPC-Web 呼叫。
// 截止時間：2 秒（含重試）。
// 使用者身分取自中繼資料 authorization 的 Bearer 權杖。
rpc CreateReview(CreateReviewRequest) returns (CreateReviewResponse) {
  option idempotency_level = IDEMPOTENT;
}

message CreateReviewRequest {
  string request_id = 1;  // 必填。UUID。
  string product_id = 2;  // 必填。UUID。
  int32 rating = 3;       // 必填。1 至 5；未填時讀到 0，不在範圍內。
  string comment = 4;     // 選填。純文字，至多 500 字元；超過時回傳 INVALID_ARGUMENT，不截斷。
}
```

反例：

```protobuf
message CreateReviewRequest {
  string user_id = 1;  // 由介面填入，任何人皆可冒用他人身分
  string rating = 2;   // 註解：「介面已限制為 1 至 5，不另行檢查」
  string comment = 3;  // 未寫長度上限
}
```

## 治理

+ 效力 : 本指南依所列憲章展開。同一事項另有規約時，以規約為準；規約未規範的事項依本指南；本指南未規範的事項依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目不適用「以較細的一層為準」，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離強度為應的條目時，須說明衝突與理由，並於規約中制定規範；標示為可選手法者可自行取捨，無須說明。
+ 修訂程序 : 修訂須說明變更的條目與理由，經確認後更新版本號與最後修訂日期，並重新檢視依本指南展開的規約與 API 契約。所列憲章修訂時，須重新核對本指南。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 新增或修改 gRPC API 的契約文件時，須逐條核對本指南；`NON-NEGOTIABLE` 條目未符合時，不得通過審查。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄「契約」「容錯與可觀測性」「輸入驗證」三個章節，並納入 AR-1、AR-2 仲裁規則。

**Version**: 1.0.0 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
