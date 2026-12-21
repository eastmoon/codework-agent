<!-- 知識文獻預案 : 依據 [DICTIONARY_PATH]「[DISCIPLINE_NAME]」中類型為知識的條目撰寫 -->
<!-- 生成方式 : /agentic-engineering:wf-knowledge [PRESET_PATH] -->
<!-- 章節格式 : 每個一級標題對應原則字典的一個章節，整合章節內類型為知識的條目為一份知識文件；輸出文件為章節的英文名稱，全小寫、空白以 - 替代；沒有知識的章節不列出 -->
<!-- 描述語氣 : 依原則字典「強度」，知識條目不標示強度，陳述以描述語氣撰寫 -->
<!-- 上位 : 工作流逐章生成，生成器看不到其他章節；上位條目為原則時只列編號與名稱，其採用規則屬於憲章，不附陳述，以免被寫入知識文件 -->
<!-- 領域 : 本檔各章節輸出文件所屬的學科，即字典的學科名稱；位於第一個一級標題之前，工作流不予執行，收錄為預存時對應至預存目錄的領域欄 -->

+ 領域 : [DOMAIN_LABEL]
<!-- Example: 軟體工程領域；字典的學科名稱，未以「領域」結尾時補上「領域」 -->

# [CHAPTER_NAME]
<!-- Example: 設計代幣；字典的章節標題去除序號與括號內的英文名稱；每個含知識條目的章節一個一級標題，依字典順序 -->

## 宣告

+ 輸出文件 : `.claude/memory/knowledge/[CHAPTER_FILE].md`
<!-- Example: design-tokens；章節的英文檔名 -->

## 知識

+ 知識名稱 : [CHAPTER_NAME]；標題與段落名稱皆使用[LANGUAGE]。
<!-- Example: 繁體中文；原則字典使用的語言 -->
+ 範疇 : [CHAPTER_SCOPE]
<!-- Example: 定義靜態視覺資產的抽象架構、命名分類學、繼承管線與多主題映射規則。；取自字典的章節說明，不含歸組與「見 編號」 -->
+ 收錄範圍 : 依據下列[DISCIPLINE_NAME]「[CHAPTER_NAME]」的知識條目逐條展開為條目，條目標題保留原則字典的條目編號與名稱；陳述中列舉的概念展開為子條目，詮釋各條目與子條目的定義、機制與適用範圍，不擴寫為採用建議。
  - [ENTRY_NUMBER] [ENTRY_NAME] : [ENTRY_STATEMENT]
    + 上位 : [PARENT_REFERENCE]；各機制的採用規則屬於該原則，由憲章規範，不寫入本文件。
    + 適用邊界 : [ENTRY_BOUNDARY]
    + 出處 : [ENTRY_SOURCE]
<!-- Example: SE-1.2 W3C Design Tokens 格式標準 : 跨平台標準化的 JSON 結構定義……；出處 : W3C Design Tokens Community Group -->
<!-- Condition: 上位、適用邊界、出處為選填，字典的條目不具備對應內容時刪除該行；上位條目為知識時改寫為「[PARENT_REFERENCE]—[PARENT_STATEMENT]」，位於本章節時不列 -->
+ 描述語氣 : 全文以描述語氣撰寫，不標示強度；看似要求的內容依性質改寫為定義、必然結果或機制目的。
