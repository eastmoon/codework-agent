---
name: "wf-preset-agentic-engineering-memory"
description: 將已以技能生成並審閱的憲章、知識、指南與規約收錄至代理工程插件的預存記憶，並重新彙整預存目錄；於本 repo 新增或更新預存時使用；需指定要收錄的文獻檔案或目錄，文獻須位於 constitution、knowledge、guideline 或 convention 目錄；寫入插件 memory/ 下的預存文獻與 catalog.md；於專案中生成憲章、指南、規約或知識文件時改用 wf-constitution、wf-guideline、wf-convention 或 wf-knowledge。
allowed-tools: Read, Bash(bash ".claude/scripts/preset.sh" *)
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
+ SOURCE_PATHS : {{ARGUMENTS}} 中 **收錄文獻** 列出的檔案或目錄路徑，可為多個，以 `,` 分隔或逐行列出；去除包住路徑的反引號。
  - 若 {{SOURCE_PATHS}} 為空 → 停止進程 → 列印 `⛔ 收錄文獻未被指定。`
+ MEMORY_DIR : `plugins/agentic-engineering/memory`，預存目錄
+ CATALOG_PATH : `{{MEMORY_DIR}}/catalog.md`，預存目錄清單
+ CATALOG_PROMPT_PATH : `${CLAUDE_SKILL_DIR}/catalog-prompt.md`，預存目錄清單的彙整提示詞
+ PRESET_SHELL_PATH : `.claude/scripts/preset.sh`，預存維護腳本
+ DOMAIN_SOURCE_PATHS : `docs/constitution/*-domain.md`、`docs/knowledge/*-domain.md`、`docs/guideline/*.md`、`docs/convention/*.md`，領域參考源，即生成預存所用的描述

## 收錄規則

+ 收錄的文獻是已以 `wf-constitution`、`wf-knowledge`、`wf-guideline`、`wf-convention` 或對應的生成技能產出、並經審閱的文件；本技能不生成或修改文獻內容。
+ 路徑為檔案時收錄該檔案；為 `constitution`、`knowledge`、`guideline`、`convention` 目錄時收錄其中的 `.md`；為其他目錄 ( 如 `.claude/memory` ) 時收錄其下這四個子目錄的 `.md`。
+ 種類取自文獻所在的目錄名稱；代號為檔名，於同一種類內唯一，不同種類可使用相同代號。
+ 識別為 `<種類>/<代號>`，收錄至 `{{MEMORY_DIR}}/<識別>.md`。
+ 依賴取自指南與規約一級標題後的 `+ 依據 :` 行，所列名稱須對應到預存或本次收錄的文獻：指南對應憲章或知識，規約對應指南、憲章或知識；未記錄依據的指南或規約不具依賴。
+ 領域不寫入文獻，取自領域參考源 {{DOMAIN_SOURCE_PATHS}}：描述檔第一個一級標題之前的 `+ 領域 :` 為該檔所有章節的領域，依章節的輸出文件對應至識別；對應由 {{PRESET_SHELL_PATH}} 的 `domains` 執行。未對應的預存沿用預存目錄既有的領域，新增時為未分類。
+ 預存已存在時依版本處理：來源版本較新為覆寫；版本相同且內容一致為略過；版本相同但內容不同，或來源版本較舊，則停止。
+ 種類判定、版本比較與複製由 {{PRESET_SHELL_PATH}} 執行，不由模型撰寫檔案內容。

---

## 任務

### 1. 分析收錄文獻

+ 執行 `bash "{{PRESET_SHELL_PATH}}" plan <{{SOURCE_PATHS}}>...`。
  - 若結束代碼為 1 → 逐一列出標準錯誤的問題 → 停止進程 → 列印 `⛔ 收錄文獻檢查未通過。`
  - 若結束代碼為 2 → 列出標準錯誤的內容 → 停止進程 → 列印 `⛔ 收錄參數錯誤。`
+ IMPORT_PLAN : 輸出的每一行，以 Tab 分隔：動作、識別、名稱、來源、來源版本、預存版本、依賴、領域。
+ 若 {{IMPORT_PLAN}} 的動作皆為 `skip` → 列出計畫 → 停止進程 → 列印 `✅ 預存已是最新，無需收錄。`

### 2. 人工審閱

+ 列出執行計畫，每份文獻一列：識別、名稱、領域、來源、版本 ( 新增為來源版本；覆寫為「預存版本 → 來源版本」 )、動作 ( `new` 為「新增」、`overwrite` 為「覆寫」、`skip` 為「略過」 )、依賴。
+ 依賴為「未記錄」的指南或規約，提示其未於一級標題後記錄依據，收錄後不會帶入依賴；可先以目前版本的指南或規約生成技能重新生成，或於收錄後以 `bash "{{PRESET_SHELL_PATH}}" annotate` 補寫再重新彙整目錄。
+ 領域為「未對應」的文獻，提示其識別不在領域參考源的任何章節輸出文件中；彙整目錄時沿用預存目錄既有的領域，新增的預存列為未分類。需要分類時，將生成該文獻的描述放入領域參考源，並於描述檔第一個一級標題之前宣告 `+ 領域 :`。
+ 詢問使用者是否依此計畫執行，並等待回覆。
  - 若使用者未明確同意 → 停止進程 → 列印 `⛔ 使用者取消執行。`

### 3. 收錄

+ 執行 `bash "{{PRESET_SHELL_PATH}}" import <{{SOURCE_PATHS}}>...`；腳本重新分析後才複製，任一問題即不複製任何檔案。
  - 若結束代碼非 0 → 列出標準錯誤的內容 → 停止進程 → 列印 `⛔ 收錄失敗。`
+ IMPORTED_FILES : 輸出中 `created:` 與 `overwritten:` 的預存路徑。

### 4. 檢查

+ 若 {{IMPORTED_FILES}} 不為空 → 執行 `bash "{{PRESET_SHELL_PATH}}" validate <{{IMPORTED_FILES}}>...`。
  - 若結束代碼非 0 → 列出所有問題 → 停止進程 → 列印 `⛔ 預存格式檢查未通過，未彙整目錄。`

### 5. 彙整目錄

+ 讀取彙整提示詞 `{{CATALOG_PROMPT_PATH}}`，依其內容重寫 `{{CATALOG_PATH}}` 的表格。
  - 依提示詞的規則停止時 → 列出問題 → 停止進程 → 列印 `⛔ 預存目錄彙整失敗。`

### 6. 總結

+ 列出各文獻的識別與收錄結果 ( 新增、覆寫或略過 )。
+ 列出預存目錄新增、移除與變更的列。
+ 若有依賴為「未記錄」的指南或規約，逐一列出。
+ 若有領域為「未對應」的文獻，逐一列出。
+ 提醒使用者：
  - 審閱預存目錄新增列的說明後再提交。
  - 依根目錄 README 的插件版本管理，遞增 `plugins/agentic-engineering/.claude-plugin/plugin.json` 的 `version`。
+ 輸出 `✅ 執行完畢`

---
