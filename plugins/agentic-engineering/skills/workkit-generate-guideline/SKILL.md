---
name: "workkit-generate-guideline"
description: 依據提供的指南描述與被指名的參考文件生成或改寫一份指南文件；於使用者要求撰寫或修訂單一指南，或由指南工作流逐章叫用時使用；需參考的憲章已存在；寫入描述指定的輸出文件，已存在時以舊版為基礎覆寫；依定義生成多份指南時改用 wf-guideline。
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

+ GUIDELINE_FILE_PATH : {{ARGUMENTS}} 中的 **輸出文件** 路徑。
  - 若 {{GUIDELINE_FILE_PATH}} 為空 → 停止進程 → 列印 `⛔ 輸出文件未被指定。`
+ GUIDELINE_REFERENCES : {{ARGUMENTS}} 中的 **參考文件** 章節。
+ GUIDELINE_DESC : {{ARGUMENTS}} 中的 **詮釋指南** 章節。

---

### 2. 載入指南

+ GUIDELINE_TEMPLATE_PATH : ``${CLAUDE_SKILL_DIR}/template.md``
+ 讀取指南範本 `{{GUIDELINE_TEMPLATE_PATH}}`。
  - 辨識所有形如 `[ALL_CAPS_IDENTIFIER]` 的預留符標記。
  - **重要提示**：使用者可能需要比範本中使用的原則數量更少或更多的原則。請遵循實際的原則數量更新文檔。
+ 讀取舊版指南 `{{GUIDELINE_FILE_PATH}}`，若檔案存在。
  - 舊版指南僅於步驟 5 依對應規則做為參考。

---

### 3. 載入參考

+ 僅載入 {{GUIDELINE_DESC}} 中被指名的參考文件。
  - 指名：{{GUIDELINE_DESC}} 中出現與 {{GUIDELINE_REFERENCES}} 所列參考文件名稱相同的文字。
+ 未被指名的參考文件不載入，亦不得做為條目或內容的來源。

---

### 4. 詮釋內容

+ 詮釋 {{GUIDELINE_DESC}} 的內容
+ 若描述內容指定使用 {{GUIDELINE_REFERENCES}}，務必使用參考文件，不可自行解釋文字。

---

### 5. 收集與推導預留符的值：

+ 預留符標記基於 {{GUIDELINE_DESC}} 內容解釋。
  - 詳盡列舉各原則的條目。
+ 新指南的條目以步驟 4 的詮釋結果為準，僅能來自被指名的參考文件。
+ 舊版指南的條目依下列規則處理：
  - 對應到被指名參考文件中同一條目者，視為相同，可沿用其措辭、細節與範例做為參考；與參考文件牴觸之處以參考文件為準。
  - 無法對應到被指名參考文件中任何條目者，予以忽略，不寫入新指南。
+ 對於治理日期：`RATIFICATION_DATE` 為原始通過日期 ( 如果未知，填入待辦標記 `TODO(RATIFICATION_DATE): 原始通過日期未知`，不可自行推測日期 )，`LAST_AMENDED_DATE` 為當前日期 ( 如果進行了更改 )，否則保留先前的日期。
+ `DOCUMENT_VERSION` 必須依照語意版本控制規則遞增：
  - 主要版本：治理與原則發生不可兼容或重新定義的變更。
  - 次要版本：新增了原則或章節，亦或大幅擴展與補充了具體的指導方針。
  - 補丁版本：澄清、措詞、拼字錯誤修復、非語意改進。
+ 如果版本號遞增類型不明確，請在最終確定之前提出理由。

---

### 6. 更新內容

+ 將所有預留符標記更換為具體文字 ( 除尚未定義的範本插槽外，不得保留任何帶有括號的標記；如有保留，需明確說明理由 )。
+ 保留標題層級結構，替換後可刪除註釋，除非註釋仍能提供澄清性的指引。
+ 確保每個原則包括以下部分：
  - 簡潔的標題行 ( Succinct name line )。
  - 段落或項目清單以概括必須遵守的鐵律 ( Paragraph or bullet list capturing non-negotiable rules )。
  - 若原則模糊不明顯，請解釋明確的理由 ( Explicit rationale if not obvious )。
+ 確保治理段落 ( Governance section ) 列出修訂程序、版本控制政策和合規性審查預期。
  - 若更新的指南內容與舊版指南，在條目與內容有新增、刪減，應該根據差異調整本次版本編號，並說明變更內容。

---

### 7. 輸出指南

+ 將完成的指南寫回 `{{GUIDELINE_FILE_PATH}}`，覆蓋原本內容。

---

### 8. 總結

+ 若輸出文件中有待辦標記 ( `TODO(...)` )，逐一列出。
+ 若有未被指名而未載入的參考文件，逐一列出。
+ 若有舊版指南中被忽略的條目，逐一列出。
+ 輸出 `✅ 執行完畢`
