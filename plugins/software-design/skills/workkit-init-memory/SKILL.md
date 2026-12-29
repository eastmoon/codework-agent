---
name: "workkit-init-memory"
description: 詢問專案採用的需求撰寫方法與架構風格，並叫用 agentic-engineering 的 workkit-select-preset，將對應的預存指南與其依據的憲章、知識收錄至專案記憶；於專案開始撰寫需求與規格文件前，或變更採用的做法時使用；資料模型與契約的指南由 speckit-architecture 依需求判定，不於此詢問；需已執行 agentic-engineering 的 workkit-init-project；僅更新已收錄的預存時改用 workkit-select-preset。
allowed-tools: Read, AskUserQuestion, Skill(agentic-engineering:workkit-select-preset)
user-invocable: true
disable-model-invocation: true
---

## 規範

+ 降低幻覺規範 : `${CLAUDE_PLUGIN_ROOT}/rules/reduce-hallucination.md`

---

## 輸入

```text
$ARGUMENTS
```

+ 如果輸入不為空，在繼續操作之前，**必須** 考慮使用者輸入。
+ INIT_GUIDELINES : 為 {{ARGUMENTS}} 中的 **指南**，以 `,` 分隔的選項名稱，或預存指南的識別 `guideline/<代號>`
  - 若 {{INIT_GUIDELINES}} 為空 → 於步驟 2 詢問
+ INIT_DEFINITION_PATH : `${CLAUDE_PROJECT_DIR}/.claude/memory/definition/guideline.md`，專案的指南定義
+ INIT_OPTIONS_PATH : `${CLAUDE_SKILL_DIR}/references/options.md`，詢問項目與對應的預存識別

---

## 宣告

+ 選用預存 : 技能 `agentic-engineering:workkit-select-preset`

---

## 職責

+ 嚴格遵守以下原則初始化專案記憶
  - 只負責詢問
    + 本技能不建立或修改任何檔案；複製、更新與勾選定義由 **選用預存** 執行。
    + 不以路徑讀取其他插件的目錄。
  - 由使用者決定
    + 只收錄使用者選擇的做法，不自行增加；使用者詢問差異時，依 {{INIT_OPTIONS_PATH}} 的說明回答。
  - 只詢問需求與架構
    + 資料模型、介面風格與契約標準須待架構決定，不詢問，也不建議先行收錄；使用者詢問時，說明由 `speckit-architecture` 提案並於定稿後列出所需的文獻，已決定的做法可寫入該技能的 **架構描述**。

---

## 步驟

### 1. 檢查專案

+ 讀取 `{{INIT_DEFINITION_PATH}}`。
  - 若檔案不存在 → 停止進程 → 原樣輸出以下回應，指令保留於程式碼區塊以便複製：

    ````markdown
    ⛔ 記憶定義不存在，專案尚未初始化。請先執行以下指令，專案名稱與專案簡介可依專案調整：

    ```
    /agentic-engineering:workkit-init-project
    + 專案名稱 : Software Design
    + 專案簡介 : 運用規格驅動設計的專案
    ```

    完成後重新執行 `/software-design:workkit-init-memory`。
    ````

+ INIT_SELECTED : 第一個一級標題之前的 `+ 預存指南 :` 勾選區塊中，標示 `[x]` 或 `[X]` 的項目；代號取自項目末尾的括號內，加上前綴 `guideline/` 為識別。
+ 讀取 `{{INIT_OPTIONS_PATH}}`，取得詢問項目與選項。

---

### 2. 詢問採用的做法

+ INIT_REFS : 本次收錄的預存識別。
+ {{INIT_GUIDELINES}} 不為空 → 逐一對應，不詢問：
  - 名稱或識別與 {{INIT_OPTIONS_PATH}} 的選項相同 → 採用該選項的識別。
  - 其他格式為 `guideline/<代號>` 的識別 → 原樣採用，是否存在由 **選用預存** 檢查。
  - 其餘 → 停止進程 → 列印 `⛔ 指南不存在。`，列出該項與可用的選項，並說明其他指南須以識別指定。
+ {{INIT_GUIDELINES}} 為空 → 依 {{INIT_OPTIONS_PATH}} 的順序詢問所有項目，每個項目可複選，並提供「不採用」；已於 {{INIT_SELECTED}} 的選項註明「已選用」。
  - 將選擇的選項轉換為識別；「不採用」不加入任何識別。
+ 若 {{INIT_REFS}} 為空 → 停止進程 → 列印 `⛔ 未選擇任何做法。`
+ 若 {{INIT_SELECTED}} 中有 {{INIT_OPTIONS_PATH}} 列出、但本次詢問未選擇的識別 → 列出並說明本技能不移除已收錄的文獻，須由使用者自行刪除檔案、取消勾選並移除收錄紀錄中對應的行。

---

### 3. 收錄

+ 以 Skill 工具叫用 **選用預存**，技能參數為 `+ 預存 : <{{INIT_REFS}} 的識別，以 , 分隔>`，並依該技能的步驟執行至結束；執行計畫的確認由該技能進行。
  - 若該技能不存在或無法叫用 → 停止進程 → 列印 `⛔ 無法使用 agentic-engineering 的選用預存技能，請安裝或更新 agentic-engineering。`
  - 不得改以其他方式複製檔案，亦不得以自身知識撰寫憲章、知識或指南的內容。

---

### 4. 總結

+ 列出本次選用的做法，以及 **選用預存** 回報的結果。
+ 說明資料模型與契約的指南由 `speckit-architecture` 依需求判定，並於架構定稿後列出，目前不需收錄。
+ 若 **選用預存** 已停止或使用者取消 → 說明未完成的原因，不輸出完成訊息。
+ 輸出 `✅ 執行完畢`
