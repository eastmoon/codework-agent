<!-- 指南文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份指南，每份指南綁定一個方向 -->
<!-- 生成方式 : /agentic-engineering:wf-guideline docs/guideline/specification-task-breakdown.md -->
<!-- 依 User Story 拆解的任務拆解指南 : 依「05 指南組合」的任務拆解指南描述範本撰寫，方向為依 User Story 拆解 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域；位於第一個一級標題之前，工作流不予執行，由 wf-preset-agentic-engineering-memory 收錄預存時對應至預存目錄的領域欄 -->

+ 領域 : 規格驅動文件

# 依 User Story 拆解的任務拆解指南

## 宣告

+ 指南名稱 : 依 User Story 拆解的任務拆解指南
+ 輸出文件 : `.claude/memory/guideline/user-story-task-breakdown.md`
+ 方向 : 依 User Story 拆解

## 參考文件

+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 「工作項拆解」章節的詮釋內容如下
  - 僅採用 **需求工程與優先級原理憲章** 的 SA-2.5（向下追溯）、SA-2.7（使用者故事拆至具體功能規格）、SA-2.8（優先處理核心路徑）為條目。
+ 基於 **{{方向}}** 說明每個條目的實行方式，並提供轉譯示範；不只重述原則名稱。
+ 以 User Story 為拆解單位，示範一個 User Story 如何拆為多個工作項。
+ 不寫實作、測試程式與變更摘要的寫法。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 條目名稱後以括號標示面向者，只撰寫該面向；未列出的憲章條目由其他文件承接或仍由憲章規範，不寫入。指名的憲章條目未寫入指南時，逐一列於總結並說明原因。
