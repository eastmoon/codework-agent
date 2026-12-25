# RESTful API 設計指南

+ 依據 : 介面、契約與抽象設計原理憲章, 容錯、可演進性與簡潔性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 網路通訊與資訊安全原理知識, 分散式系統與微服務架構原理知識, 軟體工程、測試與可觀測性原理知識

## 範疇

+ 作用對象 : RESTful API 的契約文件，即端點、欄位、型別、標頭、狀態碼與錯誤碼的定義；伺服器內部的處理方式不在本指南範圍內。
+ 面向 : 條目名稱後的括號標示該條目面向的對象，條目僅規範該面向；憲章的其他面向由其他文件承接，或仍由憲章規範。
+ 示範 : 契約片段以 OpenAPI 的 YAML 寫法表示，僅用於說明條目如何轉譯；契約文件採用的格式與示範中的數值由規約決定。片段僅呈現該條目的重點，未列出的超時、輸入限制與錯誤碼不代表契約可以省略。`x-` 開頭者為示範用的擴充欄位。

## 契約

### SD-3.2 契約式設計（API 的邊界驗證）

+ 強度 : 應
+ 要求 :
  - 每個端點（HTTP 方法與路徑的組合）應於契約寫明前置條件、後置條件與不變量，呼叫端只讀契約即可得知，不需閱讀實作。
  - 前置條件不成立時的拒絕方式，與 CW-5.1 為同一事項，依「輸入驗證」章節的 CW-5.1（外部 API 的輸入）。
+ 實行方式 :

| 契約要素 | 在 RESTful 契約中的寫法 |
| --- | --- |
| 前置條件（輸入本身） | path、query、header、cookie 參數與請求主體的約束，寫法依「輸入驗證」章節 |
| 前置條件（資源狀態） | 逐項列出條件，各對應一個狀態碼與錯誤碼：資源不存在為 `404`，資源狀態不允許該操作為 `409` |
| 後置條件 | 成功的狀態碼、回應標頭與回應結構，並說明操作完成後的資源狀態 |
| 不變量 | 寫於資源的結構定義，說明欄位之間恆成立的關係；由伺服器計算的欄位標示為唯讀 |

+ 理由 : 前置條件寫為端點的約束與錯誤碼後，無效的請求在系統邊界即可辨識，不會使無效狀態在系統內部擴散。
+ 轉譯示範 : 取消訂單。原則「明確定義前置條件、後置條件與不變量」轉譯為下列契約。

```yaml
paths:
  /orders/{orderId}/cancellation:
    put:
      summary: 取消訂單
      x-client-timeout-ms: 3000
      description: |
        前置條件：訂單存在；訂單狀態為 PENDING 或 PAID，或已為 CANCELLED（重複請求）。
        後置條件：訂單狀態為 CANCELLED；totalAmount 不變。
      responses:
        "200": { description: 訂單狀態為 CANCELLED，回傳 Order }
        "400": { description: 輸入驗證失敗，錯誤碼 VALIDATION_FAILED }
        "404": { description: 訂單不存在，錯誤碼 ORDER_NOT_FOUND }
        "409": { description: 訂單已出貨，錯誤碼 ORDER_NOT_CANCELLABLE }
components:
  schemas:
    Order:
      description: 不變量：totalAmount 等於各 items 的 unitPrice × quantity 總和。
      properties:
        totalAmount: { type: integer, minimum: 0, readOnly: true }
```

+ 反例 : 契約只寫「取消訂單，失敗時回傳錯誤」；呼叫端無法得知已出貨的訂單是否可取消，也無法依錯誤碼分支處理。

### SD-3.6 Postel 法則（跨服務 API）

+ 強度 : 應
+ 要求 :
  - 發送端應嚴格：請求與回應僅送出契約定義的欄位，且符合定義的型別與格式。
  - 接收端應寬容：遇到可安全忽略的未知擴充欄位時，忽略該欄位並繼續處理，不應因此拒絕整筆輸入。
  - 寬容的範圍依 AR-1，見原則取捨。
+ 實行方式 :
  - 回應結構應列出所有會送出的欄位，並標明必填、型別、格式與是否可為 `null`；契約未列出的欄位不應出現於回應。
  - 請求與回應的結構應註明「未知欄位忽略」，不應以 `additionalProperties: false` 拒絕未知欄位。
  - 發送端新增欄位時，該欄位應為選填，且接收端忽略後既有欄位的語意不變；忽略後會改變處理結果的欄位不屬於可安全忽略，應以不相容變更處理。
  - 移除欄位、更改型別或格式、將選填改為必填，以及擴充已知列舉欄位的值，皆會使既有接收端遇到已知欄位違反契約，應以不相容變更處理。
  - 不相容變更的版本標示方式由規約決定。
+ 理由 : 跨服務的雙方版本不一定同步；發送端嚴格，接收端不需處理契約外的格式；接收端忽略未知擴充欄位，新增欄位不會破壞既有接收端。
+ 轉譯示範 : 原則「寬容僅限未知擴充欄位」轉譯為下列契約與判定。

```yaml
CreateOrderRequest:
  type: object
  description: 未知欄位忽略。
  required: [sku, quantity]
  properties:
    sku: { type: string, minLength: 1, maxLength: 32, pattern: "^[A-Z0-9-]+$" }
    quantity: { type: integer, minimum: 1, maximum: 999 }
```

| 請求主體 | 判定 |
| --- | --- |
| `{"sku":"A-1","quantity":3,"campaignTag":"x"}` | `campaignTag` 為未知擴充欄位，忽略後依既有欄位處理 |
| `{"sku":"A-1","quantity":"3個"}` | `quantity` 為已知欄位且型別不符，依 CW-5.1 拒絕 |

+ 反例 : 回應多送出契約未記載的 `internalFlag`，呼叫端開始依賴後，該欄位無法移除。

## 容錯與可觀測性

### SD-5.1 為失敗而設計：超時（API 呼叫的超時）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 每個 API 呼叫必須設定超時；契約必須為每個端點載明呼叫端的超時值，不得留空或寫為「無限制」。
  - 不得以適度設計或簡潔性為由省略超時（AR-2，見原則取捨）。
+ 實行方式 :
  - 超時值必須附單位，並說明計時範圍；計時範圍為自建立連線（含 TCP 與 TLS 握手）至收完回應的總時限。
  - 契約必須區分兩種超時：呼叫端自行判定的超時沒有 HTTP 回應；伺服器等待其相依服務逾時，則以 `504` 與錯誤碼表示。
  - 寫入型端點的契約必須說明：呼叫端超時不代表操作未執行，後續處理依 SD-5.2 的冪等方式重送或查詢資源狀態。
  - 本系統呼叫外部 API 時，記載該外部 API 的契約文件亦必須逐端點載明超時值。
+ 理由 : 網路必然會延遲或中斷；契約未載明超時，呼叫端可能持續等待而無法結束。
+ 轉譯示範 : 原則「所有外部呼叫皆必須設定超時」轉譯為下列契約。

```yaml
paths:
  /orders/{orderId}:
    get:
      x-client-timeout-ms: 3000   # 自建立連線至收完回應的總時限
      responses:
        "504": { description: 相依服務逾時，錯誤碼 UPSTREAM_TIMEOUT }
```

+ 反例 : 契約只寫「回應可能較慢，請耐心等候」，未載明超時值。

### SD-5.1 為失敗而設計：有限重試（API 呼叫的重試）

+ 強度 : 應
+ 要求 :
  - 重試僅應用於同時符合「暫時性錯誤」與「操作具冪等性」的 API 呼叫；其餘情況不應重試。
  - 重試應有次數上限並搭配退避。
  - 重試的取捨依 AR-2，見原則取捨。
+ 實行方式 :
  - 契約應為每個錯誤碼標明是否可重試，錯誤回應以布林欄位 `retryable` 表示；`retryable` 只表示錯誤是否為暫時性，呼叫端仍應確認操作具冪等性。
  - 錯誤性質依下表標示：

| 情況 | 錯誤性質 | `retryable` |
| --- | --- | --- |
| 連線失敗或呼叫端超時 | 暫時性 | 無回應主體，於契約文字說明 |
| `429`、`502`、`503`、`504` | 暫時性 | `true` |
| `400`、`401`、`403`、`404`、`409`、`412`、`422` | 非暫時性 | `false` |
| `500` | 性質不明，不視為暫時性 | `false` |
| `409` 且錯誤碼為 `IDEMPOTENCY_IN_PROGRESS`（見 SD-5.2） | 暫時性 | `true` |

  - `502` 可能由閘道或代理產生而沒有契約定義的主體，契約應說明呼叫端此時依狀態碼判定；寫入型端點的 `502` 與 `504` 不代表操作未執行，處理依 SD-5.2。
  - 操作的冪等性依 HTTP 方法判定：`GET`、`HEAD`、`PUT`、`DELETE` 為冪等方法；`POST` 與 `PATCH` 僅於契約依 SD-5.2 定義冪等方式時可重試。
  - 契約應載明重試次數上限，以及指數退避的起始值、上限值與是否加入抖動（Jitter）。
  - `429` 與 `503` 的回應應定義 `Retry-After` 標頭；標頭存在時，呼叫端的等待時間不應短於該值。
+ 理由 : 不具冪等性的操作被重試時，可能產生重複扣款或重複建單。
+ 轉譯示範 : 原則「有限重試」轉譯為下列契約。

```yaml
x-retry-policy:
  maxAttempts: 3          # 含首次呼叫
  backoffBaseMs: 200      # 指數退避的起始值
  backoffCapMs: 2000
  jitter: true
components:
  responses:
    ServiceUnavailable:
      description: 暫時無法服務，錯誤碼 SERVICE_UNAVAILABLE，retryable 為 true
      headers:
        Retry-After: { schema: { type: integer, minimum: 0 }, description: 秒 }
```

+ 反例 : 契約對所有錯誤一律寫「請稍後重試」，呼叫端對 `400` 反覆重送相同請求。

### SD-5.1 為失敗而設計：熔斷與優雅降級（API 呼叫的熔斷與降級）（可選手法）

+ 強度 : 建議
+ 要求 :
  - 可依相依服務的關鍵性與失敗影響範圍，決定端點是否採用熔斷與降級（AR-2，見原則取捨）；未採用時，契約不需記載。
+ 實行方式 :
  - 採用熔斷時，契約可定義熔斷開啟期間的回應：`503`、專屬錯誤碼與 `Retry-After`，使呼叫端得以區分快速失敗與一般錯誤。
  - 採用降級時，契約可列出降級時仍保證的欄位與可能缺少的欄位，並以明確的欄位標示回應為降級結果，避免呼叫端將替代結果視為完整結果。
  - 降級後的回應仍符合契約定義的結構；可能缺少的欄位於契約標示為選填。
+ 轉譯示範 : 商品頁的推薦服務為非關鍵相依服務，失敗時仍回傳商品本體。

```yaml
ProductDetail:
  required: [id, name, price, degraded]
  properties:
    degraded: { type: boolean, description: true 表示 recommendations 未提供 }
    recommendations: { type: array, items: { $ref: "#/components/schemas/ProductSummary" } }
```

+ 反例 : 推薦服務失敗時回傳空陣列且未標示降級，呼叫端無法區分「沒有推薦」與「推薦服務失敗」。

### SD-5.2 冪等性設計（寫入型 API）

+ 強度 : 應
+ 要求 :
  - 所有寫入型 API（`POST`、`PUT`、`PATCH`、`DELETE`）皆應為冪等：同一請求重複送達時，結果應與處理一次相同。
  - 契約應為每個寫入型端點載明冪等方式，以及重複請求得到的回應。
+ 實行方式 :

| 方法 | 冪等方式 | 重複請求的回應 |
| --- | --- | --- |
| `POST` | 必填標頭 `Idempotency-Key`（唯一請求 ID） | 與首次相同的狀態碼與主體 |
| `PUT` | 以完整表述取代資源 | 資源狀態與處理一次相同 |
| `PATCH` | 必填標頭 `Idempotency-Key`（唯一請求 ID） | 同 `POST` |
| `DELETE` | 以資源識別碼刪除 | 重複刪除同樣為 `204` |

  - `Idempotency-Key` 由呼叫端為每個邏輯操作產生，重試時沿用相同的值；契約應載明其型別、長度、格式、識別範圍與保存期限。
  - 契約應定義 `Idempotency-Key` 的錯誤碼：缺少或格式不符為 `400`；相同的值搭配不同的請求內容為 `422`；首次請求仍在處理中為 `409`。
  - 更新既有資源且需防止並行覆寫時，應另以標頭 `If-Match` 帶入 `ETag`（樂觀鎖），其讀取端點應於回應定義 `ETag` 標頭。版本比對不取代 `Idempotency-Key`：只有版本比對時，重送已成功的請求會收到 `412`，與首次結果不同。
  - 同時採用兩者時，契約應寫明先判定 `Idempotency-Key`：重複請求直接回傳首次的結果，不再比對版本。呼叫端收到 `412` 後，應先以 `GET` 確認目前狀態，再以新的 `Idempotency-Key` 送出新的更新。
  - 操作跨多個服務時，Saga 的補償交易，以及 TCC 的 Confirm、Cancel 若以端點公開，同屬寫入型 API，亦應載明冪等方式。
  - 操作採最終一致性、於回應時尚未完成者，契約應以 `202` 回應並提供查詢處理狀態的端點；重複請求應指向同一筆處理狀態。
+ 理由 : 網路重試時不產生重複扣款或重複建單；具冪等性亦是「有限重試」的條件之一。
+ 轉譯示範 : 原則「重複收到同一筆建單請求時，不建立新訂單」轉譯為下列契約。

```yaml
paths:
  /orders:
    post:
      x-client-timeout-ms: 5000
      parameters:
        - name: Idempotency-Key
          in: header
          required: true
          description: 每個邏輯操作一個值，重試時沿用；識別範圍為同一呼叫端，保存期限 24 小時。
          schema: { type: string, format: uuid, minLength: 36, maxLength: 36 }
      responses:
        "201": { description: 建立成功；重複請求回傳同一筆訂單 }
        "400": { description: 錯誤碼 VALIDATION_FAILED（含缺少 Idempotency-Key） }
        "409": { description: 首次請求仍在處理中，錯誤碼 IDEMPOTENCY_IN_PROGRESS }
        "422": { description: 相同的值搭配不同的請求內容，錯誤碼 IDEMPOTENCY_KEY_REUSED }
```

+ 反例 : `POST /payments` 未定義 `Idempotency-Key`，呼叫端超時後重送，產生重複扣款。

### SD-5.4 可觀測性內建（健康檢查端點與追蹤上下文傳遞）

+ 強度 : 應
+ 要求 :
  - 健康檢查端點與追蹤上下文傳遞應於契約設計階段即定義，不應於事後補加。
+ 實行方式 :
  - 健康檢查端點 :
    + 每個服務的契約應包含健康檢查端點，以 `GET` 提供且無副作用。
    + 以狀態碼表達結果：可服務為 `200`，不可服務為 `503`；監控端不需解析主體即可判定。
    + 回應主體以列舉欄位 `status` 表示整體狀態；需列出相依服務時，以名稱與狀態表示，不應包含連線字串、憑證等內部資訊。
  - 追蹤上下文傳遞 :
    + 每個端點的契約應定義選填的請求標頭 `traceparent` 與 `tracestate`（W3C Trace Context）；前者傳遞 Trace ID、親代 Span ID 與取樣旗標，後者傳遞各追蹤系統的附加資訊。
    + 本系統呼叫其他服務的 API 時，該呼叫的契約亦應列出這兩個標頭，使跨服務的 Span 歸屬於同一個 Trace。
    + 錯誤回應應包含 `traceId` 欄位，使呼叫端回報的錯誤可對應至追蹤與日誌。
    + 契約必須寫明無效的追蹤上下文不拒絕請求（本指南自訂的例外，見原則取捨），並依 W3C Trace Context 處理：
      - `traceparent` 未提供或格式不符 : 整個捨棄，連同 `tracestate` 一併忽略，開始新的 Trace；不得部分修正，不回傳 `400`。
      - 僅 `tracestate` 格式不符 : 捨棄 `tracestate`，`traceparent` 照常使用。
    + 版本 `00` 的 `traceparent` 固定為 55 個字元。契約應接受較高的版本（`ff` 除外）：前 55 個字元依版本 `00` 的格式驗證，其後的內容須以 `-` 起始，屬於未知擴充內容，應忽略。
    + 全為 0 的 Trace ID 或親代 Span ID 不合法。
    + `tracestate` 至多 32 個項目；契約定義的長度上限不應低於 512 個字元。
+ 轉譯示範 : 原則「於設計階段規劃健康檢查與追蹤上下文」轉譯為下列契約。

```yaml
paths:
  /health:
    get:
      x-client-timeout-ms: 1000
      responses:
        "200": { description: 可服務，主體為 Health，status 為 UP }
        "503": { description: 不可服務，主體為 Health，status 為 DOWN }
components:
  parameters:
    Traceparent:
      name: traceparent
      in: header
      required: false
      description: 不符合下列格式時忽略並開始新的 Trace，不回傳 400。
      schema:
        type: string
        minLength: 55
        maxLength: 256   # 版本 00 固定為 55；其餘長度保留給較高的版本
        pattern: "^(?!ff|00.{54})[0-9a-f]{2}-(?!0{32})[0-9a-f]{32}-(?!0{16})[0-9a-f]{16}-[0-9a-f]{2}(-.*)?$"
    Tracestate:
      name: tracestate
      in: header
      required: false
      description: 格式依 W3C Trace Context，至多 32 個項目；格式不符時忽略，不回傳 400。
      schema: { type: string, maxLength: 1024 }
  schemas:
    Health:
      required: [status]
      properties:
        status: { type: string, enum: [UP, DOWN] }
```

+ 反例 : 健康檢查恆回 `200`，僅在主體文字中寫「資料庫異常」；監控端依狀態碼判定為正常。

## 輸入驗證

### CW-5.1 不信任外部輸入與快速失敗（外部 API 的輸入）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 對應條目 : CW-5.1、SD-3.2（前置條件不成立時立即拒絕）、SD-3.6（已知欄位違規的處理）；三者為同一事項，合併於此，以強度較高的 CW-5.1 為準。
+ 要求 :
  - 契約必須為每個輸入定義型別、長度、範圍與格式；輸入包含 path、query、header、cookie 參數與請求主體的每個欄位。
  - 輸入違反前置條件時，契約必須定義為立即拒絕，並回應明確的錯誤；不得定義為部分成功，亦不得以警告代替錯誤。
  - 已知欄位違反型別、長度、範圍或格式時，不得做猜測式修正，例如截斷、轉型或補預設值（AR-1，見原則取捨）。
  - 僅供觀測的追蹤上下文為本指南自訂的例外，無效時忽略，見 SD-5.4 與原則取捨。
  - 契約定義的選填欄位可載明未提供時的預設值；該預設值不得套用於已提供但不合法的值。
+ 實行方式 :
  - 四項約束依型別轉譯；某項約束對該型別沒有意義時不需填寫，其餘不得省略：

| 型別 | 型別與格式 | 長度與範圍 |
| --- | --- | --- |
| 字串 | `type: string`，搭配 `format`、`pattern` 或 `enum` | `minLength`、`maxLength` |
| 數值 | `type: integer` 或 `number`；註明單位 | `minimum`、`maximum` |
| 陣列 | `type: array`，並定義 `items` | `minItems`、`maxItems` |
| 日期時間 | `type: string`、`format: date-time`；含時區 | 允許的最早與最晚時間 |
| URL | `type: string`、`format: uri` | `maxLength`；允許的協定與主機 |

  - 自由文字欄位沒有固定格式時，必須註明「無格式限制」，不得留白。
  - 外部 API 的輸入包含兩個方向：外部系統送入本系統的請求，以及本系統呼叫外部 API 所得的回應。兩者皆跨越信任邊界，記載外部 API 的契約文件必須同樣定義回應欄位的四項約束。
  - 輸入驗證失敗必須使用 `400`；錯誤回應必須指出違規欄位與違反的約束，結構如下：

| 欄位 | 型別 | 必填 | 說明 |
| --- | --- | --- | --- |
| `code` | string | 是 | 錯誤碼，供呼叫端程式判斷 |
| `message` | string | 是 | 供人閱讀的說明 |
| `retryable` | boolean | 是 | 見 SD-5.1 有限重試 |
| `traceId` | string | 是 | 見 SD-5.4 |
| `errors` | array | 輸入驗證失敗時 | 每個違規欄位一筆，含 `in`（`path`、`query`、`header`、`cookie`、`body`）、`field`、`reason` |

+ 理由 : 避免髒資料污染內部狀態；約束寫於契約後，雙方對何謂有效輸入的判定一致。
+ 轉譯示範 : 原則「違反前置條件必須立即中止並回報明確錯誤」轉譯為下列回應。

```http
POST /orders HTTP/1.1
Content-Type: application/json
Idempotency-Key: 6f1c2a34-5b7d-4e8f-9a0b-1c2d3e4f5a6b

{"sku": "A-1", "quantity": -2}
```

```http
HTTP/1.1 400 Bad Request
Content-Type: application/json

{
  "code": "VALIDATION_FAILED",
  "message": "輸入驗證失敗",
  "retryable": false,
  "traceId": "4bf92f3577b34da6a3ce929d0e0e4736",
  "errors": [
    { "in": "body", "field": "/quantity", "reason": "必須介於 1 至 999" }
  ]
}
```

+ 反例 : 契約寫「`quantity` 小於 1 時視為 1」；或只寫 `quantity: integer` 而無範圍。

### CW-5.1 不信任外部輸入與快速失敗（使用者介面的輸入）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 供使用者介面呼叫的端點，其輸入同樣必須適用 CW-5.1（外部 API 的輸入）的全部要求；不得以「畫面已驗證」為由省略契約的約束。
+ 實行方式 :
  - 使用者介面執行於信任邊界之外，契約必須以請求可繞過畫面直接送達為前提；下拉選單、唯讀欄位與隱藏欄位對應的輸入，亦必須定義允許值。
  - 欄位必須以資料型別定義，不得以畫面的顯示格式定義：金額為整數或固定格式的字串，不含千分位與貨幣符號；日期時間採單一格式。由使用者介面在送出前完成轉換。
  - 契約必須區分「未提供」「`null`」與「空字串」，並為每個欄位說明何者有效；不得將空字串自動視為未提供。
  - 錯誤回應的 `errors[].field` 必須能對應至請求的輸入位置：主體以 JSON Pointer 表示，參數以參數名稱表示；多個欄位違規時必須逐一列出，供使用者介面標示於對應欄位。
  - 由瀏覽器附帶的工作階段 Cookie，以及 `Authorization` 標頭的 Bearer 權杖亦為輸入，契約必須列出其名稱與格式。
  - 檔案上傳必須定義允許的媒體型別、檔案大小上限與檔案數量上限。
+ 理由 : 畫面的驗證由使用者端執行，可被略過；契約的約束才是系統邊界的判準。
+ 轉譯示範 : 會員資料表單。

```yaml
UpdateProfileRequest:
  type: object
  description: 未知欄位忽略。
  required: [displayName, locale]
  properties:
    displayName: { type: string, minLength: 1, maxLength: 50, description: 無格式限制；空字串無效 }
    locale: { type: string, enum: [zh-TW, en-US], description: 對應畫面的下拉選單 }
    birthday: { type: [string, "null"], format: date, description: 介於 1900-01-01 至當日；null 表示清除；空字串無效 }
```

  - 送出 `{"displayName": "", "locale": "xx"}` 時，回應 `400`，`errors` 含 `/displayName` 與 `/locale` 兩筆。
+ 反例 : 契約寫「`locale` 由下拉選單選取，不需檢查」。

## 原則取捨

### AR-1 寬容輸入 ⇄ 快速失敗

+ 涉及條目 : SD-3.6「Postel 法則」、CW-5.1「不信任外部輸入與快速失敗」
+ 取捨規範 :
  - 寬容僅限可安全忽略的未知擴充欄位。
  - 除下列本指南自訂的例外，已知欄位違反型別、範圍或格式時，必須一律快速失敗，不得做猜測式修正。
  - 本指南自訂的例外 : 追蹤上下文（`traceparent`、`tracestate`）無效時整個捨棄並視同未提供，不得部分修正。憲章的 CW-5.1 與 AR-1 未收錄此例外：CW-5.1 要求已知欄位格式不符時立即拒絕，本指南改採 W3C Trace Context 的規定予以忽略，因為追蹤上下文僅供觀測，不影響業務結果。此例外不適用於業務資料、身分驗證與授權資訊。

### AR-2 全面容錯 ⇄ 適度設計

+ 涉及條目 : SD-5.1「為失敗而設計」、SD-1.4「架構權衡與適度設計」、SD-5.5「KISS」
+ 取捨規範 :
  - 超時 : 為所有外部呼叫的必備項，必須設定，不得以適度設計或簡潔性為由省略。
  - 重試 : 應僅用於暫時性錯誤且具冪等性的操作。
  - 熔斷與降級 : 可依相依服務的關鍵性與失敗影響範圍決定是否採用。

## 治理

+ 效力 : 同一事項另有規約規範時，以規約為準；規約未規範的事項依本指南，本指南未規範的事項依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目不適用「以規約為準」，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離強度為應的條目時，須說明衝突與理由，並於規約中制定規範；標示為可選手法者，規約可自行取捨，無須說明。
+ 修訂 : 修訂本指南視同設計規則變更，須重跑後續步驟，包含依本指南展開的規約與其後的程式撰寫；所依據的憲章修訂時，須重新核對本指南。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約與審查契約文件時，逐端點核對本指南各條目，並優先核對標示 `NON-NEGOTIABLE` 的條目。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄 SD-3.2、SD-3.6、SD-5.1、SD-5.2、SD-5.4、CW-5.1 於 RESTful API 契約的實行方式，以及 AR-1、AR-2 原則取捨。

**Version**: 1.0.0 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
