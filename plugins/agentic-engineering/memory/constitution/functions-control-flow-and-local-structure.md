# 函式、控制流與局部結構原理憲章

## 範疇

確保每個執行單元精簡、確定性高且易於局部推理（Local Reasoning），涵蓋程式編寫領域「函式、控制流與局部結構原理」的 CW-2.1～CW-2.4 條目。

## 核心原則

### CW-2.1 短小且單一職責的函式（Small & Focused Functions）

+ 強度 : 應
+ 鐵律 :
  - 每個函式應只完成一件事。
+ 細則 :
  - 「參數數量」「參數物件」「布林旗標參數」三項細則各自標示強度，分列於下。
+ 理由 : 函式只完成一件事時，閱讀者僅需檢視該函式本身即可掌握其行為，使執行單元保持精簡並易於局部推理。
+ 適用邊界 : 串接流程的函式將各步驟委派給單一職責的函式、本身不實作步驟細節時，其職責為串接該流程，視為完成一件事。
+ 範例 : 驗證、計算、儲存與通知各由單一職責的函式完成，`processOrder` 僅串接流程。
  ```ts
  function validateOrder(order: Order): void { /* 僅驗證 */ }
  function calculateTotal(items: readonly OrderItem[]): Money { /* 僅計算 */ }
  async function saveOrderTotal(orderId: string, total: Money): Promise<void> { /* 僅儲存 */ }
  async function notifyCustomer(order: Order, total: Money): Promise<void> { /* 僅通知 */ }

  async function processOrder(order: Order): Promise<void> {
    validateOrder(order);
    const total = calculateTotal(order.items);
    await saveOrderTotal(order.id, total);
    await notifyCustomer(order, total);
  }
  ```
+ 反例 : 單一函式同時實作驗證、計算、儲存與通知的細節。
  ```ts
  async function processOrder(order: Order): Promise<void> {
    if (order.items.length === 0) throw new Error('Order has no items');
    const total = order.items.reduce((sum, item) => sum + item.price * item.quantity, 0);
    await db.execute('UPDATE orders SET total = ? WHERE id = ?', [total, order.id]);
    await mailer.send(order.customerEmail, `Order total: ${total}`);
  }
  ```

#### 參數數量（可選手法）

+ 強度 : 建議
+ 鐵律 :
  - 函式的參數數量盡量控制在 0～3 個以內。
+ 理由 : 參數愈少，呼叫端與閱讀者須同時掌握的輸入愈少。
+ 範例 : `function formatPrice(amount: Money, locale: Locale): string`
+ 反例 : `function formatPrice(amount: Money, currency: Currency, locale: Locale, precision: number, roundingMode: RoundingMode): string`

#### 參數物件（Parameter Object）

+ 強度 : 應
+ 鐵律 :
  - 參數過多時，應將參數封裝為參數物件，以單一參數傳入。
+ 理由 : 參數以具名欄位傳入，呼叫端不需依賴參數位置辨識各引數的意義。
+ 適用邊界 : 「參數過多」的具體門檻未於本憲章定義，由指南或規約界定。
+ 範例 : 以參數物件封裝建立訂單所需的參數。
  ```ts
  interface CreateOrderParams {
    readonly customerId: string;
    readonly items: readonly OrderItem[];
    readonly shippingAddress: Address;
    readonly billingAddress: Address;
    readonly couponCode?: string;
    readonly note?: string;
  }
  function createOrder(params: CreateOrderParams): Order { /* ... */ }
  ```
+ 反例 : 參數過多且未封裝，呼叫端須依位置對應各引數。
  ```ts
  function createOrder(
    customerId: string,
    items: readonly OrderItem[],
    shippingAddress: Address,
    billingAddress: Address,
    couponCode?: string,
    note?: string,
  ): Order { /* ... */ }
  ```

#### 布林旗標參數（Boolean Flag Arguments）

+ 強度 : 應
+ 鐵律 :
  - 避免使用布林旗標參數（如 `render(true)`），應拆分為兩個語意明確的函式（如 `renderForPrint()` 與 `renderForScreen()`）。
+ 理由 : 布林旗標使單一函式依引數切換兩條執行路徑，即同時完成兩件事，且呼叫端無法從 `true` 得知其語意。
+ 適用邊界 : 本細則針對以布林引數切換函式執行路徑的情形。
+ 範例 : 拆分為兩個語意明確的函式。
  ```ts
  function renderForPrint(report: Report): PrintDocument { /* ... */ }
  function renderForScreen(report: Report): ScreenView { /* ... */ }
  ```
+ 反例 : 以布林旗標切換行為，呼叫端無法從 `true` 得知語意。
  ```ts
  function render(report: Report, isPrint: boolean) {
    if (isPrint) { /* 列印邏輯 */ } else { /* 螢幕邏輯 */ }
  }
  render(report, true);
  ```

### CW-2.2 副作用隔離與純函式優先（Side-Effect Isolation & Pure Functions）

+ 強度 : 應
+ 鐵律 :
  - 核心業務計算應寫成純函式：相同輸入永遠產生相同輸出，且不修改外部狀態。
  - 資料庫讀寫、網路請求、系統時間讀取與檔案 I/O 應集中推移至程式邊界（Functional Core, Imperative Shell）。
+ 理由 : 純函式的結果僅取決於輸入，閱讀與驗證時不需追蹤外部狀態，使執行單元確定性高且易於局部推理。
+ 適用邊界 :
  - 本條目約束的對象為核心業務計算；位於程式邊界的外殼層負責執行副作用，不要求寫成純函式。
  - 核心業務計算需要系統時間、資料庫或檔案內容時，優先由程式邊界取得後以參數傳入。
+ 範例 : 核心計算為純函式，時間與資料皆由邊界取得後以參數傳入。
  ```ts
  // 核心：純函式
  function calculateDiscount(order: Order, rate: DiscountRate, now: Date): Money { /* ... */ }

  // 邊界：集中執行副作用
  async function applyDiscount(orderId: string): Promise<void> {
    const order = await orderRepository.find(orderId);
    const rate = await discountRepository.currentRate();
    const discount = calculateDiscount(order, rate, clock.now());
    await orderRepository.saveDiscount(orderId, discount);
  }
  ```
+ 反例 : 核心計算內讀取系統時間與資料庫，並修改外部狀態。
  ```ts
  function calculateDiscount(order: Order): Money {
    const now = new Date();                           // 核心計算內讀取系統時間
    const rate = db.query('SELECT rate ...');         // 核心計算內讀取資料庫
    order.discount = computeAmount(order, rate, now); // 修改外部狀態
    return order.discount;
  }
  ```

### CW-2.3 最小化狀態與變數生命週期（Minimize Scope & Mutability）

+ 強度 : 應
+ 鐵律 :
  - 應預設使用不可變宣告（如 `const`、`final`、`readonly`），僅在確實需要變更時才使用可變變數。
  - 變數應宣告在最接近首次使用的位置，縮小作用域。
+ 理由 : 降低意外修改的風險。
+ 適用邊界 :
  - 本條目的上位為 SD-4.2「不可變性優先」—將資料結構與值物件設計為不可變（建立後狀態不可更改，修改時回傳新實例）；本條目為其在程式編寫層級的實現，內容須與上位一致，不一致時以上位為準。
  - 可變變數僅用於確實需要變更的情形，其作用域應限縮至需要變更的區塊。
  - 修改資料結構或值物件時，應依上位 SD-4.2 回傳新實例，不應直接修改既有實例。
+ 範例 : 以不可變宣告就近宣告變數，修改時回傳新實例。
  ```ts
  function summarizePaid(orders: readonly Order[]): Summary {
    const paidOrders = orders.filter(isPaid);
    const total = sum(paidOrders.map(order => order.amount));
    return { count: paidOrders.length, total };
  }

  const updatedAddress = { ...address, city: newCity }; // 回傳新實例
  ```
+ 反例 : 預設可變、宣告遠離首次使用位置，並直接修改既有實例。
  ```ts
  let paidOrders = [];   // 預設可變，且宣告遠離首次使用位置
  let total = 0;
  // ……數十行無關邏輯……
  for (const order of orders) {
    if (isPaid(order)) { paidOrders.push(order); total += order.amount; }
  }

  address.city = newCity; // 直接修改既有實例
  ```

### CW-2.4 消除魔術數字與字串（No Magic Numbers / Strings）

+ 強度 : 應
+ 鐵律 :
  - 所有具備業務含義的常數、狀態碼或閾值，皆應定義為具名的常數（Constant）或列舉（Enum）。
+ 理由 : 確保單一修改點與語意清晰。
+ 適用邊界 :
  - 本條目約束的對象為具備業務含義的常數、狀態碼或閾值；不具業務含義的字面值不在本條目約束範圍。
  - 同一業務值於多處使用時，應引用同一具名常數或列舉，以維持單一修改點。
+ 範例 : 以具名常數與列舉表達閾值與狀態碼。
  ```ts
  const MAX_LOGIN_ATTEMPTS = 5;

  enum OrderStatus {
    Pending = 'PENDING',
    Shipped = 'SHIPPED',
  }

  if (attempts >= MAX_LOGIN_ATTEMPTS) lockAccount();
  if (order.status === OrderStatus.Shipped) notifyShipment(order);
  ```
+ 反例 : 閾值與狀態碼以字面值散落各處。
  ```ts
  if (attempts >= 5) lockAccount();                      // 閾值未具名
  if (order.status === 'SHIPPED') notifyShipment(order); // 狀態碼以字串字面值散落各處
  ```

## 強度標示

| 強度 | 標示方式 | 鐵律情態用語 |
| --- | --- | --- |
| 必須 | 子章節標題加註（NON-NEGOTIABLE） | 必須、須、只能、不得、嚴禁、絕不 |
| 應 | 子章節標題未標示 | 應、不應、優先、避免 |
| 建議 | 子章節標題加註（可選手法） | 可、盡量 |

+ 細則的標示僅作用於該細則，不改變所屬條目的強度；未另行標示的細則沿用所屬條目的強度。
+ 本憲章各條目強度 : CW-2.1～CW-2.4 皆為應；CW-2.1 的細則「參數數量」為建議（可選手法），細則「參數物件」「布林旗標參數」為應；本憲章無（NON-NEGOTIABLE）條目。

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
  - 1.0.0 : 初版，收錄 CW-2.1～CW-2.4 核心原則。
  - 1.0.1 : 依範本版面改寫，條目、鐵律與強度未變更：各條目改以欄位清單撰寫並加入強度欄位；CW-2.1 的細則因強度與條目不同，改以四級標題分列，並各自補充理由、範例與反例；CW-2.1 補充串接流程函式的適用邊界；CW-2.3 的上位 SD-4.2 併入適用邊界；強度標示段落移至核心原則之後；治理新增版本紀錄。
  - 1.0.2 : 修正範例與措詞，條目、鐵律與強度未變更：CW-2.1「參數物件」的範例與反例改用 `readonly` 宣告，與 CW-2.3 一致；CW-2.3 適用邊界的情態用語改為與強度「應」一致；CW-2.4 範例與反例的通知函式更名為 `notifyShipment`，避免與 CW-2.1 範例的 `notifyCustomer` 簽章不一致。

**版本**: 1.0.2 | **通過日期**: 2026-12-08 | **最後修訂**: 2026-12-22
