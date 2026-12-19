<!-- 憲章文獻預案 : 依據 [DICTIONARY_PATH]「[DISCIPLINE_NAME]」中類型為原則的條目撰寫 -->
<!-- 生成方式 : /agentic-engineering:wf-constitution [PRESET_PATH] -->
<!-- 章節格式 : 每個一級標題對應原則字典的一個章節，整合章節內類型為原則的條目為一份憲章；輸出文件為章節的英文名稱，全小寫、空白以 - 替代；沒有原則的章節不列出 -->
<!-- 強度 : 依原則字典「強度」，必須於名稱後標示〔NON-NEGOTIABLE〕，建議標示〔可選手法〕，應不標示；細則強度與條目不同時，於細則名稱後另行標示 -->
<!-- 補強資料 : 工作流逐章生成，生成器看不到其他章節；不在本章節的上位條目與引用的知識條目附上其陳述，涉及的衝突附上原則字典「衝突與仲裁」的仲裁 -->
<!-- 領域 : 本檔各章節輸出文件所屬的學科，即字典的學科名稱；位於第一個一級標題之前，工作流不予執行，收錄為預存時對應至預存目錄的領域欄 -->

+ 領域 : [DOMAIN_LABEL]
<!-- Example: 軟體設計領域；字典的學科名稱，未以「領域」結尾時補上「領域」 -->

# [CHAPTER_NAME]
<!-- Example: 設計風格；字典的章節標題去除序號與括號內的英文名稱；每個含原則條目的章節一個一級標題，依字典順序 -->

## 宣告

+ 輸出文件 : `.claude/memory/constitution/[CHAPTER_FILE].md`
<!-- Example: design-style；章節的英文檔名 -->

## 原則

+ 憲章名稱 : [CHAPTER_NAME]；標題與段落名稱皆使用[LANGUAGE]。
<!-- Example: 繁體中文；原則字典使用的語言 -->
+ 範疇 : [CHAPTER_SCOPE]
<!-- Example: 定義介面的視覺基因、光影質感、排印秩序與整體動態性格。；取自字典的章節說明，不含歸組與「見 編號」 -->
+ 核心原則 : 依據下列[DISCIPLINE_NAME]「[CHAPTER_NAME]」的原則逐條展開為子章節，子章節標題保留原則字典的條目編號與名稱；依各條目的陳述撰寫鐵律，以理由、細則、適用邊界、範例與反例詮釋，不擴寫為知識介紹。
  - [ENTRY_NUMBER] [ENTRY_NAME][STRENGTH_MARK] : [ENTRY_STATEMENT]
    + 上位 : [PARENT_REFERENCE]—[PARENT_STATEMENT]；本條目為其應用或實現機制，內容須與上位一致，不一致時以上位為準。
    + 引用知識 : [KNOWLEDGE_REFERENCE]—[KNOWLEDGE_STATEMENT]
    + 細則 :
      - [RULE_NAME][RULE_STRENGTH_MARK] : [RULE_CONTENT]
    + 理由 : [ENTRY_REASON]
    + 適用邊界 : [ENTRY_BOUNDARY]
    + 範例 : [ENTRY_EXAMPLE]
    + 反例 : [ENTRY_COUNTER_EXAMPLE]
    + 衝突 : [ARBITRATION_NUMBER]，見原則取捨。
    + 出處 : [ENTRY_SOURCE]
<!-- Example: HCI-1.6 無障礙對比底線〔NON-NEGOTIABLE〕 : 文字與背景依 HCI-1.2「對比度計算公式」計算的對比度必須達到細則的門檻……；引用知識 : HCI-1.2「對比度計算公式」—WCAG 2.1 以相對亮度計算兩色的對比度……；細則 : 安全區〔應〕 : 重要操作應避開螢幕邊緣手勢區與瀏海遮擋區 -->
<!-- Condition: 上位、引用知識、細則、理由、適用邊界、範例、反例、衝突、出處為選填，字典的條目不具備對應內容時刪除該行；上位條目位於本章節時不列上位；引用多個知識條目時，引用知識改為子清單，每個知識條目一行 -->
+ 原則取捨 : 依原則字典「衝突與仲裁」，於憲章說明下列衝突的取捨規範：
  - [ARBITRATION_NUMBER] [ARBITRATION_CONFLICT] : [ARBITRATION_RULE]
    + 涉及條目 : [INVOLVED_ENTRIES]
<!-- Example: AR-3 預留擴充 ⇄ 不預先抽象 : 變化實際出現第二、三種變體時才引入擴充點。；涉及條目 : SD-2.3「OCP」（應）、SD-5.6「YAGNI」（應） -->
<!-- Condition: 章節的條目標示衝突時保留本項目，每個 AR-序 一項，涉及條目以括號註明原則字典的強度；否則刪除 -->
