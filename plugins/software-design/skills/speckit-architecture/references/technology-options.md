# 契約的技術選項

本文件為 `speckit-architecture` 提案儲存類型、介面風格與契約標準，以及 `speckit-architecture-clarify` 檢查答覆與列出後續文獻時參考的清單。是否需要該契約依 `contract-scope.md` 判定；本文件只決定採用哪一種做法，以及產出契約時需要的指南與規約。

+ 指南與規約以識別表示，檔案路徑為專案的 `.claude/memory/<識別>.md`。
+ 只列儲存類型、介面風格與契約標準，不列產品；產品由架構依需求提案。
+ 適用條件只作為提案的依據，結果仍須由使用者確認；選項的排列不代表優先順序。

---

## 1. 需選擇做法的契約

| 契約 | 選項 | 適用條件 | 契約標準 | 指南 | 規約 |
|---|---|---|---|---|---|
| `schema.md` | 關聯式資料庫 | 保存核心狀態，且沒有量化指標或資料結構說明關聯式資料庫無法滿足 | — | `guideline/relational-data-modeling` | `convention/specification-relational-schema` |
| `cache.md` | 鍵值儲存 | 以已知的鍵讀寫權威來源的副本 | — | `guideline/nosql-data-modeling` | `convention/specification-key-value-cache` |
| `api-spec` | RESTful | 需求沒有要求串流，且各操作回應的欄位可於契約固定列出；呼叫端可為瀏覽器、外部系統或其他服務 | OpenAPI 3.1（`.yaml`） | `guideline/restful-api-design` | `convention/specification-api-openapi`、`convention/specification-error-code` |
| `api-spec` | gRPC | 呼叫端皆為可由 `.proto` 產生用戶端的服務，且需求要求串流，或有量化指標說明文字格式的傳輸與解析成本無法滿足 | Protocol Buffers proto3（`.proto`） | `guideline/grpc-api-design` | `convention/specification-api-grpc`、`convention/specification-error-code` |
| `api-spec` | GraphQL | 需求沒有要求串流，且使用端需要的欄位組合無法於契約固定列出，例如由使用端自行決定要讀取的欄位 | GraphQL September 2026（`.graphql`） | `guideline/graphql-api-design` | `convention/specification-api-graphql`、`convention/specification-error-code-graphql` |
| `event-spec` | 非同步事件 | 發送端送出後不等待處理結果，且已有訂閱者 | AsyncAPI 3.0（`.yaml`） | `guideline/asynchronous-event-contract` | `convention/specification-event-asyncapi` |
| `cli-spec.md` | POSIX 命令列 | 由人員或腳本以命令與參數操作 | POSIX | `guideline/posix-cli-design` | `convention/specification-cli-markdown`、`convention/specification-error-code` |

+ 串流 : 需求要求於一次呼叫中持續傳送或接收資料，或由提供者主動送出資料。需求只規定更新時間，而沒有要求主動送出時，不視為串流；由呼叫端以短於該時間的間隔定時查詢，並於代價註明查詢頻率。
+ 多個使用端需要不同的欄位，但需求已逐一列出時，屬於可固定列出，由契約定義各自的回應。
+ RESTful 的契約只描述資料結構而不含端點時，契約標準改用 JSON Schema Draft 2020-12（`.json`），規約的 `convention/specification-api-openapi` 改用 `convention/specification-api-json-schema`。
+ 瀏覽器無法直接呼叫 gRPC，須另設 gRPC-Web 代理；呼叫端包含瀏覽器時，不符合 gRPC 的適用條件。

---

## 2. 不需選擇做法的契約

列入契約即使用下列文獻，不寫入技術選型：

| 契約 | 指南 | 規約 |
|---|---|---|
| `micro-spec.md` | `guideline/module-micro-spec` | `convention/specification-module-micro-spec` |
| `ai-spec.md` | 無，依憲章 | `convention/specification-ai-contract` |
| `consumption.md` | 無，依憲章 | `convention/specification-consumption-mapping` |
| `ui-spec.md` | 無，依憲章 | `convention/specification-ui-markdown` |

---

## 3. 判定方式

第 1 節的契約，對子系統擁有的每一個契約依序判定，符合第一條即採用：

| 順序 | 條件 | 採用 | 設計提案 | `adr` |
|---|---|---|---|---|
| 1 | 上游文件已指定，包含不在清單上的做法 | 指定的做法 | 不列入 | 新增 |
| 2 | 既有的架構已決定，取自 `arch-spec.md` 的技術選型、`adr` 或既有契約檔案的格式 | 既有的做法 | 不列入；`adr` 仍為 `proposed` 時列入 | 沿用既有者 |
| 3 | 該契約只有一個選項，且沒有事實顯示不符合適用條件 | 該選項 | 不列入 | 不新增 |
| 4 | 有選項符合適用條件 | 符合者；多項符合時，採用能滿足目前需求且額外元件、代理與產生工具最少者 | 列入 | 新增 |
| 5 | 沒有選項符合 | 依第 4 條的取捨提案清單以外的做法，並於代價註明沒有對應的指南與規約，須先生成 | 列入 | 新增 |

+ 只有一個選項，指該契約於第 1 節只有一列；有多列而只有一列符合時，依第 4 條。
+ 本表只判定儲存類型、介面風格與契約標準。產品仍由架構提案並新增 `adr`，不因第 3 條省略。
+ 同一子系統的同類契約預設採用同一種做法；無法以同一種做法滿足全部的呼叫端或操作時，才將不符合的部分另列一個契約，採用不同的做法。
+ 第 4 條所需的事實不足時，仍依現有資訊提案，並註明相關的問題識別碼。
+ 專案已收錄某項指南，不代表已決定採用；提案與已收錄的同類指南不同時，於代價註明。
+ 契約標準的版本採用清單所列，與規約的情境一致；使用者指定其他版本時採用指定者，並說明規約須先改寫。

---

## 4. 寫入技術選型

第 1 節的契約，於擁有該契約的子系統 `arch-spec.md` 技術選型各列一列；多個契約採用相同的做法，或該產品已有對應的列時，合併為一列：

| 欄位 | `schema.md`、`cache.md` | `api-spec`、`event-spec`、`cli-spec.md` |
|---|---|---|
| 用途 | 保存的資料 | 介面提供的能力與呼叫端 |
| 代表名詞 | 儲存類型，例如關聯式資料庫 | 介面風格，即選項的名稱 |
| 產品名稱 | 產品 | 契約標準，不含版本 |
| 版本 | 產品的版本 | 契約標準的版本 |
| ADR 編號 | 記錄選用理由的 `adr` | 同左 |

+ 介面使用且獨立部署的產品，例如訊息代理，另列一列，依產品填寫；不因採用某個選項而自行增加實作用的程式庫與框架。
+ 沒有版本，或沒有記錄選用理由的 `adr` 時，依規約對沒有內容的欄位的填法；契約增減的 `adr` 記錄於 `contracts.md`，不填入此欄。
+ 採用清單以外的做法，且上游文件或使用者提供了指南與規約的識別時，將識別寫入該決策 `adr` 的後果，供定稿與產出契約時讀取。

---

## 5. 後續文獻

產出契約時需要的指南與規約，依下列步驟列出；只列出，不收錄：

1. 取出子系統 `contracts.md` 列出的契約，不包含引用自其他子系統者。
2. 依技術選型採用的做法對應第 1 節，其餘契約對應第 2 節，並去除重複的識別。
3. 採用清單以外的做法時，使用對應的 `adr` 記錄的識別；沒有記錄時，只寫明缺少哪一種做法的指南與規約，列為須先生成；不自行命名識別，也不套用其他選項的規約。
4. 逐一檢查專案是否已有該檔案，分為 **已收錄**、**可收錄** 與 **須先生成**；專案沒有，且列於下方或不屬於本清單者，為須先生成。

尚無預存的規約：

+ `convention/specification-relational-schema`
+ `convention/specification-key-value-cache`
+ `convention/specification-api-openapi`
+ `convention/specification-api-json-schema`
+ `convention/specification-api-grpc`
+ `convention/specification-api-graphql`
+ `convention/specification-error-code`
+ `convention/specification-error-code-graphql`
+ `convention/specification-event-asyncapi`
+ `convention/specification-cli-markdown`
+ `convention/specification-module-micro-spec`
+ `convention/specification-ai-contract`
+ `convention/specification-consumption-mapping`
+ `convention/specification-ui-markdown`

---

## 6. 增補選項

+ 既有契約的新做法，例如新的介面格式：先將指南收錄為 `agentic-engineering` 的預存，再於第 1 節加一列；技能的步驟不需修改。
  - 沒有指南的做法不列入；規約尚無預存時，將其識別加入第 5 節，收錄為預存後移除。
  - 適用條件須能與同一契約的其他選項區分，並寫明由需求或架構的哪一項事實判定。
+ 只供單一專案使用的做法 : 不寫入本文件，插件更新時會被覆蓋；由使用者於 **架構描述** 寫明做法，以及自行生成的指南與規約的識別。
+ 全新的契約類型 : 不能只增加本清單；須先修改契約清單規約限定的文件類型，以及 `contract-scope.md` 的波次與觸發條件。
