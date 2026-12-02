---
name: "workkit-inspect-project"
description: 依據檢核清單檢視專案初始化、記憶定義與各建置階段的產出，列出檢核結果與依階段排列的建議動作；於使用者要求檢查專案狀態、詢問下一步，或完成某個建置階段時使用；僅寫入快取；建立或補齊專案結構時改用 workkit-init-project。
allowed-tools: Read, Glob, Write, Bash(bash "${CLAUDE_PLUGIN_ROOT}/shell/init-project.sh" *), Bash(bash "${CLAUDE_PLUGIN_ROOT}/shell/definition.sh" *), Bash(bash "${CLAUDE_PLUGIN_ROOT}/shell/memory.sh" *)
user-invocable: true
disable-model-invocation: false
---

## 規範

+ 降低幻覺規範 : `${CLAUDE_PLUGIN_ROOT}/rules/reduce-hallucination.md`
+ 搜尋授權範圍 : `.claude/memory/constitution/`、`.claude/memory/guideline/`、`.claude/memory/convention/`、`.claude/checks/`，僅用於步驟 3 列出檔案名稱，判定定義未填寫的階段是否已有產出；不讀取檔案內容。

---

## 輸入

```text
$ARGUMENTS
```

+ 如果輸入不為空，在繼續操作之前，**必須** 考慮使用者輸入。
+ INSPECT_SKIP : 為 {{ARGUMENTS}} 中的 **略過階段**，以 `,` 分隔的階段名稱，去除各名稱前後的空白
  - 若 {{INSPECT_SKIP}} 為空 → 不略過任何階段
  - 名稱的檢查於步驟 1 執行
+ INSPECT_PROJECT_DIR : `${CLAUDE_PROJECT_DIR}`，專案目錄；檢視對象為專案本身，無檢視文件欄位
+ INSPECT_CHECKLIST_PATH : `${CLAUDE_SKILL_DIR}/checklist.md`，檢核清單
+ INSPECT_INIT_ITEMS_PATH : `${CLAUDE_PLUGIN_ROOT}/skills/workkit-init-project/references/init-items.md`，專案初始化的建置清單
+ INSPECT_DEFINITION_DIR : `.claude/memory/definition`，記憶定義目錄；定義檔案為 `{{INSPECT_DEFINITION_DIR}}/<定義名稱>.md`
+ INSPECT_SHELL_DIR : `${CLAUDE_PLUGIN_ROOT}/shell`，插件腳本目錄
  - INSPECT_INIT_SHELL_PATH : `{{INSPECT_SHELL_DIR}}/init-project.sh`，專案初始化腳本
  - INSPECT_DEFINITION_SHELL_PATH : `{{INSPECT_SHELL_DIR}}/definition.sh`，記憶定義狀態腳本
  - INSPECT_MEMORY_SHELL_PATH : `{{INSPECT_SHELL_DIR}}/memory.sh`，預存記憶腳本
+ INSPECT_SKILL_NAME : `${CLAUDE_SKILL_DIR}` 的最後一層目錄名稱，轉為小寫，`a-z`、`0-9` 以外的字元改為 `-`，並去除首尾的 `-`
+ INSPECT_CACHE_DIR : `${CLAUDE_PROJECT_DIR}/.claude/cache/{{INSPECT_SKILL_NAME}}`，路徑分隔符號統一為 `/`
  - INSPECT_PROMPT_PATH : `{{INSPECT_CACHE_DIR}}/prompt.md`，存放本次的完整輸入 {{ARGUMENTS}}
  - INSPECT_RESULT_PATH : `{{INSPECT_CACHE_DIR}}/result.md`，檢核結果與建議動作

---

## 職責

+ 只依檢核清單逐條檢核 {{INSPECT_PROJECT_DIR}} 的建置狀態，不新增清單以外的檢核
  - 檢核項目語意不明 → 標記為 **不適用**，並於說明註明原因，不自行擴張解釋
+ 每條檢核結果必須指出依據的位置，為檔案路徑、行號或腳本輸出
+ 判定來自腳本與指定路徑
  - 初始化狀態、定義狀態、預存的目標路徑皆由插件腳本取得。
  - 產出是否存在，僅以定義宣告的路徑或 {{INSPECT_CHECKLIST_PATH}} 指定的預設路徑確認，不推測。
+ 定義檢查
  - 定義狀態為 `missing`、`todo`、`residual` 其中之一時為 **未通過**，說明列出狀態與行號。
  - `residual` 為只刪除 `TODO(<代號>): ` 前綴、保留範本提示文字的行。
+ 略過的階段
  - 該階段的定義與產出項目標記為 **不適用**，說明為「使用者略過」。
  - 略過的階段視為已滿足後續階段的前置。
+ 不判斷內容是否過期
  - 產出存在即為通過；文獻依賴與版本比對不在檢核範圍。
+ 不修改、不執行
  - 不建立、修改或刪除 {{INSPECT_CACHE_DIR}} 以外的檔案。
  - 不叫用其他技能、不派發子代理人；各階段的技能由使用者以指令叫用。
+ 階段對照 : 建議動作依下表的順序與前置排列；**提示詞欄位** 為叫用指令之後帶入的欄位

| 順序 | 階段 | 叫用指令 | 定義 | 前置 | 定義項目 | 產出項目 | 提示詞欄位 |
|---|---|---|---|---|---|---|---|
| 1 | 專案初始化 | `/agentic-engineering:workkit-init-project` | — | — | — | C1.1 | `+ 建置項目 :` 為 C1.1 未通過的項目代號，以 `, ` 分隔 |
| 2 | 架構記憶 | `/agentic-engineering:workkit-generate-architecture` | `architecture` | 1 | C2.1 | C3.1 | 定義已填寫時無；定義未填寫時為空欄位 `+ 專案類型 :`、`+ 架構描述 :` |
| 3 | 憲章 | `/agentic-engineering:wf-constitution` | `constitution` | 2 | C2.2 | C3.2 | 無 |
| 4 | 指南 | `/agentic-engineering:wf-guideline` | `guideline` | 3 | C2.3 | C3.3 | 無 |
| 5 | 規約 | `/agentic-engineering:wf-convention` | `convention` | 4 | C2.4 | C3.4 | 無 |
| 6 | 規約檢查 | `/agentic-engineering:workkit-generate-checks` | `checks` | 5 | C2.5 | C3.5 | 定義已填寫時，每個缺少 `manifest.txt` 的章節一則，`+ 規約文件 :` 為該章節的規約文件路徑；定義未填寫時無 |

+ 腳本介面 : 腳本由插件提供，不由本技能產生；腳本不讀取標準輸入、不互動詢問、不修改任何檔案；結束代碼非 0 表示執行失敗或參數錯誤，原因列印於標準錯誤
  - `bash "{{INSPECT_INIT_SHELL_PATH}}" <項目代號> check "{{INSPECT_PROJECT_DIR}}"` : 列印 `exists`、`partial` 或 `missing`。
  - `bash "{{INSPECT_DEFINITION_SHELL_PATH}}" status "{{INSPECT_PROJECT_DIR}}"` : 每個定義一行，以 Tab 分隔 : 定義名稱、狀態 ( `missing`、`todo`、`residual`、`filled` )、行號 ( 以 `,` 分隔 )。
  - `bash "{{INSPECT_MEMORY_SHELL_PATH}}" resolve <代號>...` : 列出預存與其依賴，以 Tab 分隔 : 代號、種類、名稱、目標路徑、版本。
+ 輸出格式
  - {{INSPECT_RESULT_PATH}} 依序分為 `## 建議動作` 與 `## 檢核結果` 兩個章節，為完整內容。
  - 對話中僅列印建議動作、總結與完整內容的位置；檢核結果表只寫入 {{INSPECT_RESULT_PATH}}。
  - 建議動作 :
    + 每個未完成的階段一個標題 `### <順序>. <階段> ( <狀態> )`，狀態為 **下一步** 或 **前置完成後執行**；已完成與略過的階段不列出。
    + 須先填寫的定義，以條列列出定義路徑與待辦標記、殘留提示的行號與內容，不放入程式碼區塊。
    + 提示詞以 `markdown` 程式碼區塊呈現，每個區塊只含一個叫用指令與其欄位，可直接複製送出。
    + 提示詞只帶入步驟 2、步驟 3 取得的值，不推測；需由使用者填寫的空欄位，於區塊上方註明。
    + 不需叫用技能的事項 ( C1.2、定義未記錄 ) 列於 `### 其他提示`，以條列呈現，不含提示詞。
    + 最後一則為 `### 完成後重新檢視`，提示詞為本技能的叫用指令。
  - 檢核結果 : 表格 `| 編號 | 檢核項目 | 結果 | 位置 | 說明 |`，結果為 `✅ 通過`、`❌ 未通過`、`➖ 不適用` 其中之一。

---

## 步驟

### 1. 解析輸入

+ 逐一檢查 {{INSPECT_SKIP}} 的名稱：
  - 若不是 **階段對照** 中的階段名稱 → 停止進程 → 列印 `⛔ 略過階段不存在。`，並列出該名稱與可用的階段名稱。
  - 若為 **專案初始化** → 停止進程 → 列印 `⛔ 專案初始化不可略過。`

---

### 2. 取得專案狀態

+ 讀取建置清單 `{{INSPECT_INIT_ITEMS_PATH}}`，取得第 2 節表格的 **代號** 欄。
+ 逐項執行 `bash "{{INSPECT_INIT_SHELL_PATH}}" <代號> check "{{INSPECT_PROJECT_DIR}}"`。
+ INSPECT_INIT_STATUS : 每個項目代號與其狀態。
+ 執行 `bash "{{INSPECT_DEFINITION_SHELL_PATH}}" status "{{INSPECT_PROJECT_DIR}}"`。
+ INSPECT_DEFINITIONS : 每個定義的名稱、狀態與行號。
+ 任一腳本結束代碼非 0 → 停止進程 → 列印 `⛔ 專案狀態檢查失敗。`，並列出執行的指令與標準錯誤的內容。

---

### 3. 逐條檢核

+ 讀取檢核清單 `{{INSPECT_CHECKLIST_PATH}}`，辨識每個檢核項目與其編號。
+ 依檢核清單的順序逐條檢核，結果為以下其一：
  - `✅ 通過`
  - `❌ 未通過` : 於說明寫明不符合之處。
  - `➖ 不適用` : 所屬階段列於 {{INSPECT_SKIP}}，或檢核項目語意不明。
+ C1.1 依 {{INSPECT_INIT_STATUS}} 判定；C1.2 讀取 `README.md` 與 `AGENTS.md`，依檢核清單判定；C2 依 {{INSPECT_DEFINITIONS}} 判定。
+ C3 的產出項目 :
  - 需要定義內容，且定義於 {{INSPECT_DEFINITIONS}} 為 `filled` → 依檢核清單讀取定義取得產出路徑，以 Glob 確認是否存在。
    + 需要預存的目標路徑時，執行 `bash "{{INSPECT_MEMORY_SHELL_PATH}}" resolve <代號>...`；若結束代碼非 0 → 停止進程 → 列印 `⛔ 預存解析失敗。`，並列出標準錯誤的內容。
  - 需要定義內容，但定義不為 `filled` → 依檢核清單的判定，於搜尋授權範圍內列出檔案名稱。
  - 不需要定義內容 → 依檢核清單指定的路徑確認是否存在。
+ INSPECT_RESULTS : 每個檢核項目的編號、檢核項目、結果、位置、說明。

---

### 4. 整理建議動作

+ 依 **階段對照** 的順序，為產出項目未通過的階段 ( 略過的階段除外 ) 各整理一則建議動作：
  - 狀態 : 前置皆為通過或略過的第一個階段為 **下一步**；其餘為 **前置完成後執行**。
  - 定義項目未通過，且該階段須讀取定義 → 先列出定義路徑 `{{INSPECT_DEFINITION_DIR}}/<定義名稱>.md`，讀取該定義並逐一列出待辦標記與殘留提示所在的行號與內容。
  - 提示詞 : 第一行為叫用指令，其後依 **階段對照** 的 **提示詞欄位** 帶入：
    + 專案初始化 : `+ 建置項目 :` 為 C1.1 未通過的項目代號。
    + 架構記憶 : 定義已填寫 → 只有叫用指令；定義未填寫 → 加上空欄位 `+ 專案類型 :`、`+ 架構描述 :`，並於區塊上方註明「可先填寫定義，或填寫下方欄位後送出」。
    + 憲章、指南、規約 : 只有叫用指令，由各技能讀取定義。
    + 規約檢查 : 定義已填寫 → 每個缺少 `manifest.txt` 的章節各一則提示詞，`+ 規約文件 :` 為該章節的規約文件路徑；定義未填寫 → 只有叫用指令。
+ 其他提示 :
  - C1.2 未通過 → 列出含待辦標記的檔案、行號與內容，提示直接編輯補齊專案簡介；不影響後續階段的前置判定。
  - 產出項目通過但定義項目未通過 → 註明產出可能以對話輸入生成；若日後需以定義重新生成，須先補齊定義。
+ 完成後重新檢視 : 提示詞為 `/agentic-engineering:workkit-inspect-project`；{{INSPECT_SKIP}} 不為空時，加上 `+ 略過階段 :` 並帶入 {{INSPECT_SKIP}}。
+ INSPECT_ACTIONS : 依 **輸出格式** 整理的建議動作，含各階段的提示詞、其他提示與重新檢視。

---

### 5. 輸出

+ 依 **輸出格式** 整理 {{INSPECT_ACTIONS}} 與 {{INSPECT_RESULTS}}。
+ 若 `{{INSPECT_CACHE_DIR}}` 目錄不存在 → 以寫入工具建立 `{{INSPECT_CACHE_DIR}}` 目錄
+ 將完整輸入 {{ARGUMENTS}} 原樣寫入 `{{INSPECT_PROMPT_PATH}}`，覆蓋原本內容。
+ 將 `## 建議動作` 與 `## 檢核結果` 兩個章節依序寫入 `{{INSPECT_RESULT_PATH}}`，覆蓋原本內容。

---

### 6. 總結

+ 列印 `## 建議動作` 的內容，與 {{INSPECT_RESULT_PATH}} 中的建議動作相同。
+ 列印通過、未通過、不適用的項目數；若所有項目皆為通過或不適用 → 列印 `所有階段皆已完成。`
+ 列印完整內容的位置 `{{INSPECT_RESULT_PATH}}`，註明檢核結果表位於該檔案。
+ 輸出 `✅ 執行完畢`
