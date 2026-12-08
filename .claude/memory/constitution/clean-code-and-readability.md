# 整潔程式碼與可讀性原理憲章

## 範疇

程式碼被閱讀的次數遠多於被撰寫的次數，可讀性直接決定維護成本。本憲章以 CW-1.1～CW-1.6 規範程式碼的命名、函式結構、條件表達與註解；其中 CW-1.3～CW-1.5 為認知負荷最小化（Minimizing Cognitive Load）的三項原則。

## 核心原則

以下範例皆為示意虛擬碼，不限定程式語言。

### CW-1.1 意圖導向命名（Intention-Revealing Naming）

+ 強度 : 應
+ 鐵律 :
  - 變數、函式與類別的名稱應直接說明「它代表什麼」與「它做什麼」，不應依賴註解解釋。
+ 細則 :
  - 慣例對齊 : 類別與型別應使用名詞（如 `OrderProcessor`）；函式應使用動詞或動詞片語（如 `calculateTotalTax()`）；布林值應以 `is`、`has`、`can` 開頭（如 `isEligibleForDiscount`）。
+ 理由 : 名稱直接說明意圖時，讀者無需另查註解即可理解程式碼；依賴註解解釋的名稱，在註解過時後即失去說明（見 CW-1.6 的理由）。
+ 適用邊界 : 極短迴圈索引可使用單字母變數（如 `i`、`j`）。
+ 範例 :
  ```text
  // 不符合
  class Data { ... }
  function tax(o) { ... }
  eligible = true
  temp = getData()

  // 符合
  class OrderProcessor { ... }
  function calculateTotalTax(order) { ... }
  isEligibleForDiscount = true
  overdueInvoices = findOverdueInvoices()
  ```
+ 反例 :
  - 以 `data`、`info`、`temp`、`flag` 等空泛字眼命名。
  - 於極短迴圈索引以外使用單字母變數。

### CW-1.2 童子軍規則（The Boy Scout Rule）（可選手法）

+ 強度 : 建議
+ 鐵律 :
  - 「離開營地時，讓它比你來時更乾淨。」修改既有檔案時，可順手改善一處模糊命名、抽出一段重複邏輯或移除死碼（Dead Code）。
+ 理由 : 持續對抗技術債的累積。
+ 適用邊界 : 改善限於本次變更涉及的程式碼，不擴大變更範圍，以免干擾虛擬碼新舊比對與風險評估。
+ 範例 :
  - 符合 : 修改 `calculateTotalTax()` 的稅率邏輯時，順手將該函式內的 `tmp` 改名為 `taxableAmount`。
  - 超出適用邊界 : 為修改單一函式，順手重新命名整個模組中與本次變更無關的變數。

### CW-1.3 早返回／衛語句（Guard Clauses / Early Return）

+ 強度 : 應
+ 鐵律 :
  - 函式應在開頭先檢查無效條件，並直接 `return` 或拋出異常。
  - 避免以層層巢狀的條件分支包覆主要流程。
+ 理由 : 屬於認知負荷最小化原則；無效條件在開頭處理完畢後，讀者閱讀其後的主要流程時無需記住外層的條件分支。
+ 範例 :
  ```text
  // 不符合
  function shipOrder(order) {
      if (order != null) {
          if (order.isPaid) {
              if (order.items.length > 0) {
                  // 主要流程
              } else {
                  throw Error("訂單沒有品項")
              }
          } else {
              throw Error("訂單尚未付款")
          }
      }
  }

  // 符合
  function shipOrder(order) {
      if (order == null) return
      if (!order.isPaid) throw Error("訂單尚未付款")
      if (order.items.length == 0) throw Error("訂單沒有品項")

      // 主要流程
  }
  ```
+ 反例 : 深層巢狀 `if-else` 金字塔（Arrow Anti-pattern）。

### CW-1.4 單一抽象層級原則（SLAP, Single Level of Abstraction Principle）

+ 強度 : 應
+ 鐵律 :
  - 同一個函式內的所有敘述應處於相同的業務或技術抽象層級。
+ 理由 : 屬於認知負荷最小化原則；同一函式內的敘述處於相同抽象層級時，讀者無需在業務流程與實作細節之間來回切換。
+ 範例 :
  ```text
  // 不符合
  function processOrder(order) {
      validateOrder(order)
      code = ""
      for (i = 0; i < order.id.length; i++) {
          code += charFromCode(codeAt(order.id, i) XOR 0x5A)
      }
      saveOrder(order, code)
  }

  // 符合
  function processOrder(order) {
      validateOrder(order)
      trackingCode = encodeTrackingCode(order.id)
      saveOrder(order, trackingCode)
  }
  ```
+ 反例 : 將高階業務流程（如 `validateOrder()`）與低階字串位元操作混寫在同一區塊。

### CW-1.5 解釋性變數（Explanatory Variables）

+ 強度 : 應
+ 鐵律 :
  - 複雜的布林條件或數學運算式應拆解為具明確語意的區域變數，讓條件判斷讀起來像自然語言。
+ 理由 : 屬於認知負荷最小化原則；以具語意的變數名稱承載運算式的意圖，讀者無需逐項解讀運算式即可理解判斷。
+ 範例 :
  ```text
  // 不符合
  if (customer.age >= 65 && customer.memberYears > 3 && order.total > 1000) { ... }
  total = (order.subtotal - order.discount) * (1 + taxRate) + shippingFee

  // 符合
  isSeniorCustomer = customer.age >= 65
  isLoyalMember = customer.memberYears > 3
  isLargeOrder = order.total > 1000
  isEligibleForDiscount = isSeniorCustomer && isLoyalMember && isLargeOrder
  if (isEligibleForDiscount) { ... }

  taxableAmount = order.subtotal - order.discount
  amountWithTax = taxableAmount * (1 + taxRate)
  total = amountWithTax + shippingFee
  ```

### CW-1.6 自我文件化與有效註解（Self-Documenting Code & Meaningful Comments）

+ 強度 : 應
+ 鐵律 :
  - 註解應用於解釋 Why：背後的業務規則、演算法取捨、規避外部 Bug 的原因。
  - 註解不應重複描述 What，即程式碼表面正在做的事；What 由程式碼本身表達。
+ 理由 : 過時或與程式碼矛盾的註解比沒有註解更具誤導性。
+ 範例 :
  ```text
  // 不符合：重複描述 What
  // 將 retryCount 加 1
  retryCount++

  // 符合：解釋 Why（規避外部 Bug 的原因）
  // 外部金流 API 收到金額為 0 的請求時會回傳錯誤，故 0 元訂單不送出付款請求
  if (order.total == 0) return
  ```

## 強度標示

| 強度 | 標示方式 | 鐵律情態用語 |
| --- | --- | --- |
| 必須 | 子章節標題加註（NON-NEGOTIABLE） | 必須、須、只能、不得、嚴禁、絕不 |
| 應 | 子章節標題未標示 | 應、不應、優先、避免 |
| 建議 | 子章節標題加註（可選手法） | 可、盡量 |

+ 細則的標示僅作用於該細則，不改變所屬條目的強度；未另行標示的細則沿用所屬條目的強度。
+ 本憲章各條目強度 : CW-1.2 為建議；其餘條目為應；本憲章無（NON-NEGOTIABLE）條目。

## 治理

+ 效力 : 本憲章是規範基準；同一事項另有指南或規約規範時，以較細的一層為準；規約未規範的事項，先依指南，再依本憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目與細則不適用「以較細的一層為準」，指南與規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 指南或規約偏離本憲章強度為應的條目時，須於規約設計時說明衝突與理由，並於規約中制定規範；標示為可選手法者，指南與規約可自行取捨，無須說明。
+ 修訂 : 本憲章確認後即進入正式流程；修訂視同設計規則變更，須重跑後續所有步驟，包含依本憲章展開的指南與規約，以及其後的程式撰寫。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫指南與規約時，核對其展開未經說明不偏離本憲章；撰寫程式時，於虛擬碼新舊比對與風險評估核對變更是否符合本憲章。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄 CW-1.1～CW-1.6 核心原則。
  - 1.0.1 : 依範本版面改寫，條目、強度與治理內容未變更：各條目改以欄位清單撰寫並新增強度欄位；強度標示段落移至核心原則之後並改用範本表格；可選手法標示改為（可選手法）；CW-1.3 鐵律拆為兩項；新增版本紀錄。

**版本**: 1.0.1 | **通過日期**: 2026-12-08 | **最後修訂**: 2026-12-08
