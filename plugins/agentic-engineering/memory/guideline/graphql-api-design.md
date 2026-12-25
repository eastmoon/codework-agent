# GraphQL API 設計指南

+ 依據 : 介面、契約與抽象設計原理憲章, 容錯、可演進性與簡潔性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 網路通訊與資訊安全原理知識, 分散式系統與微服務架構原理知識, 軟體工程、測試與可觀測性原理知識

## 範疇

本指南規範 GraphQL API 契約文件的寫法。契約文件由下列兩部分組成，兩者合稱「契約」：

+ SDL : 型別、欄位、引數、輸入型別、自訂純量、列舉，以及寫於描述字串（`"""`）的條件。
+ 傳輸說明 : SDL 無法表達的內容，包含端點、標頭、媒體類型、錯誤碼、超時與重試數值、健康檢查端點。

本指南不規定伺服器內部的處理方式。文中的數值皆為示範，實際數值由規約或契約決定。示範片段僅呈現該條目的重點，未列出的超時、輸入限制與錯誤碼不代表契約可以省略。

本指南使用的端點如下：

| 端點 | 協定 | 用途 |
| --- | --- | --- |
| `POST /graphql` | HTTPS | Query 與 Mutation；請求為 `application/json`，回應為 `application/graphql-response+json` |
| `/graphql` | `wss://`（WebSocket，子協定 `graphql-transport-ws`） | Subscription；契約未提供 Subscription 時不列出 |
| `GET /health/live`、`GET /health/ready` | HTTPS | 健康檢查，見 SD-5.4 |

## 契約

### SD-3.2 契約式設計（API 的邊界驗證）

+ 強度 : 應
+ 要求 :
  - 每個根欄位（`Query`、`Mutation`、`Subscription` 的欄位）應於 SDL 描述寫明前置條件、後置條件與可能回傳的錯誤碼；輸出型別應於描述寫明其不變量。
  - 前置條件能以型別表達者，應以型別表達：必填用 `!`、固定選項用 `enum`、格式用自訂純量並以 `@specifiedBy` 指向格式規格。SDL 無法表達的長度、範圍與跨欄位條件，應寫於該欄位的描述。
  - 前置條件應包含呼叫所需的授權範圍（OAuth 2.0 的 scope）。
  - 後置條件應寫明回傳時變更是否已完成。操作屬分散式交易且採最終一致性（如 Saga）時，應回傳可辨識進行中、完成與已補償的狀態欄位，並指出查詢最終結果的 Query 欄位。
  - 違反契約時應回報 `errors[]`，並於 `extensions.code` 提供穩定的錯誤碼；`message` 僅供閱讀，契約應說明呼叫端不以其內容判斷分支。
  - 輸出欄位標為非空（`!`）應視為後置條件的承諾：該欄位發生錯誤時，`null` 會向上傳播至最近的可為空欄位。無法保證有值的欄位不應標為 `!`。
+ 邊界的拒絕行為與 CW-5.1 為同一事項，合併寫於「輸入驗證」章節。

轉譯示範：

```graphql
"UUID，格式依 RFC 9562。"
scalar UUID @specifiedBy(url: "https://www.rfc-editor.org/rfc/rfc9562")

type Mutation {
  """
  建立訂單。
  前置條件: 具備 scope `orders:write`；productId 皆存在。
  後置條件: 回傳時訂單已建立，status 為 PENDING；庫存預留採最終一致性，
           最終狀態以 Query.order 查詢。
  錯誤碼: INPUT_VALIDATION_FAILED, UNAUTHENTICATED, FORBIDDEN, PRODUCT_NOT_FOUND,
         IDEMPOTENCY_KEY_REUSED, IDEMPOTENCY_KEY_IN_PROGRESS, RATE_LIMITED,
         TIMEOUT, SERVICE_UNAVAILABLE, INTERNAL_ERROR
  超時: 呼叫端 5000 毫秒；伺服器處理上限 4000 毫秒。
  """
  createOrder(input: CreateOrderInput!): CreateOrderPayload
}

input CreateOrderInput {
  "同一邏輯操作的唯一請求 ID，重試時沿用。"
  idempotencyKey: UUID!
  "項目數 1 至 100。"
  items: [OrderItemInput!]!
  "選填，長度 0 至 200 個字元。"
  note: String
}

input OrderItemInput {
  "長度 1 至 64 個字元，僅含英文字母、數字與連字號。"
  productId: ID!
  "範圍 1 至 999。"
  quantity: Int!
}

type CreateOrderPayload {
  order: Order!
}

"不變量: items 至少一項。"
type Order {
  id: ID!
  status: OrderStatus!
  items: [OrderItem!]!
  "由推薦服務提供；該服務無法使用時為 null，並附 DEPENDENCY_UNAVAILABLE 錯誤。"
  recommendations: [Product!]
}

type OrderItem {
  productId: ID!
  quantity: Int!
}

type Product {
  id: ID!
  name: String!
}

enum OrderStatus {
  "庫存預留進行中。"
  PENDING
  "已完成。"
  CONFIRMED
  "預留失敗，已執行補償交易。"
  CANCELLED
}

type Query {
  """
  查詢訂單；查無資料時回傳 null，不附錯誤。
  前置條件: 具備 scope `orders:read`。
  後置條件: 不改變系統狀態。
  錯誤碼: INPUT_VALIDATION_FAILED, UNAUTHENTICATED, FORBIDDEN, RATE_LIMITED,
         TIMEOUT, SERVICE_UNAVAILABLE, INTERNAL_ERROR,
         DEPENDENCY_UNAVAILABLE（僅 recommendations）
  超時: 呼叫端 2000 毫秒；伺服器處理上限 1500 毫秒。
  """
  order(
    "長度 1 至 64 個字元，僅含英文字母、數字與連字號。"
    id: ID!
  ): Order
}
```

反例：`createOrder(data: String!): Boolean`，輸入以 JSON 字串傳遞，條件與錯誤碼皆未寫於契約，呼叫端須閱讀實作才能得知。

契約應列出錯誤碼表；共通錯誤碼如下，領域錯誤碼（如 `PRODUCT_NOT_FOUND`）由各契約補充：

| `extensions.code` | 意義 | HTTP 狀態碼 | `retryable` |
| --- | --- | --- | --- |
| `GRAPHQL_PARSE_FAILED` | 文件語法錯誤 | 400 | `false` |
| `GRAPHQL_VALIDATION_FAILED` | 文件不符合 SDL，包含未定義的欄位或引數 | 400 | `false` |
| `INPUT_VALIDATION_FAILED` | 輸入值違反型別、長度、範圍或格式 | 執行前發現為 400，執行中發現為 200 | `false` |
| `QUERY_LIMIT_EXCEEDED` | 文件超過長度、深度或複雜度上限 | 400 | `false` |
| `UNAUTHENTICATED` | 身分驗證失敗 | 整個請求被拒為 401，單一欄位為 200 | `false` |
| `FORBIDDEN` | 授權不足 | 整個請求被拒為 403，單一欄位為 200 | `false` |
| `IDEMPOTENCY_KEY_REUSED` | 相同的鍵搭配不同的輸入 | 200 | `false` |
| `IDEMPOTENCY_KEY_IN_PROGRESS` | 相同的鍵仍在處理中 | 200 | `true` |
| `RATE_LIMITED` | 超過限流配額 | 429 | `true` |
| `TIMEOUT` | 超過伺服器處理上限 | 200 | `true` |
| `DEPENDENCY_UNAVAILABLE` | 欄位的相依服務逾時、失敗或熔斷中 | 200 | `true` |
| `DEPENDENCY_INVALID_RESPONSE` | 外部 API 的回應不符合其契約 | 200 | `false` |
| `SERVICE_UNAVAILABLE` | 服務暫時無法處理整個請求 | 503 | `true` |
| `INTERNAL_ERROR` | 未分類的內部錯誤 | 執行前發生為 500，執行中發生為 200 | `false` |

執行開始後，部分欄位失敗時 HTTP 狀態碼仍為 200，回應同時含 `data` 與 `errors`；契約應說明呼叫端以 `errors[].extensions.code` 判斷結果，不以 HTTP 狀態碼 200 視為成功。

### SD-3.6 Postel 法則（跨服務 API）

+ 強度 : 應
+ 發送端嚴格 :
  - 回應應僅含 SDL 定義的型別與列舉值；`extensions` 僅含契約列出的鍵。
  - 呼叫端送出的文件與變數應符合已發布的 SDL。
+ 接收端寬容 :
  - 請求與回應的 `extensions` 內未定義的鍵、未定義的 HTTP 標頭，屬於可安全忽略的未知擴充欄位，應忽略並繼續處理。
  - 輸入型別的未定義欄位與未定義的引數不適用上述寬容：GraphQL 規格將其定義為驗證錯誤，契約應列為 `GRAPHQL_VALIDATION_FAILED` 或 `INPUT_VALIDATION_FAILED`。版本不同步時的相容性改由下列演進規則維持。
+ 演進規則 :
  - 新增輸入欄位或引數時，應為可空或帶有預設值，並先於接收端的 SDL 發布，呼叫端才開始送出。
  - 新增輸出欄位為相容變更；GraphQL 只回傳被選取的欄位，既有呼叫端不受影響。
  - 移除或改名時，應先新增替代欄位並將舊欄位標示 `@deprecated(reason:)`，`reason` 寫明替代欄位與移除時間；移除前維持原有行為。
  - 變更欄位型別、將輸出欄位由非空改為可空、將輸入欄位由可空改為必填，應視為不相容變更，改以新欄位提供。
  - 對既有輸出列舉新增值、對既有 `union` 或 `interface` 新增成員型別，應視為不相容變更：既有呼叫端收到的是已知欄位的未知值，依 AR-1 不屬於寬容範圍。
+ 衝突 : AR-1，見「輸入驗證」章節。

轉譯示範：訂單新增促銷碼。

```graphql
input CreateOrderInput {
  idempotencyKey: UUID!
  items: [OrderItemInput!]!
  note: String
  "選填，長度 1 至 32 個字元。自契約 1.1.0 起提供。"
  promoCode: String
}

type Order {
  id: ID!
  total: Int @deprecated(reason: "改用 totalAmount；2027-06-30 後移除。")
  totalAmount: Money!
}
```

舊版呼叫端不送 `promoCode` 仍可建單；新版呼叫端在接收端發布 1.1.0 之後才送出。

反例：新增 `promoCode: String!`，既有呼叫端的請求全部驗證失敗；或呼叫端先於接收端送出 `promoCode`，並預期接收端會忽略。

## 容錯與可觀測性

### SD-5.1 超時（API 呼叫的超時）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 契約必須為每個 Query 與 Mutation 根欄位寫明呼叫端超時與伺服器處理上限；不得留空、標為無限制，或以適度設計、簡潔性為由省略（AR-2）。
  - 呼叫端超時必須大於伺服器處理上限，使呼叫端能在超時前收到 `TIMEOUT` 錯誤。
  - 同一請求含多個根欄位時，契約必須說明適用的超時。Query 以其中最大值為準；Mutation 根欄位依序執行，以各值總和為準。
  - Subscription 為長時間連線，必須改為寫明三項超時：連線確認（`connection_init` 至 `connection_ack`）、訂閱建立，以及保活（Ping/Pong）未回應的時限。
  - 伺服器超過處理上限時，契約必須以 `TIMEOUT` 回報。單一欄位的相依服務逾時依「熔斷與優雅降級」回報。
+ Mutation 超時代表結果未知，不代表未執行；契約必須說明呼叫端以相同的 `idempotencyKey` 重試，或以 Query 查詢結果。

轉譯示範：根欄位的數值寫於 SDL 描述（見 SD-3.2 的 `超時:` 行），Subscription 的數值寫於傳輸說明。

| 項目 | 數值 | 逾時結果 |
| --- | --- | --- |
| 連線確認 | 3000 毫秒 | 關閉連線 |
| 訂閱建立 | 3000 毫秒 | 該訂閱收到 `TIMEOUT` |
| 保活未回應 | 10000 毫秒 | 關閉連線，依重試規則重新連線 |

```json
{
  "data": { "createOrder": null },
  "errors": [{
    "message": "處理逾時，結果未知。",
    "path": ["createOrder"],
    "extensions": { "code": "TIMEOUT", "retryable": true, "traceId": "4bf92f3577b34da6a3ce929d0e0e4736" }
  }]
}
```

反例：契約只寫「視查詢內容而定」，呼叫端沒有可設定的超時數值。

### SD-5.1 有限重試（API 呼叫的重試）

+ 強度 : 應
+ 要求 :
  - 每個錯誤應提供 `extensions.retryable: Boolean`，僅暫時性錯誤為 `true`；GraphQL 的執行錯誤多以 HTTP 200 回傳，呼叫端無法只憑狀態碼判斷。
  - 重試應僅用於同時符合「暫時性錯誤」與「具冪等性」的呼叫：Query 可重試；Mutation 僅於沿用相同 `idempotencyKey` 與相同輸入時重試（見 SD-5.2）。
  - 契約應寫明最大重試次數、指數退避的起始值與上限，並要求加入抖動（Jitter）。
  - 伺服器得知可重試的時間時，應提供 `extensions.retryAfterMs: Int`（毫秒）；呼叫端的等待時間不應短於此值。
  - 未收到 GraphQL 回應的連線失敗、逾時與 HTTP 502、503、504，視為暫時性錯誤，適用相同條件。
  - 部分欄位失敗時，Query 應只重新查詢失敗的欄位。
  - Subscription 斷線後的重新連線應適用相同的次數上限與退避；契約應說明斷線期間的事件是否補送，不補送時指出用以取得目前狀態的 Query 欄位。
+ 仲裁 : 依 AR-2，重試僅用於暫時性錯誤且具冪等性的操作。

轉譯示範：

```json
{
  "errors": [{
    "message": "超過限流配額。",
    "extensions": { "code": "RATE_LIMITED", "retryable": true, "retryAfterMs": 1500 }
  }]
}
```

傳輸說明：「最多重試 3 次；等待時間為 200 毫秒 × 2^n，上限 5000 毫秒，採完全抖動；提供 `retryAfterMs` 時取兩者較大值。」

反例：呼叫端對 `INPUT_VALIDATION_FAILED` 反覆重試，或每次重試 `createOrder` 時產生新的 `idempotencyKey`。

### SD-5.1 熔斷與優雅降級（API 呼叫的熔斷與降級）（可選手法）

+ 強度 : 建議
+ 要求 :
  - 可依相依服務的關鍵性與失敗影響範圍，決定欄位是否支援降級（AR-2）；不需對所有欄位套用。
  - 由非關鍵相依服務提供的欄位可宣告為可空，使失敗停在該欄位，其餘 `data` 照常回傳。
  - 採用時，降級的欄位可回傳 `null` 並附 `DEPENDENCY_UNAVAILABLE` 錯誤與 `path`，使呼叫端能區分「沒有資料」與「降級」；盡量不以空清單代替。
  - 關鍵相依服務熔斷時，可讓對應的根欄位回報 `DEPENDENCY_UNAVAILABLE`，並以 `retryAfterMs` 表示冷卻時間。

轉譯示範：推薦服務熔斷時，訂單仍可查詢。

```json
{
  "data": { "order": { "id": "o-1", "status": "CONFIRMED", "recommendations": null } },
  "errors": [{
    "message": "推薦服務暫時無法使用。",
    "path": ["order", "recommendations"],
    "extensions": { "code": "DEPENDENCY_UNAVAILABLE", "retryable": true, "retryAfterMs": 30000 }
  }]
}
```

反例：`recommendations: [Product!]!`，推薦服務失敗時 `null` 向上傳播，使整個 `order` 成為 `null`。

### SD-5.2 冪等性設計（寫入型 API）

+ 強度 : 應
+ 要求 :
  - 所有 Mutation 根欄位應為冪等：同一請求重複處理時，結果與處理一次相同。
  - 每個 Mutation 的輸入型別應含必填的 `idempotencyKey: UUID!`。鍵放在輸入型別而非 `Idempotency-Key` 標頭，因為一個 GraphQL 請求可含多個 Mutation 根欄位，標頭無法個別對應。
  - 契約應寫明鍵的規則：
    + 作用範圍 : 同一呼叫端身分與同一 Mutation 根欄位。
    + 保存期限 : 長於呼叫端重試的總時限。
    + 相同鍵、相同輸入 : 回傳首次處理的結果，選取的欄位可不同。
    + 相同鍵、不同輸入 : 回報 `IDEMPOTENCY_KEY_REUSED`，不執行變更。
    + 相同鍵、仍在處理中 : 回報 `IDEMPOTENCY_KEY_IN_PROGRESS`。
    + 輸入驗證失敗，或暫時性錯誤且未執行變更 : 不佔用該鍵，後續請求重新處理。
  - 更新既有資料且需避免覆寫他人變更時，應另以 `expectedVersion: Int!` 表達樂觀鎖，版本不符時回報領域錯誤碼（如 `VERSION_CONFLICT`）。版本比對不取代 `idempotencyKey`：僅有版本比對時，重試會得到版本衝突，與首次結果不同。
  - 契約應說明同一請求的多個 Mutation 根欄位各自成功或失敗，後者失敗不回復前者。

轉譯示範：

```graphql
mutation Create($input: CreateOrderInput!) {
  createOrder(input: $input) { order { id status } }
}
```

```json
{ "input": {
  "idempotencyKey": "0b7f6c1e-5a0e-4c39-9f51-3a1d7f0c2b11",
  "items": [{ "productId": "p-1", "quantity": 2 }]
} }
```

第一次呼叫逾時後以相同變數重送，兩次皆得到 `order.id` 為 `o-1`，只存在一筆訂單。

反例：`addStock(productId: ID!, delta: Int!)` 沒有請求識別，重試時庫存重複增加。

### SD-5.4 可觀測性內建（健康檢查端點與追蹤上下文傳遞）

+ 強度 : 應

#### 健康檢查端點

+ 契約應於設計階段列出下列端點。端點獨立於 GraphQL schema，因為 GraphQL 執行錯誤仍可回傳 HTTP 200，探測端無法以狀態碼判斷。

| 端點 | 意義 | 正常 | 異常 |
| --- | --- | --- | --- |
| `GET /health/live` | 服務行程可回應 | 200 `{"status":"pass"}` | 503 `{"status":"fail"}` |
| `GET /health/ready` | 可接受 `/graphql` 請求 | 200 `{"status":"pass"}` | 503 `{"status":"fail"}` |

+ 回應內容應僅含 `status: "pass" | "fail"`，不列出相依服務名稱、位址或版本。
+ 非關鍵相依服務降級時，`/health/ready` 應維持 `pass`，該狀態由欄位的 `DEPENDENCY_UNAVAILABLE` 表達。

反例：以 `query { health }` 作為唯一的健康檢查，schema 載入失敗時探測端只得到驗證錯誤。

#### 追蹤上下文傳遞

+ 契約應採 W3C Trace Context，並列出攜帶位置：

| 情境 | 攜帶位置 |
| --- | --- |
| Query、Mutation | HTTP 標頭 `traceparent`（選填）、`tracestate`（選填） |
| Subscription | `subscribe` 訊息的 `payload.extensions.traceparent`、`payload.extensions.tracestate`（皆選填）；一條連線承載多個訂閱，連線層的標頭無法個別對應 |

+ 契約必須寫明無效的追蹤上下文不拒絕請求或訂閱，並依 W3C Trace Context 處理。此為本指南自訂的例外，憲章的 CW-5.1 與 AR-1 未收錄：CW-5.1 要求已知欄位格式不符時立即拒絕，本指南改採 W3C Trace Context 的規定予以忽略，因為追蹤上下文僅供觀測，不影響業務結果。此例外不適用於業務資料、身分驗證與授權資訊。
  - `traceparent` 未提供或格式不符 : 整個捨棄，連同 `tracestate` 一併忽略，由伺服器建立新的 Trace；不得部分修正，不回報錯誤。
  - 僅 `tracestate` 格式不符 : 捨棄 `tracestate`，`traceparent` 照常使用。
+ `tracestate` 中格式正確但不認得的供應者項目屬於未知擴充內容，應忽略其意義。
+ 每個錯誤應提供 `extensions.traceId: String`（32 個小寫十六進位字元），使呼叫端回報的錯誤可對應至日誌與 Trace。

轉譯示範：

```http
POST /graphql HTTP/1.1
Content-Type: application/json
Accept: application/graphql-response+json
traceparent: 00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01
```

反例：在各 Mutation 的輸入型別加入 `traceId: String`，追蹤資訊混入業務契約，且缺少親代 Span ID 與取樣旗標。

## 輸入驗證

### CW-5.1 不信任外部輸入與快速失敗（外部 API 的輸入）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 合併條目 : CW-5.1、SD-3.2（邊界的快速失敗驗證）、SD-3.6（已知欄位違規的處理），依強度較高的 CW-5.1。
+ 要求 :
  - 契約必須為每個引數、輸入欄位與已定義的標頭寫明型別、長度、範圍與格式；不適用的項目（如布林值的長度）無須寫出。GraphQL 的型別檢查只涵蓋型別、必填與列舉值，不得以通過 SDL 驗證視為完成四項驗證。
  - 清單輸入必須寫明項目數上下限；分頁引數（如 `first`）必須寫明範圍，超過時回報錯誤，不得自行截為上限。
  - 查詢文件本身也是輸入：契約必須寫明文件長度、深度與複雜度的上限，以及複雜度的計算方式；超過時回報 `QUERY_LIMIT_EXCEEDED`，不執行任何欄位。
  - 輸入違規時，該根欄位不得執行，並必須回報 `INPUT_VALIDATION_FAILED`；`extensions.violations` 逐項列出 `field`（輸入路徑）、`rule`（`TYPE`、`LENGTH`、`RANGE`、`FORMAT`）與 `condition`（應符合的條件）。
  - 自訂純量必須只接受 `@specifiedBy` 所指的格式，不得嘗試解析其他格式。不得以 `String` 或泛用的 `JSON` 純量承載結構已知的輸入。
  - SDL 宣告的預設值只適用於未提供的欄位；已提供但違規的值不得以預設值取代。
  - 其他外部 API 的回應經本 API 對外提供時，同屬外部輸入：回應不符合其契約時，對應欄位必須回報 `DEPENDENCY_INVALID_RESPONSE`，不得回傳修正後的值。
+ 仲裁（AR-1） : 寬容僅限可安全忽略的未知擴充欄位，其範圍見 SD-3.6；除僅供觀測的追蹤上下文外（本指南自訂的例外，無效時忽略，見 SD-5.4），已知欄位違反型別、範圍或格式時，一律快速失敗，不得做猜測式修正。

轉譯示範：

```graphql
type Query {
  """
  依建立時間由新到舊列出訂單。
  前置條件: 具備 scope `orders:read`。
  後置條件: 不改變系統狀態。
  錯誤碼: INPUT_VALIDATION_FAILED, UNAUTHENTICATED, FORBIDDEN, RATE_LIMITED,
         TIMEOUT, SERVICE_UNAVAILABLE, INTERNAL_ERROR
  超時: 呼叫端 2000 毫秒；伺服器處理上限 1500 毫秒。
  """
  orders(
    "範圍 1 至 100。"
    first: Int! = 20
    "前一頁回傳的游標，長度 1 至 256 個字元，僅含英文字母、數字、連字號與底線。"
    after: String
  ): OrderConnection!
}
```

`quantity` 為 `-1` 時：

```json
{
  "data": { "createOrder": null },
  "errors": [{
    "message": "輸入不符合契約。",
    "path": ["createOrder"],
    "extensions": {
      "code": "INPUT_VALIDATION_FAILED",
      "retryable": false,
      "traceId": "4bf92f3577b34da6a3ce929d0e0e4736",
      "violations": [
        { "field": "input.items.0.quantity", "rule": "RANGE", "condition": "1..999" }
      ]
    }
  }]
}
```

反例：`quantity: "3個"` 被擷取為 3；`first: 5000` 被截為 100 並正常回傳。

### CW-5.1 不信任外部輸入與快速失敗（使用者介面的輸入）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 來自使用者介面的 Mutation 與 Query 必須適用與外部 API 相同的契約與驗證；不得以介面已檢查為由，在契約中省略條件或提供略過驗證的引數（如 `skipValidation`）。
  - 契約必須讓介面取得可對應至表單的錯誤：`violations[].field` 使用與輸入型別相同的欄位名稱與清單索引，同一驗證階段的多項違規一次列出。變數轉型（型別、自訂純量格式）早於欄位執行（長度、範圍），兩個階段的違規可能分次回報，契約必須說明此順序。
  - 使用者輸入的文字欄位必須寫明長度的計算單位（如 Unicode 字元）、是否允許空字串，以及是否允許換行。
  - 固定選項必須以 `enum` 宣告，不得以 `String` 接收介面的顯示文字。
  - 日期、時間與金額必須以自訂純量或輸入型別表達明確格式，不得接受依介面語系而異的格式。
  - 使用者未填與清空為不同意義時，必須於描述寫明省略欄位與傳入 `null` 各自的結果。

轉譯示範：

```graphql
"日期，格式 YYYY-MM-DD，依 RFC 3339 的 full-date。"
scalar Date @specifiedBy(url: "https://www.rfc-editor.org/rfc/rfc3339")

input UpdateProfileInput {
  idempotencyKey: UUID!
  "長度 1 至 50 個 Unicode 字元，不允許換行。省略: 不變更；null: 違規。"
  displayName: String
  "範圍 1900-01-01 至當日。省略: 不變更；null: 清除。"
  birthday: Date
  "省略: 不變更；null: 違規。"
  contactMethod: ContactMethod
}

enum ContactMethod {
  EMAIL
  PHONE
}
```

介面送出 `birthday: "12/25/1990"` 時，請求於變數轉型階段被拒，`violations` 為 `[{ "field": "input.birthday", "rule": "FORMAT", "condition": "YYYY-MM-DD" }]`，介面據此標示生日欄位；資料不變更。

反例：`birthday: String`，伺服器依序嘗試多種日期格式後儲存；或只回傳 `message: "輸入錯誤"`，介面無法指出欄位。

## 治理

+ 效力 : 本指南依所列憲章展開；同一事項另有規約規範時，以規約為準；本指南未規範的事項依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目，規約與契約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離強度為應的條目時，須於規約設計時說明衝突與理由，並於規約中制定規範；標示為可選手法者可自行取捨，無須說明。
+ 修訂 : 修訂本指南視同設計規則變更，須重新確認依本指南展開的規約與契約；所列憲章修訂時，須重新生成本指南。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 審查契約時，逐一核對下列項目：
  - 每個根欄位皆寫明前置條件、後置條件、錯誤碼與超時。
  - 每個 Mutation 皆含 `idempotencyKey`。
  - 每個輸入皆寫明適用的型別、長度、範圍與格式。
  - 與前一版 SDL 比對，不相容變更依 SD-3.6 處理。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄 SD-3.2、SD-3.6、SD-5.1、SD-5.2、SD-5.4 與 CW-5.1 的 GraphQL 實行方式，納入 AR-1、AR-2。

**Version**: 1.0.0 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
