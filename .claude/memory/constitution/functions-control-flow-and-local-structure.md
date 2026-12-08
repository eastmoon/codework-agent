# 函式、控制流與局部結構原理憲章

## 範疇

本憲章確保每個執行單元精簡、確定性高且易於局部推理（Local Reasoning），涵蓋程式編寫領域「函式、控制流與局部結構原理」的條目 CW-2.1 至 CW-2.4。

## 強度標示

- 強度分為三級，標示於子章節標題，鐵律的情態用語與強度一致：
  - 必須：子章節標題加註 `〔NON-NEGOTIABLE〕`；鐵律使用「必須、須、只能、不得、嚴禁、絕不」。
  - 應：子章節標題不加標示；鐵律使用「應、不應、優先、避免」。
  - 建議：子章節標題加註 `〔可選手法〕`；鐵律使用「可、盡量」。
- 細則的標示僅作用於該細則，不改變所屬條目的強度。
- 本憲章各條目強度：

| 條目 | 強度 | 備註 |
| --- | --- | --- |
| CW-2.1 短小且單一職責的函式 | 應 | 細則「參數數量」為可選手法（建議）；細則「參數物件」、「布林旗標參數」為應 |
| CW-2.2 副作用隔離與純函式優先 | 應 | — |
| CW-2.3 最小化狀態與變數生命週期 | 應 | 上位為 SD-4.2「不可變性優先」 |
| CW-2.4 消除魔術數字與字串 | 應 | — |

## 核心原則

### CW-2.1 短小且單一職責的函式（Small & Focused Functions）

**鐵律**

- 每個函式應只完成一件事。

**細則**

- 參數數量〔可選手法〕：參數數量盡量控制在 0～3 個以內。
- 參數物件（Parameter Object）：參數過多時，應將參數封裝為參數物件，以單一參數傳入。
- 布林旗標參數（Boolean Flag Arguments）：避免使用布林旗標參數（如 `render(true)`），應拆分為兩個語意明確的函式（如 `renderForPrint()` 與 `renderForScreen()`）。

**理由**

- 函式只完成一件事時，閱讀者僅需檢視該函式本身即可掌握其行為，使執行單元保持精簡並易於局部推理。

**適用邊界**

- 「參數數量」細則為可選手法，其強度僅作用於該細則；「參數物件」與「布林旗標參數」細則強度為應。
- 「參數過多」的具體門檻未於本憲章定義，由指南或規約界定。
- 「布林旗標參數」細則針對以布林引數切換函式執行路徑的情形。

**範例**

```ts
function renderForPrint(report: Report): PrintDocument { /* ... */ }
function renderForScreen(report: Report): ScreenView { /* ... */ }

interface CreateOrderParams {
  customerId: string;
  items: OrderItem[];
  shippingAddress: Address;
  couponCode?: string;
}
function createOrder(params: CreateOrderParams): Order { /* ... */ }
```

**反例**

```ts
// 布林旗標切換行為：呼叫端無法從 true 得知語意
function render(report: Report, isPrint: boolean) {
  if (isPrint) { /* 列印邏輯 */ } else { /* 螢幕邏輯 */ }
}
render(report, true);

// 參數過多且未封裝
function createOrder(customerId, items, shippingAddress, billingAddress, couponCode, note) { /* ... */ }

// 單一函式完成多件事：驗證、計算、儲存、通知
function processOrder(order) {
  validate(order);
  order.total = calculateTotal(order);
  db.save(order);
  mailer.send(order.customerEmail);
}
```

### CW-2.2 副作用隔離與純函式優先（Side-Effect Isolation & Pure Functions）

**鐵律**

- 核心業務計算應寫成純函式：相同輸入永遠產生相同輸出，且不修改外部狀態。
- 資料庫讀寫、網路請求、系統時間讀取與檔案 I/O 應集中推移至程式邊界（Functional Core, Imperative Shell）。

**理由**

- 純函式的結果僅取決於輸入，閱讀與驗證時不需追蹤外部狀態，使執行單元確定性高且易於局部推理。

**適用邊界**

- 本條目約束的對象為核心業務計算；位於程式邊界的外殼層負責執行副作用，不要求寫成純函式。
- 核心業務計算需要系統時間、資料庫或檔案內容時，優先由程式邊界取得後以參數傳入。

**範例**

```ts
// 核心：純函式，時間與資料皆由參數傳入
function calculateDiscount(order: Order, rate: DiscountRate, now: Date): Money { /* ... */ }

// 邊界：集中執行副作用
async function applyDiscount(orderId: string): Promise<void> {
  const order = await orderRepository.find(orderId);
  const rate = await discountRepository.currentRate();
  const discount = calculateDiscount(order, rate, clock.now());
  await orderRepository.saveDiscount(orderId, discount);
}
```

**反例**

```ts
function calculateDiscount(order: Order): Money {
  const now = new Date();                     // 核心計算內讀取系統時間
  const rate = db.query('SELECT rate ...');   // 核心計算內讀取資料庫
  order.discount = computeAmount(order, rate, now); // 修改外部狀態
  return order.discount;
}
```

### CW-2.3 最小化狀態與變數生命週期（Minimize Scope & Mutability）

**鐵律**

- 預設使用不可變宣告（如 `const`、`final`、`readonly`），僅在確實需要變更時才使用可變變數。
- 變數應宣告在最接近首次使用的位置，縮小作用域。

**理由**

- 降低意外修改的風險。

**上位**

- SD-4.2「不可變性優先」——將資料結構與值物件設計為不可變（建立後狀態不可更改，修改時回傳新實例）；本條目為其在程式編寫層級的實現，內容須與上位一致，不一致時以上位為準。

**適用邊界**

- 可變變數僅用於確實需要變更的情形，其作用域應限縮至需要變更的區塊。
- 修改資料結構或值物件時，依上位 SD-4.2 回傳新實例，不直接修改既有實例。

**範例**

```ts
function summarizePaid(orders: readonly Order[]): Summary {
  const paidOrders = orders.filter(isPaid);
  const total = sum(paidOrders.map(order => order.amount));
  return { count: paidOrders.length, total };
}

const updatedAddress = { ...address, city: newCity }; // 回傳新實例
```

**反例**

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

**鐵律**

- 所有具備業務含義的常數、狀態碼或閾值，皆應定義為具名的常數（Constant）或列舉（Enum）。

**理由**

- 確保單一修改點與語意清晰。

**適用邊界**

- 本條目約束的對象為具備業務含義的常數、狀態碼或閾值；不具業務含義的字面值不在本條目約束範圍。
- 同一業務值於多處使用時，應引用同一具名常數或列舉，以維持單一修改點。

**範例**

```ts
const MAX_LOGIN_ATTEMPTS = 5;

enum OrderStatus {
  Pending = 'PENDING',
  Shipped = 'SHIPPED',
}

if (attempts >= MAX_LOGIN_ATTEMPTS) lockAccount();
if (order.status === OrderStatus.Shipped) notifyCustomer(order);
```

**反例**

```ts
if (attempts >= 5) lockAccount();                     // 閾值未具名
if (order.status === 'SHIPPED') notifyCustomer(order); // 狀態碼以字串字面值散落各處
```

## 治理

- **效力**：本憲章是規範基準；同一事項另有指南或規約規範時，以較細的一層為準；規約未規範的事項，先依指南，再依本憲章。
- **強制約束**：標示 `NON-NEGOTIABLE` 的條目與細則不適用「以較細的一層為準」，指南與規約僅能加嚴，不得放寬或覆寫。
- **偏離**：指南或規約偏離本憲章強度為應的條目時，須於規約設計時說明衝突與理由，並於規約中制定規範；標示為可選手法者，指南與規約可自行取捨，無須說明。
- **修訂**：本憲章確認後即進入正式流程；修訂視同設計規則變更，須重跑後續所有步驟，包含依本憲章展開的指南與規約，以及其後的程式撰寫。
- **版本控制**：版本號依語意版本控制遞增：
  - 主要版本：治理與原則發生不可兼容或重新定義的變更。
  - 次要版本：新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本：澄清、措詞、拼字錯誤修復等非語意改進。
- **合規審查**：撰寫指南與規約時，核對其展開未經說明不偏離本憲章；撰寫程式時，於虛擬碼新舊比對與風險評估核對變更是否符合本憲章。

**版本**：1.0.0 | **通過日期**：2026-12-08 | **最後修訂日期**：2026-12-08
