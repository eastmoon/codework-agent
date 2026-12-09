---
name: "wf-preset-agentic-engineering-memory"
description: 依據來源文件逐章生成代理工程插件的預存憲章、指南或知識，並重新彙整預存目錄；於本 repo 新增或更新預存時使用；需指定種類與來源文件，並已安裝與本 repo 版本一致的 agentic-engineering 插件；寫入插件 memory/ 下的預存文獻與 catalog.md；於專案中生成憲章、指南或知識文件時改用 wf-constitution、wf-guideline 或 wf-knowledge。
allowed-tools: Read, Agent, Bash(bash ".claude/scripts/preset.sh" *)
user-invocable: true
disable-model-invocation: true
---

## 規範

+ 降低幻覺規範 : `plugins/agentic-engineering/rules/reduce-hallucination.md`

## 輸入

```text
$ARGUMENTS
```

+ 如果使用者輸入為空 → 停止進程 → 列印 `⛔ 對話輸入不能為空。`
+ 如果輸入不為空，在繼續操作之前，**必須** 考慮使用者輸入。
+ PRESET_KIND : 為 {{ARGUMENTS}} 中的 **種類**，可為 `憲章`、`指南` 或 `知識`
  - 若 {{PRESET_KIND}} 為空或不在上述範圍 → 停止進程 → 列印 `⛔ 種類須為憲章、指南或知識。`
+ SOURCE_FILE_PATH : 為 {{ARGUMENTS}} 中的 **來源文件** 路徑
  - 若 {{SOURCE_FILE_PATH}} 為空或檔案不存在 → 停止進程 → 列印 `⛔ 來源文件未被指定。`
+ MEMORY_DIR : `plugins/agentic-engineering/memory`，預存目錄
+ CATALOG_PATH : `{{MEMORY_DIR}}/catalog.md`，預存目錄清單
+ CATALOG_PROMPT_PATH : `${CLAUDE_SKILL_DIR}/catalog-prompt.md`，預存目錄清單的彙整提示詞
+ PRESET_SHELL_PATH : `.claude/scripts/preset.sh`，預存維護腳本
+ KIND_DIR : {{PRESET_KIND}} 為憲章時為 `constitution`，為指南時為 `guideline`，為知識時為 `knowledge`
+ GENERATOR : {{PRESET_KIND}} 為憲章時為技能 `agentic-engineering:workkit-generate-constitution`，為指南時為技能 `agentic-engineering:workkit-generate-guideline`，為知識時為技能 `agentic-engineering:workkit-generate-knowledge`

## 來源文件格式

+ 每個章節以一級標題 `# [章節名稱]` 開始，至下一個一級標題之前為止；一個章節生成一份預存。
+ 章節格式與生成技能的輸入格式相同；`## 宣告` 的 **輸出文件** 須為 `{{MEMORY_DIR}}/{{KIND_DIR}}/<代號>.md`，檔名即為預存代號。
+ 指南章節的 `## 參考文件` 只能列出預存憲章或預存知識，路徑為 `{{MEMORY_DIR}}/constitution/<代號>.md` 或 `{{MEMORY_DIR}}/knowledge/<代號>.md`，使依賴可隨預存指南一併複製；預存知識須先以種類 `知識` 生成。
+ 知識章節的 `## 知識` 可逐字列出來源文件路徑 ( 如原則字典 )，由知識生成技能讀取；來源文件不是預存，不列為依據。
+ 第一個一級標題之前的內容不屬於任何章節，不予執行。

---

## 任務

### 1. 解析章節

+ 讀取 `{{SOURCE_FILE_PATH}}`，依 **來源文件格式** 切分章節。
  - 若未找到任何章節 → 停止進程 → 列印 `⛔ 來源文件未包含任何章節。`
+ 讀取 `{{CATALOG_PATH}}`，取得已登記的代號與種類。
+ 逐一確認各章節：
  - OUTPUT_FILE_PATH : 章節宣告中的 **輸出文件** 路徑；去除包住路徑的反引號，路徑分隔符號統一為 `/`，並去除開頭的 `./`。
    + 若為空 → 停止進程 → 列印 `⛔ 章節未指定輸出文件。`，並列出該章節名稱。
    + 若不是 `{{MEMORY_DIR}}/{{KIND_DIR}}/` 下的 `.md` 檔案 ( 不含子目錄 ) → 停止進程 → 列印 `⛔ 輸出文件須位於預存目錄。`，並列出該章節名稱與路徑。
  - PRESET_CODE : {{OUTPUT_FILE_PATH}} 的檔名，不含副檔名。
    + 若不符合小寫英數與 `-` 的組合 → 停止進程 → 列印 `⛔ 代號格式錯誤。`，並列出該章節名稱與代號。
    + 若與來源文件中其他章節重複 → 停止進程 → 列印 `⛔ 代號重複。`，並列出代號。
    + 若已於 {{CATALOG_PATH}} 登記為其他種類 → 停止進程 → 列印 `⛔ 代號已被其他種類使用。`，並列出代號。
  - DEPENDS ( 僅指南 ) : 章節 **參考文件** 中被 **詮釋指南** 指名的檔案，其一級標題的文字，依參考文件的順序列出，憲章在前、知識在後；與指南生成技能寫入的文獻依據規則相同。無被指名的參考文件時為空。
    + 指名 : **詮釋指南** 中出現與 **參考文件** 所列名稱相同的文字。
    + 若參考文件不在 `{{MEMORY_DIR}}/constitution/` 或 `{{MEMORY_DIR}}/knowledge/` 下 → 停止進程 → 列印 `⛔ 預存指南只能參考預存憲章或預存知識。`，並列出該章節名稱與路徑。
    + 若參考文件指向的預存憲章或預存知識檔案不存在 → 停止進程 → 列印 `⛔ 參考的預存憲章或知識不存在。`，並列出該章節名稱與路徑。

### 2. 人工審閱

+ 列出執行計畫，每個章節一列：章節名稱、{{PRESET_CODE}}、{{OUTPUT_FILE_PATH}}、動作 ( 檔案已存在為「覆寫，須遞增文獻版本」，否則為「新建」 )、依據 ( 僅指南，列出 {{DEPENDS}} )。
+ 詢問使用者是否依此計畫執行，並等待回覆。
  - 若使用者未明確同意 → 停止進程 → 列印 `⛔ 使用者取消執行。`

### 3. 逐章生成

+ 依序對各章節執行：
  - REQUIREMENT_DESC : 章節內容，不含一級標題行。
  - 啟動一個 Subagent，由 Subagent 以 Skill 工具叫用 {{GENERATOR}}，並以 **REQUIREMENT_DESC** 為技能參數。
    + Subagent 不可以讀檔方式載入技能內容，以確保技能內的路徑變數被正確替換。
    + 寫入預存目錄後，專案掛勾會檢查格式並回饋問題；Subagent 依回饋修正標題與版本行。指南的 `+ 依據 :` 行由生成技能寫入、由後處理校正，Subagent 不得為通過檢查而增刪其中的名稱，亦不得填入待辦標記的值。
    + Subagent 回報時一併列出生成技能總結中的待辦標記，以及知識生成的未寫入要求、指南生成未寫入的知識條目。
  - 待該 Subagent 回報後，才處理下一個章節。

### 4. 後處理

+ 對 {{DEPENDS}} 不為空的指南執行 `bash "{{PRESET_SHELL_PATH}}" annotate "{{OUTPUT_FILE_PATH}}" <依據名稱>...`，以 {{DEPENDS}} 取代生成技能寫入的 `+ 依據 :` 行；生成技能未寫入時 ( 如已安裝的插件版本較舊 )，於一級標題後補寫。
  - 若結束代碼非 0 → 列出標準錯誤的內容，該章節記為失敗。
  - 若取代前的名稱與 {{DEPENDS}} 不同 → 於總結列出兩者，供使用者確認參考文件與詮釋指南的指名。
+ 執行 `bash "{{PRESET_SHELL_PATH}}" validate <所有 {{OUTPUT_FILE_PATH}}>`。
  - 若結束代碼非 0 → 列出所有問題 → 停止進程 → 列印 `⛔ 預存格式檢查未通過，未彙整目錄。`

### 5. 彙整目錄

+ 讀取彙整提示詞 `{{CATALOG_PROMPT_PATH}}`，依其內容重寫 `{{CATALOG_PATH}}` 的表格。
  - 依提示詞的規則停止時 → 列出問題 → 停止進程 → 列印 `⛔ 預存目錄彙整失敗。`

### 6. 總結

+ 列出各章節的 {{OUTPUT_FILE_PATH}} 與執行結果 ( 新建、覆寫或失敗 )。
+ 列出預存目錄新增、移除與變更的列。
+ 列出各 Subagent 回報的待辦標記，供使用者審閱時補齊。
+ 若有知識生成回報的未寫入要求，逐一列出，並提示這些內容屬於原則，須寫入預存憲章。
+ 若有指南生成回報因無規範條目可依據而未寫入的知識條目，逐一列出，並提示先補入預存憲章再重新生成。
+ 提醒使用者：
  - 審閱生成的預存內容後再提交。
  - 依根目錄 README 的插件版本管理，遞增 `plugins/agentic-engineering/.claude-plugin/plugin.json` 的 `version`。
+ 輸出 `✅ 執行完畢`

---
