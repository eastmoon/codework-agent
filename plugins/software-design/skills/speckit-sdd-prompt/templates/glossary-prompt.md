# 名詞提示詞

## 角色與外部系統

+ [ROLE_NAME] : [ROLE_DEFINITION]；別名為 [ROLE_ALIASES]
<!-- Example: + 申請人 : 建立並送出退款單的顧客 -->
<!-- Example: + 會計系統 : 負責撥付退款的外部系統 -->
<!-- Condition: 沒有別名時，刪除「；別名為」以後的內容 -->

## 名詞

+ [TERM_NAME] : [TERM_DEFINITION]；別名為 [TERM_ALIASES]
<!-- Example: + 退款單 : 申請人一次提出的退款請求，以退款單編號識別；別名為退費單 -->
<!-- Condition: 沒有別名時，刪除「；別名為」以後的內容 -->

## 待確認的名詞

+ [UNDEFINED_TERM] : 尚無定義。原文為「[SOURCE_QUOTE]」
<!-- Example: + 訂單快照 : 尚無定義。原文為「訂單快照為 cache/orders.json」 -->
+ [GENERIC_ROLE] : 名稱無法區分職責，請確認名稱。原文為「[SOURCE_QUOTE]」
<!-- Example: + 管理員 : 名稱無法區分職責，請確認名稱。原文為「管理員為財務部負責審核退款的人員」 -->
