---
name: "workkit-select-preset"
description: 將選用的預存憲章、知識、指南或規約連同依據複製至專案記憶，並於記憶定義勾選；未指定預存時更新已收錄的預存；可指定只補缺少，僅新增專案沒有的文獻。於使用者選用或更新預存，或由其他插件的初始化技能叫用時使用；需已執行 workkit-init-project；寫入 .claude/memory/，專案已修改的文獻經確認後才覆寫；要改寫預存或生成自訂文獻時改用 wf-constitution、wf-knowledge、wf-guideline 或 wf-convention。
allowed-tools: Bash(bash "${CLAUDE_PLUGIN_ROOT}/shell/memory.sh" *), AskUserQuestion
user-invocable: true
disable-model-invocation: false
---

## 規範

+ 降低幻覺規範 : `${CLAUDE_PLUGIN_ROOT}/rules/reduce-hallucination.md`

---

## 輸入

```text
$ARGUMENTS
```

+ 如果輸入不為空，在繼續操作之前，**必須** 考慮使用者輸入。
+ SELECT_PRESETS : 為 {{ARGUMENTS}} 中的 **預存**，以 `,` 分隔的識別 `<種類>/<代號>`、代號或名稱
  - 若 {{SELECT_PRESETS}} 為空 → 於步驟 1 決定
+ SELECT_MODE : 為 {{ARGUMENTS}} 中的 **模式**，值為 `只補缺少` 或空
  - 若 {{SELECT_MODE}} 不為空且不是 `只補缺少` → 停止進程 → 列印 `⛔ 模式不存在，可用的模式為「只補缺少」。`
  - 若 {{SELECT_MODE}} 為 `只補缺少` 且 {{SELECT_PRESETS}} 為空 → 停止進程 → 列印 `⛔ 只補缺少須指定預存。`
+ SELECT_OPTION : {{SELECT_MODE}} 為 `只補缺少` 時為 `--missing-only`，否則為空
+ SELECT_PROJECT_DIR : `${CLAUDE_PROJECT_DIR}`，專案根目錄
+ SELECT_SHELL_PATH : `${CLAUDE_PLUGIN_ROOT}/shell/memory.sh`，預存記憶腳本

---

## 職責

+ 嚴格遵守以下原則選用預存
  - 經由腳本寫入
    + 複製、更新與勾選一律由預存記憶腳本執行，不以其他工具建立或修改專案檔案，不自行撰寫或改寫文獻內容。
  - 由使用者選用
    + 只收錄指定的預存，不自行增加；依據的文獻由腳本帶入。
    + 已收錄的預存一律納入檢查，使同一專案的文獻來自相同的插件版本；{{SELECT_MODE}} 為 `只補缺少` 時不納入，只新增缺少的文獻，不變更專案已有的檔案。
  - 保留專案的修改
    + 專案已修改的文獻，僅於使用者明確選擇覆寫時覆寫。
+ 動作 : 腳本 `plan` 列出的動作與處理方式

| 動作 | 狀態 | 處理 |
|---|---|---|
| `create` | 專案沒有此檔案 | 複製 |
| `skip` | 內容與預存一致 | 略過 |
| `update` | 專案未修改，預存有新內容 | 更新 |
| `modified` | 專案已修改，預存沒有變更 | 保留 |
| `ahead` | 專案收錄的版本較此插件的預存新 | 保留，提醒更新插件 |
| `conflict` | 專案已修改且預存有新內容，或既有檔案沒有收錄紀錄且內容不同 | 詢問保留或覆寫 |
| `retired` | 已收錄的預存不再由插件提供 | 保留，提醒不再更新 |
| `exists` | 僅於 `只補缺少` : 專案已有此檔案，內容與預存不同 | 保留，不詢問 |

---

## 步驟

### 1. 決定預存

+ SELECT_REFS : 本次指定的預存識別，依下列情形決定：
  - {{SELECT_PRESETS}} 皆為識別 → 直接採用，由步驟 2 檢查是否存在。
  - {{SELECT_PRESETS}} 含代號或名稱 → 執行 `bash "{{SELECT_SHELL_PATH}}" list`，逐一對應至代號或名稱相同的識別。
    + 若任一項無法對應到唯一的識別 → 停止進程 → 列印 `⛔ 預存不存在或不唯一。`，並列出該項與相符的識別。
  - {{SELECT_PRESETS}} 為空 → 執行 `bash "{{SELECT_SHELL_PATH}}" recorded "{{SELECT_PROJECT_DIR}}"`。
    + 已有收錄的識別 → {{SELECT_REFS}} 為空，僅更新已收錄的預存。
    + 沒有收錄的識別 → 執行 `bash "{{SELECT_SHELL_PATH}}" list guideline`，依領域分組並編號列出名稱與說明，請使用者以編號或名稱回覆，並等待回覆；使用者未選擇 → 停止進程 → 列印 `⛔ 未選擇預存。`

---

### 2. 分析

+ 執行 `bash "{{SELECT_SHELL_PATH}}" plan "{{SELECT_PROJECT_DIR}}" {{SELECT_OPTION}} <{{SELECT_REFS}} 的識別>...`，每行以 Tab 分隔動作、識別、名稱、預存版本、專案版本。
  - 若結束代碼非 0 → 停止進程 → 列印 `⛔ 分析失敗。`，並列出標準錯誤的內容。
+ 動作為 `definition` 的行，第二欄為種類、第三欄為記憶定義 `.claude/memory/definition/<種類>.md` 的狀態：
  - 任一為 `missing` → 停止進程 → 列印 `⛔ 記憶定義不存在，請先執行 /agentic-engineering:workkit-init-project。`
  - 任一為 `no-list` → 於執行計畫註明該定義沒有預存勾選區塊，不會勾選。
+ SELECT_PLAN : 其餘各行的項目。
+ 若 {{SELECT_MODE}} 為 `只補缺少` 且 {{SELECT_PLAN}} 沒有動作為 `create` 的項目 → 說明指定的預存與其依據皆已存在，不執行步驟 3 與步驟 4，進入步驟 5。

---

### 3. 確認執行計畫

+ 列出 {{SELECT_PLAN}}，每個項目一列：名稱、動作、預存版本、專案版本；動作為 `skip` 的項目只列出數量。
+ 列出將勾選的記憶定義。
+ 若 {{SELECT_MODE}} 為 `只補缺少` → 說明只新增動作為 `create` 的文獻，其餘檔案不變更。
+ 若有動作為 `conflict` 的項目 → 逐份詢問使用者 **保留** 或 **覆寫**，並說明覆寫會失去專案的修改；使用者未明確選擇覆寫者為保留。
+ 詢問使用者是否依此計畫執行，並等待回覆；{{SELECT_REFS}} 為空且所有項目皆為 `skip` 時不詢問。
  - 若使用者未明確同意 → 停止進程 → 列印 `⛔ 使用者取消執行。`

---

### 4. 執行

+ 執行 `bash "{{SELECT_SHELL_PATH}}" apply "{{SELECT_PROJECT_DIR}}" {{SELECT_OPTION}} <{{SELECT_REFS}} 的識別>... [--overwrite <識別>]... [--keep <識別>]...`。
  - 選擇覆寫的項目逐一以 `--overwrite` 指定，選擇保留的項目逐一以 `--keep` 指定；{{SELECT_MODE}} 為 `只補缺少` 時不使用這兩個選項。
  - 若結束代碼非 0 → 停止進程 → 列印 `⛔ 執行失敗。`，並列出標準錯誤的內容；修正原因後可重新執行本技能。

---

### 5. 總結

+ 依腳本輸出列出各結果的數量，並逐一列出建立、更新、覆寫與保留的檔案，以及更新的記憶定義。
  - 有 `pending` 的項目 → 列出檔案，說明尚未處理，須重新執行本技能。
+ 若有動作為 `exists` 的項目 → 列出其名稱、預存版本與專案版本，說明未變更；需要更新時，不指定預存與模式，重新執行本技能。
+ 若有更新或覆寫的憲章、知識 → 提醒使用者檢查專案中引用該文獻條目的指南與規約，特別是專案已修改而保留的文獻。
+ 提醒使用者將 `.claude/memory/` 納入版本控制，包含收錄紀錄 `preset.tsv`。
+ 輸出 `✅ 執行完畢`
