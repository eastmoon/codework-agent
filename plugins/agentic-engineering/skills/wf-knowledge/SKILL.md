---
name: "wf-knowledge"
description: 依據知識定義或指定的來源文件逐章生成多份知識文件，並可勾選複製或改寫預存知識；於專案建立或更新知識文件時使用；需已填寫知識定義或指定來源文件；寫入各章節位於 knowledge/ 目錄的輸出文件與複製的預存知識；只生成單份且已有描述時改用 workkit-generate-knowledge。
allowed-tools: Agent, Bash(bash "${CLAUDE_PLUGIN_ROOT}/shell/memory.sh" *), Bash(bash "${CLAUDE_PLUGIN_ROOT}/shell/definition.sh" *)
user-invocable: true
disable-model-invocation: true
---

## 規範

+ 降低幻覺規範 : `${CLAUDE_PLUGIN_ROOT}/rules/reduce-hallucination.md`

## 輸入

```text
$ARGUMENTS
```

+ 如果輸入不為空，在繼續操作之前，**必須** 考慮使用者輸入。
+ DEFINITION_FILE_PATH : `.claude/memory/definition/knowledge.md`，知識定義
+ DEFINITION_SHELL_PATH : `${CLAUDE_PLUGIN_ROOT}/shell/definition.sh`，記憶定義狀態腳本
+ REQUIREMENT_FILE_PATH : {{ARGUMENTS}} 中指定的路徑；{{ARGUMENTS}} 為空時為 {{DEFINITION_FILE_PATH}}。
  - 若 {{ARGUMENTS}} 不為空，且 {{REQUIREMENT_FILE_PATH}} 為空或檔案不存在 → 停止進程 → 列印 `⛔ 來源文件未被指定。`
+ SAMPLE_LINES : 應忽略的範例章節標題行號，預設為空；執行 `bash "{{DEFINITION_SHELL_PATH}}" status "${CLAUDE_PROJECT_DIR}" knowledge --file "{{REQUIREMENT_FILE_PATH}}"`，依輸出的狀態 ( 第 2 欄 ) 決定：
  - 若結束代碼非 0 → 停止進程 → 列印 `⛔ 知識定義狀態檢查失敗。`，並列出標準錯誤的內容。
  - `missing` → 停止進程 → 列印 `⛔ 知識定義不存在，請執行 workkit-init-project 建立範本，或於對話中指定來源文件。`
  - `empty` ( 沒有勾選預存，範例章節也未編輯 ) → 停止進程 → 列印 `⛔ 知識定義沒有可執行的內容，請勾選預存知識，或填寫範例章節。`
  - `todo`、`residual` ( 有章節只填寫一部分，不論是否勾選預存 ) → 停止進程 → 列印 `⛔ 知識定義的章節尚未填寫完成。`，並說明未填寫的部分：
    + 執行 `bash "{{DEFINITION_SHELL_PATH}}" detail "${CLAUDE_PROJECT_DIR}" knowledge --file "{{REQUIREMENT_FILE_PATH}}"`，每行以 Tab 分隔行號、章節、段落、類型、項目、目前內容。
    + 依章節分組，以表格逐一列出所有項目的行號、段落、項目、原因與目前內容，不省略；原因依類型為 `todo` : 仍為待辦標記、`residual` : 只刪除待辦標記，提示文字尚未取代、`blank` : 沒有內容、`absent` : 缺少此欄位。
    + 提示：補齊後重新執行；不需要該章節時刪除整個章節；只需複製預存時可改用 `/agentic-engineering:workkit-select-preset`。
  - `sample` ( 已勾選預存或有填寫完成的章節，其餘為未編輯的範例 ) → {{SAMPLE_LINES}} 為輸出的行號 ( 第 3 欄 )，繼續執行。
  - `filled` ( 沒有未填寫的項目，也沒有未編輯的範例 ) → 繼續執行；不論是否勾選預存。
+ PROJECT_DIR : `${CLAUDE_PROJECT_DIR}`
+ MEMORY_SHELL_PATH : `${CLAUDE_PLUGIN_ROOT}/shell/memory.sh`，預存記憶腳本

## 來源文件格式

+ 預存選用 : 第一個一級標題之前的 `+ 預存知識 :` 勾選區塊，每個項目為 `- [ ] <名稱> ( <代號> )`，`[x]` 或 `[X]` 為勾選；項目可依領域分組，列於領域行 `- <領域名稱>` 之下，領域行不是項目；勾選的預存知識原樣複製至專案記憶。
+ 每個章節以一級標題 `# [章節名稱]` 開始，至下一個一級標題之前為止；一個章節生成一份知識文件。
+ 章節內以二級標題區分段落 ( 例如 `## 宣告`、`## 知識` )，段落內容與 **知識生成** 技能的輸入格式相同。
+ 基礎 : 章節的 `## 宣告` 可加入 `+ 基礎 : 預存 <代號>`，以該預存知識為基礎改寫；`## 知識` 描述要修正、補充或收斂的內容。
+ 第一個一級標題之前的內容，除預存選用外，不予執行。

## 宣告

+ 知識生成 : 技能 `agentic-engineering:workkit-generate-knowledge`

---

## 任務

### 1. 解析來源文件

+ 讀取 `{{REQUIREMENT_FILE_PATH}}`，依 **來源文件格式** 取得預存選用與章節。
  - 忽略標題行號列於 {{SAMPLE_LINES}} 的章節，不列為章節、不生成文件，亦不修改來源文件。
+ PRESET_SELECTED : 預存選用中勾選項目的識別，為代號加上種類前綴 `knowledge/<代號>`。
+ 若未找到任何章節，且 {{PRESET_SELECTED}} 為空 → 停止進程 → 列印 `⛔ 來源文件未包含任何章節或勾選的預存知識；不使用知識文件時無須執行本工作流。`
+ 逐一確認各章節：
  - OUTPUT_FILE_PATH : 章節中的 **輸出文件** 路徑。
  - 若任一章節的 {{OUTPUT_FILE_PATH}} 為空 → 停止進程 → 列印 `⛔ 章節未指定輸出文件。`，並列出該章節名稱。
  - 若任一章節的 {{OUTPUT_FILE_PATH}} 路徑中沒有名稱為 `knowledge` 的目錄 → 停止進程 → 列印 `⛔ 知識文件須位於 knowledge/ 目錄。`，並列出該章節名稱與路徑。
  - BASE_CODE : 章節中 **基礎** 的預存代號；未宣告時為空。
  - BASE_REF : {{BASE_CODE}} 不為空時為 `knowledge/{{BASE_CODE}}`；否則為空。

### 2. 解析預存

+ 若 {{PRESET_SELECTED}} 與所有章節的 {{BASE_CODE}} 皆為空 → 略過本步驟。
+ 對每個不為空的 {{BASE_REF}} 執行 `bash "{{MEMORY_SHELL_PATH}}" info <識別>`，取得名稱、版本。
  - 若結束代碼非 0 → 停止進程 → 列印 `⛔ 預存知識不存在。`，並列出該章節名稱與代號。
+ PRESET_COPY : 執行 `bash "{{MEMORY_SHELL_PATH}}" resolve <識別>...` 的結果，識別為 {{PRESET_SELECTED}} 與所有 {{BASE_REF}}；結果中僅作為基礎、未被勾選的識別不列入。
  - 若結束代碼非 0 → 停止進程 → 列印 `⛔ 預存目錄解析失敗。`，並列出標準錯誤的內容。
  - 未被勾選、因依賴加入的項目，來源標示為「依賴」；其餘標示為「勾選」。

### 3. 人工審閱

+ 列出執行計畫：
  - 預存複製 : {{PRESET_COPY}} 每個項目一列：識別、名稱、版本、目標路徑、來源、動作 ( 目標已存在為「略過」，否則為「複製」 )。
  - 章節生成 : 每個章節一列：章節名稱、{{OUTPUT_FILE_PATH}}、基礎 ( 預存代號與版本，未宣告時為「無」 )、動作 ( 檔案已存在為「覆寫」，否則為「新建」 )。
  - 若 {{SAMPLE_LINES}} 不為空 → 註明已忽略未編輯的範例章節及其行號。
+ 詢問使用者是否依此計畫執行，並等待回覆。
  - 若使用者未明確同意 → 停止進程 → 列印 `⛔ 使用者取消執行。`

### 4. 複製預存

+ 若 {{PRESET_COPY}} 不為空 → 執行 `bash "{{MEMORY_SHELL_PATH}}" copy "{{PROJECT_DIR}}" <識別>...`，識別為 {{PRESET_COPY}} 的所有識別。
  - 若結束代碼非 0 → 停止進程 → 列印 `⛔ 預存複製失敗。`，並列出標準錯誤的內容。

### 5. 逐章執行

+ 依序對各章節執行：
  - 若 {{BASE_CODE}} 不為空 → 執行 `bash "{{MEMORY_SHELL_PATH}}" seed "{{PROJECT_DIR}}" {{BASE_REF}} "{{OUTPUT_FILE_PATH}}"`，將預存知識複製為輸出文件，作為知識生成的舊版基礎；輸出文件已存在時腳本略過，以既有內容為基礎。
    + 若結束代碼非 0 → 該章節記為失敗，列出標準錯誤的內容，處理下一個章節。
  - REQUIREMENT_DESC : 章節內容，不含一級標題行與 **基礎** 行。
    + 若 {{BASE_CODE}} 不為空 → 於 `## 知識` 末尾加入 `+ 治理記錄 : 於治理段落記錄本知識文件以預存 **<名稱>** ( <代號> ) v<版本> 為基礎。`
  - 啟動一個 Subagent，由 Subagent 以 Skill 工具叫用 **知識生成** 技能，並以 **REQUIREMENT_DESC** 為技能參數。
    + Subagent 不可以讀檔方式載入技能內容，以確保技能內的路徑變數被正確替換。
  - 待該 Subagent 回報後，才處理下一個章節。

### 6. 總結

+ 列出預存複製的結果 ( 複製或略過 )。
+ 列出各章節的 {{OUTPUT_FILE_PATH}}、基礎與執行結果 ( 完成或失敗 )。
+ 列出各 Subagent 回報的待辦標記，供使用者後續補齊。
+ 列出各 Subagent 回報的未寫入要求，並提示這些內容屬於原則，須寫入憲章。
+ 提示知識文件須於指南定義或規約定義的參考文件指名才會使用；複製或生成的知識文件尚未被引用時，將其路徑加入需要的指南或規約章節。

---
