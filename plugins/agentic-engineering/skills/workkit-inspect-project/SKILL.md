---
name: "workkit-inspect-project"
description: 依據檢核清單以插件腳本檢視專案初始化、記憶定義與各建置階段的產出，列出建議動作與檢核結果；於使用者要求檢查專案狀態、詢問下一步，或完成某個建置階段時使用；僅寫入快取；建立或補齊專案結構時改用 workkit-init-project。
allowed-tools: Bash(bash "${CLAUDE_PLUGIN_ROOT}/shell/inspect.sh" *)
user-invocable: true
disable-model-invocation: false
context: fork
---

## 規範

+ 降低幻覺規範 : `${CLAUDE_PLUGIN_ROOT}/rules/reduce-hallucination.md`

---

## 輸入

```text
$ARGUMENTS
```

+ 本技能沒有輸入欄位；{{ARGUMENTS}} 不影響檢視結果。
+ INSPECT_PROJECT_DIR : `${CLAUDE_PROJECT_DIR}`，專案目錄
+ INSPECT_SHELL_PATH : `${CLAUDE_PLUGIN_ROOT}/shell/inspect.sh`，專案檢視腳本
+ INSPECT_CHECKLIST_PATH : `${CLAUDE_SKILL_DIR}/checklist.md`，檢核清單，為 {{INSPECT_SHELL_PATH}} 的判定規格
+ INSPECT_RESULT_PATH : `.claude/cache/workkit-inspect-project/result.md`，相對於專案目錄，存放完整內容
+ INSPECT_OUTPUT : 技能載入時預先執行腳本的標準輸出，內容如下

!`bash "${CLAUDE_PLUGIN_ROOT}/shell/inspect.sh" run "${CLAUDE_PROJECT_DIR}"`

---

## 職責

+ 檢視由腳本完成
  - 檢核、待辦標記與殘留提示的列出、提示詞的組成，以及 {{INSPECT_RESULT_PATH}} 的寫入，皆由 {{INSPECT_SHELL_PATH}} 依 {{INSPECT_CHECKLIST_PATH}} 完成。
  - 不自行檢核、不讀取專案檔案、不補充腳本未列出的判斷，也不改寫腳本輸出的內容。
+ 不修改、不執行
  - 除腳本寫入 {{INSPECT_RESULT_PATH}} 外，不建立、修改或刪除任何檔案。
  - 不叫用其他技能、不派發子代理人；各階段的技能由使用者以指令叫用，是否執行由使用者決定。
+ 腳本介面 : `bash "{{INSPECT_SHELL_PATH}}" run "{{INSPECT_PROJECT_DIR}}"`
  - 寫入 {{INSPECT_RESULT_PATH}}，依序為 `## 建議動作` 與 `## 檢核結果`。
  - 標準輸出依序為 `## 建議動作` 與 `## 總結`；總結含通過、未通過、不適用的項目數，以及 {{INSPECT_RESULT_PATH}} 的位置。
  - 結束代碼 : 0 檢視完成，不論檢核是否通過；1 執行失敗；2 參數錯誤；失敗原因列印於標準錯誤。
  - 腳本不讀取標準輸入、不互動詢問。
+ 輸出格式
  - 對話中依序列印腳本輸出的 `## 建議動作` 與 `## 總結`，原文不改寫；檢核結果表只位於 {{INSPECT_RESULT_PATH}}。
  - 本技能以 `context: fork` 於分支的子代理人執行；最後一則回覆即為回傳主對話的內容，須為上述原文。

---

## 步驟

### 1. 取得檢視結果

+ 若 {{INSPECT_OUTPUT}} 含 `## 總結` → 採用 {{INSPECT_OUTPUT}}。
+ 否則，預先執行未啟用或未完成 → 執行 `bash "{{INSPECT_SHELL_PATH}}" run "{{INSPECT_PROJECT_DIR}}"`，以其標準輸出作為 {{INSPECT_OUTPUT}}。
  - 若結束代碼非 0 → 停止進程 → 列印 `⛔ 專案檢視失敗。`，並列出標準錯誤的內容。

---

### 2. 回覆

+ 依 **輸出格式** 列印 {{INSPECT_OUTPUT}}。
+ 輸出 `✅ 執行完畢`
