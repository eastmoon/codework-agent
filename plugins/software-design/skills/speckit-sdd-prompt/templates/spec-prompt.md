# [CHANGE_NAME]
<!-- Example: # 退款申請與審核 -->

## 系統

+ [SYSTEM_NAME]
<!-- Example: + 退款網站 -->
<!-- Condition: 原文沒有寫明系統的名稱時，刪除本節 -->

## 目標

+ [GOAL]
<!-- Example: + 退款由紙本改為線上申請，申請人平均等待 5 個工作天，目標為 3 個工作天以內 -->

## 角色

+ [ROLE_NAME] : [ROLE_OPERATIONS]
<!-- Example: + 財務人員 : 核准或退回退款單 -->

## 行為

+ [BEHAVIOR]
<!-- Example: + 申請人送出退款單後，狀態為待審核 -->

## 規則

+ [RULE]
<!-- Example: + 退款金額不得超過原訂單的付款金額 -->

## 沿用的既有內容

+ 變更 [CHANGE_ID] : [REUSED_CONTENT]
<!-- Example: + 變更 001 : 提供已送出的退款單 -->
<!-- Example: + 變更 001 : 通知寄送失敗時，由財務人員重新寄送 -->
<!-- Condition: 本次使用先前的變更所提供的資料，或適用寫於其他變更的內容時才保留 -->

## 修改或移除的既有需求

+ [CHANGED_REQUIREMENT]
<!-- Example: + 將退款期限由 7 天改為 14 天 -->
<!-- Condition: 原文明確說明要修改或移除既有需求時才保留 -->

## 量化指標

+ [METRIC]
<!-- Example: + 送出退款單後，於 2 秒內顯示結果 -->

## 驗收條件

+ [ACCEPTANCE]
<!-- Example: + 退款金額超過付款金額時，不建立退款單，並顯示可退款的上限 -->

## 約束條件

+ [CONSTRAINT]
<!-- Example: + 須於 6 月底前上線 -->

## 不在範圍

+ [EXCLUSION]
<!-- Example: + 國外訂單的退款 -->
<!-- Example: + 退款的撥付，由變更 003 處理 -->

## 假設（未驗證）

+ [ASSUMPTION]
<!-- Example: + 每日退款單不超過 200 張 -->

## 待確認

+ [OPEN_ITEM]。候選 : [CANDIDATE]；替代 : [ALTERNATIVE]
<!-- Example: + 退回後是否可再次送出。候選 : 修改後再次送出；替代 : 重新建立 -->
<!-- Example: + 退款期限的陳述不同 : 「7 天內可退款」、「退款期限為 14 天」 -->
<!-- Condition: 原文沒有候選或替代的做法時，刪除對應的內容 -->
