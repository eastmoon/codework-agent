<!-- 指南文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份指南，每份指南綁定一個方向 -->
<!-- 生成方式 : /agentic-engineering:wf-guideline docs/guideline/specification-nosql-data-modeling.md -->
<!-- NoSQL 資料建模指南 : 依「05 指南組合」的 NoSQL 資料建模指南描述範本撰寫，方向為鍵值儲存 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域；位於第一個一級標題之前，工作流不予執行，由 wf-preset-agentic-engineering-memory 收錄預存時對應至預存目錄的領域欄 -->

+ 領域 : 規格驅動文件

# NoSQL 資料建模指南

## 宣告

+ 指南名稱 : NoSQL 資料建模指南
+ 輸出文件 : `.claude/memory/guideline/nosql-data-modeling.md`
+ 方向 : 鍵值儲存

## 參考文件

+ 資料庫與儲存系統原理知識 : `.claude/memory/knowledge/databases-and-storage-systems.md`
+ 分散式系統與微服務架構原理知識 : `.claude/memory/knowledge/distributed-systems-and-microservice-architecture.md`
+ 資料模型與狀態管理原理憲章 : `.claude/memory/constitution/data-model-and-state-management.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 僅採用 **資料庫與儲存系統原理知識** 的 CS-4.2「儲存引擎與 NoSQL」為條目。
+ 僅採用 **分散式系統與微服務架構原理知識** 的 SE-2.7「快取策略與問題」為條目。
+ 依據 **資料模型與狀態管理原理憲章** 撰寫各條目的要求與範例；**資料模型與狀態管理原理憲章** 不作為條目。
+ 憲章條目 SD-4.3（衍生資料的同步機制）由本指南承接，須寫入對應的知識條目。
+ 憲章未涵蓋的知識條目寫為 **{{方向}}** 上的實踐，以描述語氣撰寫，不使用「必須」「不得」「應」；牴觸憲章者不寫入，列於總結。
+ 基於 **{{方向}}** 說明每個條目的實行方式，並提供轉譯示範；不只重述原則名稱。
+ 寫出過期時間（TTL）的設定方式，供規約撰寫範本。
+ 以抽象的代表名詞指稱快取與資料庫，不寫產品名稱與版本。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 條目名稱後以括號標示面向者，只撰寫該面向；未指名的憲章條目由其他文件承接或仍由憲章規範，不寫入。指名的憲章條目未寫入指南時，逐一列於總結並說明原因。
