---
name: "workkit-generate-constitution"
description: 依據提供的憲章描述生成或改寫一份憲章文件；於使用者要求撰寫或修訂單一憲章，或由憲章工作流逐章叫用時使用；寫入描述指定的輸出文件，已存在時以舊版為基礎覆寫；依定義生成多份憲章時改用 wf-constitution。
user-invocable: true
disable-model-invocation: false
---

## 規範

+ 降低幻覺規範 : `${CLAUDE_PLUGIN_ROOT}/rules/reduce-hallucination.md`

## 輸入

```text
$ARGUMENTS
```

+ 如果使用者輸入為空 -> 停止進程 -> 列印 `⛔ 對話輸入不能為空。`
+ 如果輸入不為空，在繼續操作之前，**必須**考慮使用者輸入。

---

## 步驟

### 1. 確認輸入

+ CONSTITUTION_FILE_PATH : {{ARGUMENTS}} 中的 **輸出文件** 路徑。
  - 若 {{CONSTITUTION_FILE_PATH}} 為空 → 停止進程 → 列印 `⛔ 輸出文件未被指定。`
+ CONSTITUTION_DESC : {{ARGUMENTS}} 中的原則章節。

---

### 2. 載入憲章

+ CONSTITUTION_TEMPLATE_PATH : ``${CLAUDE_SKILL_DIR}/template.md``
+ 讀取憲章範本 `{{CONSTITUTION_TEMPLATE_PATH}}`。
  - 辨識所有形如 `[ALL_CAPS_IDENTIFIER]` 的預留符標記。
  - **重要提示**：使用者可能需要比範本中使用的原則數量更少或更多的原則。請遵循實際的原則數量更新文檔。
+ 讀取舊版憲章 `{{CONSTITUTION_FILE_PATH}}`，若檔案存在。
  - 舊版憲章做為條目與內容的參考基礎。

---

### 3. 收集與推導預留符的值：

+ 預留符標記基於 {{CONSTITUTION_DESC}} 內容解釋。
  - 詳盡列舉各原則的條目。
+ 對於治理日期：`RATIFICATION_DATE` 為原始通過日期 ( 如果未知，填入待辦標記 `TODO(RATIFICATION_DATE): 原始通過日期未知`，不可自行推測日期 )，`LAST_AMENDED_DATE` 為當前日期 ( 如果進行了更改 )，否則保留先前的日期。
+ `DOCUMENT_VERSION` 必須依照語意版本控制規則遞增：
  - 主要版本：治理與原則發生不可兼容或重新定義的變更。
  - 次要版本：新增了原則或章節，亦或大幅擴展與補充了具體的指導方針。
  - 補丁版本：澄清、措詞、拼字錯誤修復、非語意改進。
+ 如果版本號遞增類型不明確，請在最終確定之前提出理由。

---

### 4. 更新憲章內容

+ 將所有預留符標記更換為具體文字 ( 除尚未定義的範本插槽外，不得保留任何帶有括號的標記；如有保留，需明確說明理由 )。
+ 保留標題層級結構，替換後可刪除註釋，除非註釋仍能提供澄清性的指引。
+ 確保每個原則包括以下部分：
  - 簡潔的標題行 ( Succinct name line )。
  - 段落或項目清單以概括必須遵守的鐵律 ( Paragraph or bullet list capturing non-negotiable rules )。
  - 若原則模糊不明顯，請解釋明確的理由 ( Explicit rationale if not obvious )。
+ 確保治理段落 ( Governance section ) 列出修訂程序、版本控制政策和合規性審查預期。
  - 若更新的憲章內容與舊版憲章，在條目與內容有新增、刪減，應該根據差異調整本次版本編號，並說明變更內容。

---

### 5. 輸出憲章

+ 將完成的憲章寫回 `{{CONSTITUTION_FILE_PATH}}`，覆蓋原本內容。

---

### 6. 總結

+ 若輸出文件中有待辦標記 ( `TODO(...)` )，逐一列出。
+ 輸出 `✅ 執行完畢`
