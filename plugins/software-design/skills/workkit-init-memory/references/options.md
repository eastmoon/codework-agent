# 詢問項目

本文件為 `workkit-init-memory` 詢問專案採用做法時讀取的選項，定義各選項對應的預存指南識別；預存由 `agentic-engineering` 提供。

+ 只列撰寫需求與架構之前須由使用者選擇的做法；資料模型、介面風格與契約標準由 `speckit-architecture` 依需求提案，不於此詢問。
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
