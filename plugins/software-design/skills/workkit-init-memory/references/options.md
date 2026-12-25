# 詢問項目

本文件為 `workkit-init-memory` 詢問專案採用做法時讀取的選項，定義各選項對應的預存指南識別；預存由 `agentic-engineering` 提供。

+ 每個項目可複選；依序詢問，同一次詢問最多 4 個項目。
+ 新增選項時於對應的項目加列，識別須存在於 `agentic-engineering` 的預存目錄；每個項目最多 3 個選項，與「不採用」合計不超過 4 個。

## 1. 需求文件

以何種形式撰寫需求？

| 名稱 | 說明 | 識別 |
|---|---|---|
| User Story / BDD | 以 User Story 陳述需求，以 Given-When-Then 陳述驗收情境 | `guideline/agile-bdd-user-story` |
| Use Case | 陳述參與者的目標、流程與例外 | `guideline/use-case` |
| RFC 規格書 | 陳述問題、邊界、需求與假設 | `guideline/rfc-specification` |

## 2. 系統架構

系統採用何種架構？模組化單體與事件驅動微服務為系統的部署形態；六角架構為模組或服務的內部結構，可與前兩者搭配。

| 名稱 | 說明 | 識別 |
|---|---|---|
| 模組化單體 | 全部業務模組組成同一個部署單元 | `guideline/modular-monolith-design` |
| 事件驅動微服務 | 各服務獨立部署並擁有資料，以領域事件通訊 | `guideline/event-driven-microservices-design` |
| 六角架構 | 以核心領域為中心，由核心、埠與轉接器組成 | `guideline/hexagonal-architecture-design` |

## 3. API 契約

提供哪些形式的 API？

| 名稱 | 說明 | 識別 |
|---|---|---|
| RESTful | 端點、欄位、標頭、狀態碼與錯誤碼 | `guideline/restful-api-design` |
| gRPC | proto 定義、錯誤碼、截止時間與 service config | `guideline/grpc-api-design` |
| GraphQL | SDL 與傳輸說明 | `guideline/graphql-api-design` |

## 4. 資料模型

使用哪些類型的資料儲存？

| 名稱 | 說明 | 識別 |
|---|---|---|
| 關聯式資料庫 | 資料表、鍵、完整性約束、交易與索引 | `guideline/relational-data-modeling` |
| 鍵值儲存與快取 | 鍵值建模、快取副本同步與過期時間 | `guideline/nosql-data-modeling` |

## 5. 其他介面

是否提供事件或命令列介面？

| 名稱 | 說明 | 識別 |
|---|---|---|
| 非同步事件 | 事件的欄位、型別、限制與雙方可觀察的約定 | `guideline/asynchronous-event-contract` |
| POSIX 命令列 | 命令、參數與輸出的說明 | `guideline/posix-cli-design` |

## 6. 開發前的細部文件

是否需要下列細部文件？

| 名稱 | 說明 | 識別 |
|---|---|---|
| 任務拆解 | 將單一 User Story 拆解為載明功能規格的工作項 | `guideline/user-story-task-breakdown` |
| 模組微型規格 | 語言中立的資料結構、公開介面、業務規則與演算法 | `guideline/module-micro-spec` |
