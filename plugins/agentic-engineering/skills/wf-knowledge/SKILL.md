---
name: "wf-knowledge"
description: 依據知識定義或指定的來源文件逐章生成多份知識文件；於專案建立或更新知識文件時使用；需已填寫知識定義或指定來源文件；寫入各章節位於 knowledge/ 目錄的輸出文件；只生成單份且已有描述時改用 workkit-generate-knowledge。
allowed-tools: Agent, Bash(bash "${CLAUDE_PLUGIN_ROOT}/shell/definition.sh" *)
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
+ REQUIREMENT_FILE_PATH : {{ARGUMENTS}} 中指定的路徑。
  - 若 {{ARGUMENTS}} 為空 → {{REQUIREMENT_FILE_PATH}} 為 {{DEFINITION_FILE_PATH}}，並執行 `bash "{{DEFINITION_SHELL_PATH}}" status "${CLAUDE_PROJECT_DIR}" knowledge` 取得定義狀態
    + 若結束代碼非 0 → 停止進程 → 列印 `⛔ 知識定義狀態檢查失敗。`，並列出標準錯誤的內容。
    + 若狀態為 `missing` → 停止進程 → 列印 `⛔ 知識定義不存在，請執行 workkit-init-project 建立範本，或於對話中指定來源文件。`
    + 若狀態為 `todo` → 停止進程 → 列印 `⛔ 知識定義尚未完成。`，並依輸出的行號逐一列出所在的行號與內容。
    + 若狀態為 `residual` → 停止進程 → 列印 `⛔ 知識定義仍有範本提示文字。`，並依輸出的行號逐一列出所在的行號與內容；提示填寫時須連同提示文字一併取代。
  - 若 {{ARGUMENTS}} 不為空，且 {{REQUIREMENT_FILE_PATH}} 為空或檔案不存在 → 停止進程 → 列印 `⛔ 來源文件未被指定。`

## 來源文件格式

+ 每個章節以一級標題 `# [章節名稱]` 開始，至下一個一級標題之前為止；一個章節生成一份知識文件。
+ 章節內以二級標題區分段落 ( 例如 `## 宣告`、`## 知識` )，段落內容與 **知識生成** 技能的輸入格式相同。
+ 第一個一級標題之前的內容不屬於任何章節，不予執行。

## 宣告

+ 知識生成 : 技能 `agentic-engineering:workkit-generate-knowledge`

---

## 任務

### 1. 解析來源文件

+ 讀取 `{{REQUIREMENT_FILE_PATH}}`，依 **來源文件格式** 取得章節。
+ 若未找到任何章節 → 停止進程 → 列印 `⛔ 來源文件未包含任何章節；不使用知識文件時無須執行本工作流。`
+ 逐一確認各章節：
  - OUTPUT_FILE_PATH : 章節中的 **輸出文件** 路徑。
  - 若任一章節的 {{OUTPUT_FILE_PATH}} 為空 → 停止進程 → 列印 `⛔ 章節未指定輸出文件。`，並列出該章節名稱。
  - 若任一章節的 {{OUTPUT_FILE_PATH}} 路徑中沒有名稱為 `knowledge` 的目錄 → 停止進程 → 列印 `⛔ 知識文件須位於 knowledge/ 目錄。`，並列出該章節名稱與路徑。

### 2. 人工審閱

+ 列出執行計畫：每個章節一列：章節名稱、{{OUTPUT_FILE_PATH}}、動作 ( 檔案已存在為「覆寫」，否則為「新建」 )。
+ 詢問使用者是否依此計畫執行，並等待回覆。
  - 若使用者未明確同意 → 停止進程 → 列印 `⛔ 使用者取消執行。`

### 3. 逐章執行

+ 依序對各章節執行：
  - REQUIREMENT_DESC : 章節內容，不含一級標題行。
  - 啟動一個 Subagent，由 Subagent 以 Skill 工具叫用 **知識生成** 技能，並以 **REQUIREMENT_DESC** 為技能參數。
    + Subagent 不可以讀檔方式載入技能內容，以確保技能內的路徑變數被正確替換。
  - 待該 Subagent 回報後，才處理下一個章節。

### 4. 總結

+ 列出各章節的 {{OUTPUT_FILE_PATH}} 與執行結果 ( 完成或失敗 )。
+ 列出各 Subagent 回報的待辦標記，供使用者後續補齊。
+ 列出各 Subagent 回報的未寫入要求，並提示這些內容屬於原則，須寫入憲章。

---
