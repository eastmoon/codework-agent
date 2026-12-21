# 語意編程：[DOMAIN_NAME]
<!-- Example: 語意編程：程式設計 -->

本文是[語意編程]([MAIN_LINK])（以下稱主文件）的延伸文件，說明三層文獻套用至[DOMAIN_NAME]時的領域定義，以及[COMBINATION_SUMMARY]。
<!-- Example: 以及以知識承擔範式的方向組合做法 -->

三層文獻的結構、優先順序與治理依主文件，本文不重述；各文件的描述範本、生成步驟與憲章條目分配見[[GUIDANCE_TITLE]]([GUIDANCE_LINK])（以下稱指導文件）。條目編號（如 `[NUMBER_EXAMPLE]`）指[DICTIONARY_LINKS]的條目。[CONCEPT_SOURCE_NOTE]
<!-- Example: 條目編號（如 `CW-2.1`）指[原則字典](principles-dictionary-for-computer-science.md)的條目；使用多本字典時依序列出 -->
<!-- Condition: 應用概念文件或舊版寫明可引用的外部來源時，[CONCEPT_SOURCE_NOTE] 說明該來源與本文的關係；否則刪除 -->

---

## 01　文件詮釋總覽

主文件 05 要求套用至其他領域時先定義五個項目，[DOMAIN_NAME]的定義如下：

| 項目 | [DOMAIN_NAME]的定義 | 詳見 |
|---|---|---|
| 方向與情境 | [DIRECTION_AND_CONTEXT] | 02 |
| 產出階段 | [OUTPUT_STAGES] | 04 |
| 檢核方式 | [CHECK_METHODS] | 06 |
| 強制約束 | [MANDATORY_CONSTRAINTS] | 06 |
| 知識（選用） | [KNOWLEDGE_ITEMS] | [KNOWLEDGE_SECTION] |
<!-- Example: | 方向與情境 | 方向：程式語言與版本；情境：模組類型、框架與版本、程式規模 | 02 | -->
<!-- Example: [KNOWLEDGE_SECTION] 為說明知識用途的章節：知識承擔方向的一個軸時為 03，否則為 02 -->

[DOMAIN_FEATURES]
<!-- Example: 程式設計有兩個特徵：方向只有程式語言一個，範式這個第二軸由知識承擔為條目（03）；產出流程以虛擬碼的新舊比對為樞紐（04）。 -->

---

## 02　方向與情境

以[EXAMPLE_SCENARIO]為例，各層的文件如下：

| 文獻 | 文件 | 職責 |
|---|---|---|
| 憲章 | [CONSTITUTION_LIST] | [CONSTITUTION_DUTY] |
| 知識 | [KNOWLEDGE_LIST] | [KNOWLEDGE_DUTY] |
| 指南 | 《[GUIDELINE_1_NAME]》 | [GUIDELINE_1_DUTY] |
| 規約 | 《[CONVENTION_1_NAME]》 | [CONVENTION_1_DUTY] |
<!-- Example: | 規約 | 《Python 函式規模規約》 | 程式規模：條目在何種規模下生效 | ；每份指南與規約一列 -->
<!-- Condition: 不使用知識文件時，刪除知識列 -->

+ [DIRECTION_RULE]
<!-- Example: 一份指南綁定一種程式語言與版本。版本決定可用的語法，因此屬於方向；多種語言各自生成一份指南。 -->

---

## 03　[COMBINATION_NAME]：方向的組合方式
<!-- Example: 03　範式：方向的組合方式 -->
<!-- Condition: 方向只有一個軸時，標題為「03　方向的組合方式」，[COMBINATION_INTRO] 說明不需組合的理由，並刪除 [COMBINATION_SECTION_TITLE] 子章節 -->

[COMBINATION_INTRO]
<!-- Example: 主文件 05 指出，方向由多個軸組成時，並列引用會使衝突陳述膨脹。程式設計的方向有兩個軸：程式語言與範式。本文採用主文件 06 的做法：範式由知識承擔為條目，程式語言維持為方向。 -->

### [COMBINATION_SECTION_TITLE]

[COMBINATION_SECTION_BODY]
<!-- Example: 範式不作為方向、語言範式指南；說明採用主文件 05「方向的組合」的哪一種做法、為何不採用另一種，以及各章節或各指南的來源 -->

### 文獻流向

| 流向 | 說明 | 衝突時 |
|---|---|---|
| [FLOW_1] | [FLOW_1_DESC] | [FLOW_1_CONFLICT] |
<!-- Example: | 憲章 → 語言範式指南 | 提供條目的要求，依語言轉譯 | 依主文件 03 | -->

### 變更影響

| 變更 | 重跑 | 沿用 |
|---|---|---|
| [CHANGE_1] | [CHANGE_1_RERUN] | [CHANGE_1_KEEP] |
<!-- Example: | 更換框架或框架版本 | 框架規約，以及其下游 | 指南、模組規約、規模規約 | -->
| 憲章新增條目 | 依指導文件的條目分配決定承接的文件，重跑該文件及其下游 | 未承接該條目的文件 |

---

## 04　產出階段與文獻載入

| 產出階段 | 載入的文獻 | 說明 |
|---|---|---|
| [STAGE_1] | [STAGE_1_DOCUMENTS] | [STAGE_1_DESC] |
<!-- Example: | 虛擬碼 | 憲章、指南 | 描述邏輯結構，只需原則與方向上的細則；覆蓋舊版前先做新舊比對 | -->

+ 階段的順序與各階段載入的文獻依主文件 04：產出越抽象，載入越上層。
+ 知識文件不於產出階段載入，與主文件 04 相同。
+ [STAGE_RULE]
<!-- Example: 元件規格對應主文件 01 的虛擬碼，新舊比對與風險評估於此階段進行。 -->
<!-- Condition: 應用概念文件或舊版有階段的對應或規則時保留，每項一個條列；否則刪除此條列，表格的說明欄寫「—」 -->

---

## 05　撰寫規則與範例

撰寫規則與描述範本見指導文件 04 至 06。以下以[EXAMPLE_SCENARIO]為例，說明容易誤寫的地方。
<!-- Condition: 範例不屬於特定情境時，第二句改為「以下說明容易誤寫的地方。」；沒有子章節時刪除第二句 -->

### [WRITING_POINT_1_TITLE]

[WRITING_POINT_1_BODY]
<!-- Example: 指南：條目追溯兩個來源；以應用概念文件的範例說明正確寫法，並以條列說明理由 -->

---

## 06　檢核方式與強制約束

標示 ● 者來自強度為「必須」的條目，屬於強制約束，規約僅能加嚴，不得放寬。

| 檢核項目 | 來源 | 強制 | 方式 |
|---|---|---|---|
| [CHECK_1] | [CHECK_1_SOURCE] | [CHECK_1_MANDATORY] | [CHECK_1_METHOD] |
<!-- Example: | 模組之間沒有依賴循環 | SD-2.8 | ● | 腳本 | ；強制欄只在來源條目的強度為必須，或來源為外部標準等強制約束時標示 ● -->

+ 檢核對象為[CHECK_TARGET]，規約的檢核項目依此判定。
+ [EXTERNAL_FACT_RULE]
<!-- Example: 框架版本的差異等外部事實會隨版本改變，規約不依模型的記憶寫入，列於生成總結供查證。 -->
<!-- Condition: 應用概念文件或舊版提及外部事實 ( 如框架版本、法規、外部標準 ) 時保留；否則刪除此條列，由主文件 05 的共同規則涵蓋 -->

---

## 07　待補的憲章與知識

下列內容在原則字典中尚無完整依據。依主文件 05 與 06，要求只能來自憲章，知識只能寫為實踐；沒有原則可依據的要求不寫入指南，須先補入憲章；指定由知識定義的內容沒有知識條目時，無法指定條目來源、術語來源或定義來源：

| 類型 | 內容 | 現有依據 | 建議補入 | 補入前 |
|---|---|---|---|---|
| [GAP_1_TYPE] | [GAP_1_CONTENT] | [GAP_1_BASIS] | [GAP_1_PROPOSAL] | [GAP_1_INTERIM] |
<!-- Example: | 原則 | 安全編碼，如輸出編碼與注入防禦 | CS-3.2 為知識；CW-5.1 只涵蓋輸入驗證 | 新增原則：撰寫程式時的安全編碼要求 | 以外部資安標準作為強制約束，於規約引用 | -->
<!-- Condition: 沒有待補的項目時，表格改為一句「目前沒有待補的憲章與知識。」 -->
