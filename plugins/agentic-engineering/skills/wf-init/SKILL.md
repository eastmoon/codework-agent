---
name: "wf-init"
description: 依據專案狀態導覽代理工程的建置階段，檢查記憶定義並提示下一步
allowed-tools: Read, Glob, Bash(bash "${CLAUDE_PLUGIN_ROOT}/shell/init-project.sh" *), Bash(bash "${CLAUDE_PLUGIN_ROOT}/shell/definition.sh" *), Bash(bash "${CLAUDE_PLUGIN_ROOT}/shell/memory.sh" *)
user-invocable: true
disable-model-invocation: true
---

## 規範

+ 降低幻覺規範 : `${CLAUDE_PLUGIN_ROOT}/rules/reduce-hallucination.md`
+ 搜尋授權範圍 : `.claude/memory/constitution/`、`.claude/memory/guideline/`、`.claude/memory/convention/`、`.claude/checks/`，僅用於步驟 4 列出檔案名稱，判定定義未填寫的階段是否已有產出；不讀取檔案內容。

---

## 輸入

```text
$ARGUMENTS
```

+ 如果輸入不為空，在繼續操作之前，**必須** 考慮使用者輸入。
+ STAGE_SKIP : 為 {{ARGUMENTS}} 中的 **略過階段**，以 `,` 分隔的階段名稱，去除各名稱前後的空白
  - 若 {{STAGE_SKIP}} 為空 → 不略過任何階段
  - 名稱的檢查於步驟 1 執行
+ STAGE_PROJECT_DIR : `${CLAUDE_PROJECT_DIR}`，專案目錄
+ STAGE_DEFINITION_DIR : `.claude/memory/definition`，記憶定義目錄；定義檔案為 `{{STAGE_DEFINITION_DIR}}/<定義名稱>.md`
+ STAGE_STAGES_PATH : `${CLAUDE_SKILL_DIR}/references/stages.md`，建置階段清單
+ STAGE_INIT_ITEMS_PATH : `${CLAUDE_PLUGIN_ROOT}/skills/workkit-init-project/references/init-items.md`，專案初始化的建置清單
+ STAGE_SHELL_DIR : `${CLAUDE_PLUGIN_ROOT}/shell`，插件腳本目錄
  - STAGE_INIT_SHELL_PATH : `{{STAGE_SHELL_DIR}}/init-project.sh`，專案初始化腳本
  - STAGE_DEFINITION_SHELL_PATH : `{{STAGE_SHELL_DIR}}/definition.sh`，記憶定義狀態腳本
  - STAGE_MEMORY_SHELL_PATH : `{{STAGE_SHELL_DIR}}/memory.sh`，預存記憶腳本

---

## 職責

+ 嚴格遵守以下原則導覽建置階段
  - 不執行階段
    + 不叫用各階段的技能、不派發子代理人；下一步以叫用指令的形式列出，由使用者執行。
  - 唯讀
    + 不建立、修改或刪除任何檔案，包括記憶定義與 `AGENTS.md`。
  - 狀態來自腳本與指定路徑
    + 初始化狀態、定義狀態、預存的目標路徑皆由插件腳本取得。
    + 產出是否存在，僅以定義中宣告的路徑或 {{STAGE_STAGES_PATH}} 指定的預設路徑確認，不推測。
  - 定義檢查
    + 定義狀態為 **不存在**、**待辦標記**、**殘留提示** 其中之一時，視為未填寫，並列出所在行號。
    + **殘留提示** 為只刪除 `TODO(<代號>): ` 前綴、保留範本提示文字的行，例如 `# 憲章名稱`、`` `.claude/memory/constitution/檔名.md` ``。
  - 階段順序固定
    + 下一步為第一個狀態不為 **已完成**、**已完成 ( 定義未記錄 )**、**略過** 的階段。
    + 略過的階段視為已滿足後續階段的前置。
  - 不判斷內容是否過期
    + 產出存在即視為已完成；定義修改後，由使用者自行重新叫用該階段的技能。
  - 審閱提示
    + 列出下一步時，同時列出上一個已完成階段的產出位置，提醒使用者審閱後再執行下一步。
+ 腳本介面 : 腳本由插件提供，不由本技能產生；腳本不讀取標準輸入、不互動詢問、不修改任何檔案
  - `bash "{{STAGE_INIT_SHELL_PATH}}" <項目代號> check "{{STAGE_PROJECT_DIR}}"` : 列印 `exists`、`partial` 或 `missing`。
  - `bash "{{STAGE_DEFINITION_SHELL_PATH}}" status "{{STAGE_PROJECT_DIR}}"` : 每個定義一行，以 Tab 分隔 : 定義名稱、狀態、行號。
    + 狀態為 `missing` ( 不存在 )、`todo` ( 待辦標記 )、`residual` ( 殘留提示 )、`filled` ( 已填寫 ) 其中之一。
    + 行號以 `,` 分隔；`missing`、`filled` 時為空；同時含待辦標記與殘留提示時，狀態為 `todo`，並列出兩者的行號。
  - `bash "{{STAGE_MEMORY_SHELL_PATH}}" resolve <代號>...` : 列出預存與其依賴，以 Tab 分隔 : 代號、種類、名稱、目標路徑、版本。
  - 結束代碼非 0 表示執行失敗或參數錯誤，原因列印於標準錯誤。
+ 輸出格式
  - 於對話中列印階段表、下一步與審閱提示，不寫入檔案。

---

## 步驟

### 1. 解析輸入

+ 讀取建置階段清單 `{{STAGE_STAGES_PATH}}`。
+ STAGE_LIST : 第 1 節階段清單的所有列，每列記錄順序、階段、叫用指令、定義、前置、完成判定。
+ 逐一檢查 {{STAGE_SKIP}} 的名稱：
  - 若不是 {{STAGE_LIST}} 中的階段名稱 → 停止進程 → 列印 `⛔ 略過階段不存在。`，並列出該名稱與可用的階段名稱。
  - 若為 **專案初始化** → 停止進程 → 列印 `⛔ 專案初始化不可略過。`

---

### 2. 檢查專案初始化

+ 讀取建置清單 `{{STAGE_INIT_ITEMS_PATH}}`，取得第 2 節表格的 **代號** 欄。
+ 逐項執行 `bash "{{STAGE_INIT_SHELL_PATH}}" <代號> check "{{STAGE_PROJECT_DIR}}"`。
  - 若結束代碼非 0 → 停止進程 → 列印 `⛔ 專案初始化狀態檢查失敗。`，並列出標準錯誤的內容。
+ STAGE_INIT_PENDING : 狀態不為 `exists` 的項目代號與狀態；皆為 `exists` 時為空。

---

### 3. 檢查定義

+ 執行 `bash "{{STAGE_DEFINITION_SHELL_PATH}}" status "{{STAGE_PROJECT_DIR}}"`。
  - 若結束代碼非 0 → 停止進程 → 列印 `⛔ 記憶定義狀態檢查失敗。`，並列出標準錯誤的內容。
+ STAGE_DEFINITIONS : 每個定義的名稱、狀態與行號。
  - 狀態為 `missing`、`todo`、`residual` → 未填寫；`filled` → 已填寫。

---

### 4. 判定階段狀態

+ 依 {{STAGE_LIST}} 的順序，逐一判定各階段的狀態：
  - 列於 {{STAGE_SKIP}} → **略過**，不再判定。
  - 確認產出 :
    + 專案初始化 : {{STAGE_INIT_PENDING}} 為空 → **已完成**。
    + 完成判定不需要定義內容，或該階段的定義於 {{STAGE_DEFINITIONS}} 為已填寫 → 讀取完成判定所需的定義與檔案，取得產出路徑，以 Glob 確認是否存在；皆存在 → **已完成**。
      - 完成判定需要預存的目標路徑時，執行 `bash "{{STAGE_MEMORY_SHELL_PATH}}" resolve <代號>...`；若結束代碼非 0 → 停止進程 → 列印 `⛔ 預存解析失敗。`，並列出標準錯誤的內容。
    + 完成判定需要定義內容，但定義為未填寫 → 依第 2 節於搜尋授權範圍內列出檔案名稱；有任一檔案 → **已完成 ( 定義未記錄 )**。
  - 未完成的階段 :
    + 前置有任一階段不為已完成、已完成 ( 定義未記錄 ) 或略過 → **等待前置**。
    + 定義為未填寫，且第 3 節未註明該階段可於對話中提供輸入 → **待填寫**。
    + 其餘 → **可執行**；定義未填寫時，註明須於對話中提供輸入。
+ STAGE_STATUS : 每個階段的狀態，以及判定依據 ( 缺少的產出、{{STAGE_INIT_PENDING}}，或判定所依據的路徑 )。
+ STAGE_NEXT : 第一個狀態不為 **已完成**、**已完成 ( 定義未記錄 )**、**略過** 的階段；皆不符合時為空。
+ STAGE_REVIEW : {{STAGE_NEXT}} 之前最後一個狀態為 **已完成** 或 **已完成 ( 定義未記錄 )** 的階段，以及其確認存在的產出路徑；該階段為專案初始化時，產出為建置清單的項目代號。

---

### 5. 列出導覽

+ 階段表 : 依 {{STAGE_STATUS}}，每個階段一列，欄位為階段、狀態、定義狀態、依據。
  - 定義狀態 : 不存在、待辦標記、殘留提示 ( 附行號 )、已填寫；不使用定義的階段為 `—`。
+ 下一步 :
  - {{STAGE_NEXT}} 為空 → 列印 `所有階段皆已完成。`
  - {{STAGE_NEXT}} 為 **可執行** → 以程式碼區塊列出該階段的叫用指令，並列出該階段會讀取的定義路徑 `{{STAGE_DEFINITION_DIR}}/<定義名稱>.md`；須於對話中提供輸入時，依第 3 節列出範例。
  - {{STAGE_NEXT}} 為 **待填寫** → 列出定義路徑 `{{STAGE_DEFINITION_DIR}}/<定義名稱>.md`，讀取該定義並逐一列出待辦標記與殘留提示所在的行號與內容；提示填寫完成後重新叫用本工作流。
+ 審閱提示 : 若 {{STAGE_REVIEW}} 不為空 → 列出該階段與其產出位置，提醒使用者審閱後再執行下一步。

---

### 6. 總結

+ 輸出 `✅ 執行完畢`
