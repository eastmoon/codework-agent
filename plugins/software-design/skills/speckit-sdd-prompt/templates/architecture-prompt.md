/software-design:speckit-architecture
+ 需求目錄 : [REQUIREMENT_FOLDERS]
<!-- Example: + 需求目錄 : docs/001, docs/002 -->
<!-- Condition: 沒有任何變更時，刪除本欄位 -->
+ 名詞字典 : [GLOSSARY_PATH]
+ 架構目錄 : [ARCHITECTURE_ROOT]
+ 架構描述 :
<!-- Condition: 沒有任何架構的項目時，刪除本欄位；沒有內容的子項目亦刪除 -->
  - 已決定 :
    + 系統名稱 : [SYSTEM_NAME]
    + 型態與職責 : [SYSTEM_TYPE_AND_RESPONSIBILITY]
    <!-- Example: + 型態與職責 : 供顧客與財務人員使用的網站，負責退款的申請與審核；撥付由會計系統負責 -->
    + 外部系統 : [EXTERNAL_SYSTEM]
    <!-- Example: + 外部系統 : 會計系統，以 HTTP API 接收核准的退款單 -->
    + 對外介面 : [EXTERNAL_INTERFACE]
    <!-- Example: + 對外介面 : 以 `refund export` 匯出退款單，檔案存放於 `~/refund/` -->
    + 部署 : [DEPLOYMENT]
    + 技術選型 : [TECHNOLOGY]
    <!-- Example: + 技術選型 : 以 PostgreSQL 儲存退款單 -->
    + 資料歸屬 : [DATA_OWNERSHIP]
    + 內部互動 : [INTERNAL_INTERACTION]
    + 限制 : [LIMITATION]
  - 尚未決定，請列為提案，不直接採用 :
    + [OPEN_DECISION]。候選 : [CANDIDATE]；替代 : [ALTERNATIVE]；理由 : [REASON]
    <!-- Example: + 通知的方式。候選 : 訊息佇列；替代 : 定時批次；理由 : 會計系統每日停機 1 小時 -->
    <!-- Example: + 通知會計系統的方式，陳述不同 : 「核准後以訊息佇列通知」、「核准後呼叫 HTTP API」 -->
    <!-- Condition: 原文沒有候選、替代或理由時，刪除對應的內容 -->
  - 假設（未驗證） :
    + [ASSUMPTION]
