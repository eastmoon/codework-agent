# 規劃分類對照表

> 供使用者檢查分類的結果，並供 `/software-design:speckit-sdd-prompt` 再次執行時比對；不交給其他技能。需求與架構以其他技能產出的文件為準。

## 來源

| 代號 | 來源 | 加入日期 |
| --- | --- | --- |
| [SOURCE_ID] | [SOURCE_NAME] | [SOURCE_DATE] |
<!-- Example: | D1 | README.md | 2026-01-05 | -->
<!-- Example: | D2 | 規劃描述，見下方原文 | 2026-01-05 | -->

### 規劃描述的原文

[SOURCE_ID] :

```text
[DESCRIPTION_TEXT]
```
<!-- Condition: 沒有規劃描述時，刪除本節 -->

## 變更清單

| 變更編號 | 名稱 | 觸發 | 結果 | 資料來源 | 提示詞 | 狀態 |
| --- | --- | --- | --- | --- | --- | --- |
| [CHANGE_ID] | [CHANGE_NAME] | [TRIGGER] | [RESULT] | [DATA_SOURCE] | [PROMPT_FILE] | [CHANGE_STATUS] |
<!-- Example: | 001 | 退款申請與審核 | 申請人送出退款單 | 退款單為已核准或已退回 | 申請人輸入 | spec-001-prompt.md | 使用中 | -->
<!-- Example: | 002 | 查詢退款單 | 財務人員輸入條件 | 列出符合的退款單 | 001 | spec-002-prompt.md | 已併入 001 | -->

## 對照

| 項目 | 來源 | 原文 | 狀態 | 歸類 | 去處 | 說明 |
| --- | --- | --- | --- | --- | --- | --- |
| [ITEM_ID] | [ITEM_POSITION] | [ITEM_EXCERPT] | [ITEM_STATUS] | [ITEM_CATEGORY] | [ITEM_DESTINATION] | [ITEM_NOTE] |
<!-- Example: | S-001 | D1 › 退款流程，R-03 | 退款單送出後寫入 PostgreSQL… | 已決定 | 規格 | 001；沿用 003 | 拆開 | -->
<!-- Example: | S-001 | D1 › 退款流程，R-03 | 退款單送出後寫入 PostgreSQL… | 已決定 | 架構 | 架構提示詞 | 拆開 | -->
<!-- Example: | S-002 | D1 › 命令列 | 失敗時結束碼為 3 | 待確認 | 不收錄 | 無 | 屬於契約；候選為 3，替代為 1 | -->
<!-- Example: | S-003 | D1 › 退款期限 | 退款期限為 14 天 | 已決定 | 規格 | 001 | D1 寫明以本表為準；D2 › 說明的陳述為「7 天內可退款」 | -->

## 與規格的差異

| 項目 | 變更編號 | 規格的條目 | 差異 | 判定 | 處理 |
| --- | --- | --- | --- | --- | --- |
| [ITEM_ID] | [CHANGE_ID] | [SPEC_IDENTIFIER] | [DIFFERENCE] | [JUDGEMENT] | [HANDLING] |
<!-- Example: | S-004 | 001 | 無 | 規格沒有退款金額的上限 | 違背 | 填補 | -->
<!-- Example: | S-007 | 001 | BR-02 | 期限由 7 天改為 14 天 | 符合 | 使用者於 Q-02 決定 | -->
<!-- Example: | S-009 | 001 | BR-01 | 採用 14 天，沒有詢問 7 天或 14 天 | 未經確認 | 填補；要求列為問題 | -->
<!-- Condition: 沒有差異時，保留標題，內容填「無」 -->

## 調整記錄

| 日期 | 調整 | 內容 | 影響的變更 |
| --- | --- | --- | --- |
| [ADJUST_DATE] | [ADJUST_TYPE] | [ADJUST_CONTENT] | [ADJUSTED_CHANGES] |
<!-- Example: | 2026-01-05 | 新增 | 首次分類 | 001, 002 | -->
<!-- Example: | 2026-01-08 | 放寬 | 002 併入 001 | 001, 002 | -->
