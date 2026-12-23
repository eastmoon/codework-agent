# TypeScript 語言範式指南（嚴謹）

+ 依據 : 模組、元件與物件導向設計原理憲章, 函式、控制流與局部結構原理憲章, 整潔程式碼與可讀性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 設計模式應用原理憲章, 軟體設計原則與程式設計範式知識, 設計模式應用原理知識

## 適用等級

+ 等級 : 嚴謹。
+ 用途 : 用於長期維護、多人協作的系統，要求結構可擴充且變更影響可控。
+ 語言版本 : TypeScript 6。
+ 不採用的條目 : 無。
+ 選用限制 : 同一次產出只指定一個等級，不同時指定其他等級的 TypeScript 語言範式指南；專案可存放多個等級。

閱讀方式：

+ 要求保留憲章的條目編號；標題加註（NON-NEGOTIABLE）者為必須，加註（可選手法）者為建議，未標示者為應。細則另行標示時，以細則的標示為準。
+ 標題以「實踐」開頭的條目沒有憲章條目涵蓋，只描述語言上的寫法，不構成要求。
+ 範例為片段；以 `import` 引入的模組代表專案內的其他檔案，內容不在範例中展開。
+ 範例以 TypeScript 6 的下列預設值為前提；專案覆寫預設值時，需使範例用到的功能仍可使用：
  - `strict` 預設為 `true`，包含 `strictFunctionTypes` 與 `useUnknownInCatchVariables`；`noImplicitOverride` 不包含在內，需另行啟用。
  - `target` 預設為 `ES2025`，未指定 `lib` 時載入對應的標準函式庫型別，涵蓋範例使用的 `toSorted`、`Error` 的 `cause`、`Promise.withResolvers`、迭代器輔助方法與 `RegExp.escape`。
  - `types` 預設為空陣列，不自動載入 `node_modules/@types` 的全域型別；需要執行環境的全域型別時明確列出。
+ `using`、`await using` 與 `DisposableStack` 的型別不在 `ES2025` 之內，`lib` 需另外包含 `ESNext.Disposable`。指定 `lib` 會取代預設清單，需一併列出 `ES2025` 與所需的其他項目。
+ `lib` 只提供型別，不提供實作；執行環境未內建 `Symbol.dispose`、`Symbol.asyncDispose`、`DisposableStack`、`AsyncDisposableStack`、`SuppressedError` 或上述 ES2024、ES2025 的方法時，需由 polyfill 提供。
+ 範例的相對匯入路徑帶有 `.js` 副檔名，在 `moduleResolution` 為 `bundler`（TypeScript 6 的預設值）或 `nodenext` 時皆可解析。

## 範式

以下條目為 SE-1.1 程式設計範式的四種範式。同一項要求適用於多個範式時，只於最先出現的範式寫明，其餘範式只列出條目編號。

### SE-1.1 命令式（Imperative）

命令式以陳述序列逐步改變狀態。TypeScript 以 `const`／`let`、`if`、`switch`、`for...of`、`while` 與函式表達，模組層級的函式即為程序抽象的單位。

適用要求 : SD-2.1、CW-2.1、CW-2.3、CW-2.4，分列於下。

#### SD-2.1 高內聚、低耦合

+ 強度 : 應
+ 要求 :
  - 機能相關、操作相同資料或因同一原因修改的程式碼，應集中於同一模組，即同一個 ES Module 檔案。
  - 模組間的互動應限於窄小、穩定的介面；避免跨模組直接依賴內部細節而引發連鎖修改。
+ 寫法 :
  - 以 ES Module 檔案劃分模組，避免以 `namespace` 在檔案內另行分組；以 `module Name {}` 宣告命名空間的舊寫法於 TypeScript 6 列為棄用並產生編譯錯誤。
  - 只 `export` 其他模組實際使用的函式與型別；輔助函式與常數保留在模組內，不加 `export`。
  - 避免 `export let` 與匯出可變物件；其他模組讀到的值會隨匯出端改寫而改變，形成隱含的耦合。
  - 只用於型別的匯入以 `import type` 或 `import { type Name }` 表示，與執行期依賴區隔。
  - 匯出函式標註參數與回傳型別，使模組介面不隨內部推論結果改變。
+ 理由 : 相關邏輯分散時，理解與修改需要跨模組追蹤；未匯出的內容可自由修改，不影響其他模組。
+ 範例 : 稅額的計算與捨入規則集中於同一模組，只公開一個函式。
  ```ts
  // tax.ts
  const TAX_RATE = 0.05;

  function roundToCent(amountInCents: number): number {
    return Math.round(amountInCents);
  }

  export function calculateTax(taxableAmountInCents: number): number {
    return roundToCent(taxableAmountInCents * TAX_RATE);
  }
  ```

#### CW-2.1 短小且單一職責的函式

+ 強度 : 應
+ 要求 :
  - 每個函式應只完成一件事。
  - 串接流程的函式將各步驟委派給單一職責的函式、本身不實作步驟細節時，視為完成一件事。
+ 寫法 :
  - 步驟抽出為模組層級的 `function` 宣告；函式宣告會提升（hoisting），流程函式可置於檔案前段，細節置於其後。
  - 非同步流程以 `async` 函式與循序的 `await` 串接，不以巢狀的 `.then()` 回呼表達步驟。
+ 範例 : 計算、儲存與通知各由一個函式完成，`completeOrder` 只串接流程。
  ```ts
  import { notifyCustomer } from './customer-notification.js';
  import { saveOrderTotal } from './order-storage.js';

  interface OrderItem {
    readonly unitPriceInCents: number;
    readonly quantity: number;
  }

  interface Order {
    readonly id: string;
    readonly items: readonly OrderItem[];
  }

  export async function completeOrder(order: Order): Promise<void> {
    const totalInCents = calculateTotal(order.items);
    await saveOrderTotal(order.id, totalInCents);
    await notifyCustomer(order.id, totalInCents);
  }

  function calculateTotal(items: readonly OrderItem[]): number {
    return items.reduce((subtotal, item) => subtotal + item.unitPriceInCents * item.quantity, 0);
  }
  ```

##### 參數數量（可選手法）

+ 強度 : 建議
+ 要求 : 函式的參數數量盡量控制在 0～3 個以內。
+ 寫法 : 可選參數與具預設值的參數一併計入；解構的參數物件計為一個參數。
+ 範例 : `function formatPrice(amountInCents: number, locale: string): string`

##### 參數物件（Parameter Object）

+ 強度 : 應
+ 要求 : 參數過多時，應封裝為參數物件，以單一參數傳入；「參數過多」的門檻由規約決定。
+ 寫法 :
  - 以 `interface` 宣告參數物件，欄位皆為 `readonly`，陣列欄位使用 `readonly TItem[]`。
  - TypeScript 沒有具名引數，參數物件搭配解構即為其替代寫法；可省略的欄位以 `?` 標示，預設值寫於解構處。
+ 範例 :
  ```ts
  interface CreateShipmentParams {
    readonly orderId: string;
    readonly recipientName: string;
    readonly address: string;
    readonly parcelIds: readonly string[];
    readonly note?: string;
  }

  interface Shipment {
    readonly orderId: string;
    readonly label: string;
    readonly parcelIds: readonly string[];
  }

  function createShipment({
    orderId,
    recipientName,
    address,
    parcelIds,
    note = '',
  }: CreateShipmentParams): Shipment {
    return { orderId, label: [recipientName, address, note].join('\n'), parcelIds };
  }
  ```

##### 布林旗標參數（Boolean Flag Arguments）

+ 強度 : 應
+ 要求 : 避免以布林引數切換函式的執行路徑，應拆分為語意明確的函式。
+ 寫法 : 參數物件中的布林欄位若用於切換執行路徑，同樣拆分為不同函式；以可選參數是否存在來切換路徑，效果與旗標相同，亦避免使用。
+ 範例 :
  ```ts
  interface Report {
    readonly title: string;
    readonly lines: readonly string[];
  }

  function renderForPrint(report: Report): string {
    return [report.title, ...report.lines].join('\n');
  }

  function renderForSummary(report: Report): string {
    return `${report.title} (${report.lines.length})`;
  }
  ```

#### CW-2.3 最小化狀態與變數生命週期

+ 強度 : 應
+ 要求 :
  - 應預設使用不可變宣告，僅在確實需要變更時才使用可變變數，且其作用域應限縮至需要變更的區塊。
  - 變數應宣告在最接近首次使用的位置。
  - 修改資料結構或值物件時，應回傳新實例，不應直接修改既有實例。
+ 寫法 :
  - 變數預設為 `const`；需要重新指派時才使用 `let`；不使用 `var`，其函式作用域無法限縮至區塊。
  - `const` 只固定變數的綁定，不固定內容；物件欄位以 `readonly`、陣列以 `readonly TItem[]`、集合以 `ReadonlyMap` 與 `ReadonlySet` 宣告。
  - `readonly` 與 `Readonly<T>` 只作用於一層且僅於編譯期檢查；巢狀結構逐層宣告，常數資料以 `as const` 使各層皆為唯讀。
  - 產生新實例時使用展開語法、`map`、`filter`、`slice`；排序、反轉與取代元素使用 `toSorted`、`toReversed`、`with`，避免以 `sort`、`reverse`、`splice` 改寫傳入的陣列。
  - 集合的合併與比對使用 `Set` 的 `union`、`intersection`、`difference`（ES2025），結果為新的 `Set`；避免以 `add`、`delete` 改寫傳入的集合。
  - 展開語法為淺層複製，巢狀物件逐層展開。
+ 理由 : 降低意外修改的風險。
+ 範例 :
  ```ts
  interface Address {
    readonly city: string;
    readonly street: string;
  }

  interface Customer {
    readonly name: string;
    readonly address: Address;
  }

  function relocateCustomer(customer: Customer, city: string): Customer {
    return { ...customer, address: { ...customer.address, city } };
  }

  function sortByName(customers: readonly Customer[]): readonly Customer[] {
    return customers.toSorted((left, right) => left.name.localeCompare(right.name));
  }
  ```

#### CW-2.4 消除魔術數字與字串

+ 強度 : 應
+ 要求 :
  - 具備業務含義的常數、狀態碼或閾值，皆應定義為具名常數或列舉。
  - 同一業務值於多處使用時，應引用同一具名常數或列舉。
+ 寫法 :
  - 單一數值以模組層級的 `const` 宣告，名稱使用 `UPPER_SNAKE_CASE`，並於名稱標明單位（如 `SESSION_TIMEOUT_MS`）。
  - 狀態碼與種類碼以字串 `enum` 表達，成員值明確指定；避免數值 `enum` 的自動編號，其值會隨成員順序改變。
  - 可辨識聯合（Discriminated Union）的辨識欄位具業務含義時，以 `enum` 成員作為其型別，仍可正常縮窄。
  - `switch` 於 `default` 以 `satisfies never` 檢查是否涵蓋所有成員，新增成員而未處理時產生編譯錯誤。
  - 專案啟用 `erasableSyntaxOnly` 時，`enum` 會產生編譯錯誤；改以 `as const` 物件搭配由其值推導的聯合型別表達列舉，使用端仍引用物件的具名成員。範例以未啟用此選項為前提。
+ 適用邊界 : 不具業務含義的字面值（如累加起始值 `0`、`typeof` 的比較字串）不在此限。
+ 範例 :
  ```ts
  const MAX_LOGIN_ATTEMPTS = 5;

  enum OrderStatus {
    Pending = 'PENDING',
    Shipped = 'SHIPPED',
  }

  function isLoginLocked(attemptCount: number): boolean {
    return attemptCount >= MAX_LOGIN_ATTEMPTS;
  }

  function describeStatus(status: OrderStatus): string {
    switch (status) {
      case OrderStatus.Pending:
        return '待出貨';
      case OrderStatus.Shipped:
        return '已出貨';
      default:
        throw new Error(`未處理的訂單狀態：${status satisfies never}`);
    }
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「命令式」 × 模組、元件與物件導向設計原理憲章「SD-2.1 高內聚、低耦合」、函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」「CW-2.3 最小化狀態與變數生命週期」「CW-2.4 消除魔術數字與字串」

#### 實踐 : 迴圈與走訪

+ `for...of` 走訪陣列、`Map`、`Set` 與其他可迭代物件的元素，可搭配 `break`、`continue` 與 `await`；`for...in` 走訪的是物件的可列舉鍵，包含原型鏈上的鍵，不用於陣列。
+ `forEach` 的回呼無法以 `break` 中止，且不等待 `async` 回呼完成；循序的非同步步驟以 `for...of` 搭配 `await` 表達。
+ 走訪同時需要索引與元素時，以 `entries()` 取得兩者。
+ 範例 :
  ```ts
  function findBlankLineIndex(lines: readonly string[]): number | undefined {
    for (const [index, line] of lines.entries()) {
      if (line === '') return index;
    }
    return undefined;
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「命令式」

### SE-1.1 物件導向（Object-Oriented Programming）

物件導向以物件結合狀態與行為，透過方法呼叫協作。TypeScript 的型別相容性為結構型（structural）：物件具備介面要求的成員即符合該介面，`implements` 用於在宣告處提早檢查。

適用要求 : SD-2.2、SD-2.3、SD-2.4、SD-2.5、SD-2.6、SD-2.10、SD-2.11，分列於下；另適用 SD-2.1、CW-2.1、CW-2.3、CW-2.4，內容見命令式。

語言不支援的機制與替代寫法：

+ 多重繼承 : `extends` 只接受一個類別；以實作多個 `interface` 並組合多個物件取代（見 SD-2.10）。
+ 不可覆寫的方法或類別（`final`） : 以模組函式取代可被覆寫的方法，骨架放在函式中，可變步驟由參數傳入（見 CW-3.3 Template Method）。
+ 受檢例外（checked exception） : 函式型別不記載會拋出的異常；可預期的失敗以回傳型別表達（見 CW-5.3）。

#### SD-2.2 SRP（單一職責原則）

+ 強度 : 應
+ 要求 :
  - 一個類別或模組應只有一個引起它變化的原因，該原因對應單一業務角色或利害關係人。
  - 避免將業務計算、資料持久化與格式序列化混寫在同一個類別中。
+ 寫法 :
  - 業務資料以 `interface` 表達，計算以模組函式表達；只有需要維持狀態或持有依賴時才宣告類別。
  - 領域類別不宣告 `toJSON()` 供外部格式使用，也不含儲存方法；序列化與持久化各自置於獨立模組。
+ 範例 : 計算與序列化分屬不同模組，格式變更不影響計算規則。
  ```ts
  // invoice.ts
  export interface Invoice {
    readonly number: string;
    readonly subtotalInCents: number;
    readonly taxInCents: number;
  }

  export function calculateInvoiceTotal(invoice: Invoice): number {
    return invoice.subtotalInCents + invoice.taxInCents;
  }
  ```
  ```ts
  // invoice-serializer.ts
  import { calculateInvoiceTotal, type Invoice } from './invoice.js';

  export function serializeInvoice(invoice: Invoice): string {
    return JSON.stringify({ number: invoice.number, total: calculateInvoiceTotal(invoice) });
  }
  ```

#### SD-2.3 OCP（開放封閉原則）

+ 強度 : 應
+ 要求 :
  - 類別、模組與函式應對擴充開放，對修改關閉。
  - 新增行為應透過策略、外掛機制或介面抽象達成，避免不斷修改既有的 `if/else` 或 `switch`。
  - 擴充點的引入時機依 CW-3.4，寫於設計模式章節的 CW-3.1。
+ 寫法 :
  - 行為只有單一操作時，擴充點以函式型別表達；包含多個操作時以 `interface` 表達。
  - 依種類碼選擇行為時，以 `Record<EnumType, Rule>` 對照表取代分支；新增 `enum` 成員而未登錄對應行為時產生編譯錯誤。
+ 範例 : 運費規則已出現三種變體，且每次新增皆修改計價函式的分支，因此改為對照表；`calculateShippingFee` 不隨新規則修改。
  ```ts
  enum ShippingMethod {
    Standard = 'STANDARD',
    Express = 'EXPRESS',
    StorePickup = 'STORE_PICKUP',
  }

  type ShippingFeeRule = (weightInGrams: number) => number;

  const STANDARD_FEE_IN_CENTS = 8_000;
  const EXPRESS_FEE_PER_GRAM_IN_CENTS = 20;
  const STORE_PICKUP_FEE_IN_CENTS = 0;

  const SHIPPING_FEE_RULES: Readonly<Record<ShippingMethod, ShippingFeeRule>> = {
    [ShippingMethod.Standard]: () => STANDARD_FEE_IN_CENTS,
    [ShippingMethod.Express]: (weightInGrams) => weightInGrams * EXPRESS_FEE_PER_GRAM_IN_CENTS,
    [ShippingMethod.StorePickup]: () => STORE_PICKUP_FEE_IN_CENTS,
  };

  export function calculateShippingFee(method: ShippingMethod, weightInGrams: number): number {
    const applyFeeRule = SHIPPING_FEE_RULES[method];
    return applyFeeRule(weightInGrams);
  }
  ```

#### SD-2.4 LSP（里氏替換原則）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 子型別必須能夠完全替換其父型別，且不得破壞程式原有的行為語意。
  - 子類別與介面的實作不得加嚴前置條件、不得放寬後置條件，亦不得拋出父型別契約未涵蓋的異常。
+ 寫法 :
  - 編譯器只檢查成員的型別，不檢查行為；數值範圍、順序與會拋出的異常屬於契約時，須寫於父型別的文件註解。
  - 介面中的函式成員須以屬性形式宣告（`readonly run: (input: Input) => Output`）。方法形式的參數以雙變（bivariant）檢查，實作將參數型別縮小時不會產生編譯錯誤；屬性形式在 `strictFunctionTypes` 下會被檢出。
  - 覆寫父類別成員須標示 `override`，並啟用 `noImplicitOverride` 檢查；`strict` 不包含此選項。
  - 不得以拋出「不支援此操作」的方式實作介面成員；無法支援的操作依 SD-2.5 拆分介面。
  - 不得以 `as` 斷言或 `@ts-ignore` 使不相容的物件通過型別檢查。
+ 理由 : 呼叫端依父型別的契約撰寫；子型別違反契約時，呼叫端會在不知情的情況下取得錯誤的行為。
+ 範例 : 兩種折扣皆滿足「不超過訂單金額」的後置條件，可互相替換。
  ```ts
  interface DiscountPolicy {
    /** 回傳值不得超過訂單金額，否則呼叫端相減後的應付金額會成為負數。 */
    readonly calculateDiscount: (orderAmountInCents: number) => number;
  }

  class PercentageDiscount implements DiscountPolicy {
    readonly #discountRate: number;

    constructor(discountRate: number) {
      this.#discountRate = discountRate;
    }

    calculateDiscount(orderAmountInCents: number): number {
      const discountInCents = Math.floor(orderAmountInCents * this.#discountRate);
      return Math.min(discountInCents, orderAmountInCents);
    }
  }

  class FixedAmountDiscount implements DiscountPolicy {
    readonly #discountInCents: number;

    constructor(discountInCents: number) {
      this.#discountInCents = discountInCents;
    }

    calculateDiscount(orderAmountInCents: number): number {
      return Math.min(this.#discountInCents, orderAmountInCents);
    }
  }

  function calculatePayableAmount(orderAmountInCents: number, policy: DiscountPolicy): number {
    return orderAmountInCents - policy.calculateDiscount(orderAmountInCents);
  }
  ```

#### SD-2.5 ISP（介面隔離原則）

+ 強度 : 應
+ 要求 : 客戶端不應被迫依賴它不需要的方法；應優先採用多個專用介面，而非一個臃腫的通用介面。
+ 寫法 :
  - 參數型別只宣告函式實際使用的成員；結構型別使既有物件無須修改即可傳入。
  - 只有一個具體類別時，以 `Pick<ConcreteClass, 'member'>` 取得所需成員，不另建抽象。
  - 同時需要多種角色時，以交集型別 `ReadableStore & WritableStore` 組合專用介面。
+ 範例 : 只讀取資料的函式不依賴寫入方法。
  ```ts
  interface ReadableStore {
    readonly read: (key: string) => string | undefined;
  }

  interface WritableStore {
    readonly write: (key: string, content: string) => void;
  }

  function readGreeting(store: ReadableStore, language: string): string {
    return store.read(`greeting.${language}`) ?? '';
  }

  function copyEntry(store: ReadableStore & WritableStore, sourceKey: string, targetKey: string): void {
    const content = store.read(sourceKey);
    if (content === undefined) return;
    store.write(targetKey, content);
  }
  ```

#### SD-2.6 DIP（依賴反轉原則）

+ 強度 : 應
+ 要求 :
  - 高階模組不應依賴低階模組，兩者皆應依賴抽象；抽象不應依賴細節，細節應依賴抽象。
  - 應透過依賴注入將具體實作傳入高階業務服務，不應於服務內部直接建立實例。
  - 抽象的引入時機依 CW-3.4，寫於設計模式章節的 CW-3.1；符合觸發條件前，高階模組可直接依賴具體類別。
+ 寫法 :
  - 依賴由建構子或函式參數傳入，並存於 `readonly` 的私有欄位；物件的建立與組裝集中於程式進入點。
  - 抽象以 `interface` 宣告於使用它的高階模組，低階模組以 `import type` 引用並實作。
  - `interface` 於編譯後不存在，不能作為執行期的識別；依賴以明確的引數傳遞。
+ 範例 : 通知通路已出現電子郵件與簡訊兩種變體，且每次變動皆修改服務程式碼，因此引入 `Notifier`。
  ```ts
  // order-service.ts
  export interface Notifier {
    readonly notify: (recipientId: string, content: string) => Promise<void>;
  }

  export class OrderService {
    readonly #notifier: Notifier;

    constructor(notifier: Notifier) {
      this.#notifier = notifier;
    }

    async confirmOrder(orderId: string, customerId: string): Promise<void> {
      await this.#notifier.notify(customerId, `訂單 ${orderId} 已確認`);
    }
  }
  ```
  ```ts
  // main.ts
  import { EmailNotifier } from './email-notifier.js';
  import { OrderService } from './order-service.js';

  export const orderService = new OrderService(new EmailNotifier());
  ```

#### SD-2.10 組合優於繼承

+ 強度 : 應
+ 要求 : 功能複用應優先透過「持有介面參考並委派行為」的物件組合方式達成；被委派者的介面抽象依 CW-3.4 的時機引入。
+ 寫法 :
  - 共用行為抽為函式或獨立物件，由使用端持有並呼叫；避免為了共用程式碼而建立基底類別。
  - `implements` 只檢查型別、不帶入實作，適合表達型別關係；`extends` 用於語言機制要求繼承之處，如自訂錯誤類別繼承 `Error`。
  - 避免以 mixin（回傳類別的函式）堆疊行為，其結果仍是繼承鏈。
+ 理由 : 繼承屬於編譯期的靜態強耦合，且容易破壞封裝；基底類別的修改會連鎖影響所有子類別。
+ 範例 : `ProductCatalog` 持有 `SearchHistory` 並委派記錄行為，而非繼承它；搜尋紀錄只有一種實作，故直接持有具體類別。
  ```ts
  class SearchHistory {
    #keywords: readonly string[] = [];

    record(keyword: string): void {
      this.#keywords = [...this.#keywords, keyword];
    }

    listKeywords(): readonly string[] {
      return this.#keywords;
    }
  }

  class ProductCatalog {
    readonly #productNames: readonly string[];
    readonly #searchHistory: SearchHistory;

    constructor(productNames: readonly string[], searchHistory: SearchHistory) {
      this.#productNames = productNames;
      this.#searchHistory = searchHistory;
    }

    search(keyword: string): readonly string[] {
      this.#searchHistory.record(keyword);
      return this.#productNames.filter((productName) => productName.includes(keyword));
    }
  }
  ```

#### SD-2.11 最小知識原則／迪米特法則

+ 強度 : 應
+ 要求 : 每個單元對其他單元應保持最少了解，僅與直接朋友對話；避免暴露內部結構的鏈式呼叫。
+ 寫法 :
  - 內部狀態以 `#` 私有欄位宣告；`private` 修飾詞只在編譯期檢查，執行期仍可存取。
  - 由持有資料的物件提供呼叫端所需的結果，不公開中間物件；可選串連（`order?.customer?.address?.city`）同樣依賴中間結構，亦避免跨物件使用。
  - 回傳內部集合時以 `readonly` 型別回傳，避免呼叫端改寫。
+ 適用邊界 : `items.filter(...).map(...)` 逐步轉換同一份資料，未暴露其他物件的內部結構，不屬於此類鏈式呼叫。
+ 範例 :
  ```ts
  interface DeliveryAddress {
    readonly city: string;
    readonly street: string;
  }

  class Delivery {
    readonly #address: DeliveryAddress;

    constructor(address: DeliveryAddress) {
      this.#address = address;
    }

    isDeliverableTo(city: string): boolean {
      return this.#address.city === city;
    }
  }

  function selectLocalDeliveries(deliveries: readonly Delivery[], city: string): readonly Delivery[] {
    return deliveries.filter((delivery) => delivery.isDeliverableTo(city));
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向」 × 模組、元件與物件導向設計原理憲章「SD-2.1 高內聚、低耦合」「SD-2.2 SRP」「SD-2.3 OCP」「SD-2.4 LSP」「SD-2.5 ISP」「SD-2.6 DIP」「SD-2.10 組合優於繼承」「SD-2.11 最小知識原則」、函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」「CW-2.3 最小化狀態與變數生命週期」「CW-2.4 消除魔術數字與字串」

#### 實踐 : 泛型與多載

+ 參數多型以泛型表達，型別參數使用具意義的名稱（如 `TElement`），並以 `extends` 約束可用的成員。
+ 特設多型以多載簽章表達：多個簽章共用一個實作，實作內部以型別縮窄區分；各簽章只有參數型別不同而回傳型別相同時，以聯合型別的單一簽章即可表達。
+ 範例 :
  ```ts
  interface Identifiable {
    readonly id: string;
  }

  function indexById<TElement extends Identifiable>(
    elements: readonly TElement[],
  ): ReadonlyMap<string, TElement> {
    return new Map(elements.map((element) => [element.id, element] as const));
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向」

#### 實踐 : 類別與原型

+ `class` 建立在原型委派之上：方法位於原型並由所有實例共用，欄位位於各實例。
+ 方法的 `this` 由呼叫方式決定；將方法作為回呼傳遞時，以箭頭函式包裝（`(item) => service.handle(item)`）保留接收者。
+ 只有資料而沒有行為的物件以 `interface` 搭配物件字面值表達，不經由類別。

依據 : 軟體設計原則與程式設計範式知識「物件導向」

### SE-1.1 函數式（Functional Programming）

函數式以函式的求值與組合描述計算。TypeScript 的函式為一級公民，陣列的 `map`、`filter`、`reduce` 為標準函式庫提供的高階函式；不可變性由 `readonly` 型別於編譯期檢查。

適用要求 : CW-2.2，寫於下；另適用 SD-2.1、CW-2.1、CW-2.3、CW-2.4（見命令式）與 SD-2.3（見物件導向）。

#### CW-2.2 副作用隔離與純函式優先

+ 強度 : 應
+ 要求 :
  - 核心業務計算應寫成純函式：相同輸入永遠產生相同輸出，且不修改外部狀態。
  - 資料庫讀寫、網路請求、系統時間讀取與檔案 I/O 應集中推移至程式邊界。
  - 核心計算需要時間、資料庫或檔案內容時，優先由程式邊界取得後以參數傳入。
+ 寫法 :
  - 核心函式為同步函式；回傳型別出現 `Promise` 通常表示混入了 I/O。
  - `new Date()`、`Date.now()`、`Math.random()` 與環境變數的讀取放在邊界，核心只接收其結果。
  - 時間以毫秒數或字串傳入；`Date` 物件可被 `setTime` 等方法改寫，避免作為核心計算的共用輸入。`Temporal` 的物件不可變，`lib` 包含 `ESNext.Temporal` 且執行環境支援時，亦可作為輸入；`Temporal.Now` 的讀取同樣放在邊界。
  - 參數以 `readonly` 型別宣告，使改寫輸入的程式碼於編譯期被檢出。
  - 模組頂層不執行 I/O；`import` 時執行的副作用無法由呼叫端控制。
+ 適用邊界 : 程式邊界的外殼層負責執行副作用，不要求寫成純函式。
+ 範例 : 核心只計算，時間與資料由外殼取得。
  ```ts
  // subscription.ts
  export interface Subscription {
    readonly id: string;
    readonly expiresAtMs: number;
  }

  export function selectExpired(
    subscriptions: readonly Subscription[],
    nowMs: number,
  ): readonly Subscription[] {
    return subscriptions.filter((subscription) => subscription.expiresAtMs <= nowMs);
  }
  ```
  ```ts
  // expire-subscriptions.ts
  import { selectExpired } from './subscription.js';
  import type { SubscriptionRepository } from './subscription-repository.js';

  export async function expireSubscriptions(repository: SubscriptionRepository): Promise<void> {
    const subscriptions = await repository.listActive();
    const expiredSubscriptions = selectExpired(subscriptions, Date.now());
    await repository.markExpired(expiredSubscriptions.map((subscription) => subscription.id));
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」「CW-2.1 短小且單一職責的函式」「CW-2.3 最小化狀態與變數生命週期」「CW-2.4 消除魔術數字與字串」、模組、元件與物件導向設計原理憲章「SD-2.1 高內聚、低耦合」「SD-2.3 OCP」

#### 實踐 : 高階函式、組合與柯里化

+ 函式型別以 `type` 別名命名，使參數的用途出現在簽章中。
+ TypeScript 沒有內建的管線運算子與自動柯里化；組合以逐步命名的 `const` 或自訂的組合函式表達，柯里化以回傳函式的函式表達。
+ `reduce` 用於累計單一結果；轉換與篩選以 `map`、`filter` 表達；依鍵分組以 `Map.groupBy`（ES2024）表達。
+ `filter` 的回呼為 `(candidate) => candidate !== undefined` 之類的單一判斷時，編譯器推論其為型別述詞，結果陣列的元素型別隨之排除 `undefined`，不需要 `as` 斷言。
+ 範例 :
  ```ts
  type TextTransform = (text: string) => string;

  function composeTransforms(...transforms: readonly TextTransform[]): TextTransform {
    return (text) => transforms.reduce((currentText, transform) => transform(currentText), text);
  }

  function createPrefixer(prefix: string): TextTransform {
    return (text) => `${prefix}${text}`;
  }

  const TICKET_PREFIX = 'T-';

  const formatTicketNumber = composeTransforms(
    (text) => text.trim(),
    (text) => text.toUpperCase(),
    createPrefixer(TICKET_PREFIX),
  );
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式」

#### 實踐 : 惰性求值與遞迴

+ 陣列方法立即求值；惰性求值以迭代器輔助方法（ES2025）或產生器函式（`function*`）表達，元素於被取用時才計算。
+ `map`、`filter`、`take`、`drop`、`flatMap` 可直接用於產生器與 `values()` 等內建迭代器，其他可迭代物件以 `Iterator.from` 轉換；以 `toArray()` 取得陣列。迭代器只能走訪一次。
+ 尾端呼叫最佳化不受主要執行環境普遍支援；深度取決於資料量的遞迴以迴圈改寫，深度有限的樹狀結構以遞迴表達。
+ 單子等高階型別結構沒有語言層級的表達方式；失敗與缺值以可辨識聯合與 `undefined` 聯合型別表達（見 CW-5.3）。
+ 範例 :
  ```ts
  function* takeUntilBlank(lines: Iterable<string>): Generator<string, void, undefined> {
    for (const line of lines) {
      if (line === '') return;
      yield line;
    }
  }
  ```
  ```ts
  const COMMENT_PREFIX = '#';

  function takeFirstStatements(lines: Iterable<string>, limit: number): readonly string[] {
    return Iterator.from(lines)
      .filter((line) => !line.startsWith(COMMENT_PREFIX))
      .take(limit)
      .toArray();
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式」

### SE-1.1 響應式（Reactive）

響應式以資料流與變化傳播描述計算。ECMAScript 標準函式庫沒有可觀察序列（Observable）；TypeScript 以 `AsyncIterable` 表示資料流、以 `async function*` 撰寫運算子、以 `for await...of` 消費元素作為替代寫法；ES2025 的迭代器輔助方法只適用於同步迭代器，不適用於 `AsyncIterable`。需要同時通知多個訂閱者時，見 CW-3.3 Observer。

適用要求 : SD-2.1、CW-2.1、CW-2.3、CW-2.4（見命令式）、SD-2.11（見物件導向）、CW-2.2（見函數式）。

#### 資料流與運算子組合

+ 套用 CW-2.1 : 每個運算子為一個產生器函式，只負責一種轉換。
+ 套用 CW-2.2 : 傳入運算子的判斷與轉換函式為純函式；寫入、傳送等副作用集中於管線末端的消費函式。
+ 套用 CW-2.3 : 元素型別以 `readonly` 欄位宣告，運算子產生新元素而不改寫收到的元素。
+ 範例 : 溫度讀數經篩選與轉換後，由管線末端送出警示。
  ```ts
  interface TemperatureReading {
    readonly sensorId: string;
    readonly celsius: number;
  }

  const ALERT_THRESHOLD_CELSIUS = 80;

  async function* filterStream<TElement>(
    source: AsyncIterable<TElement>,
    isMatch: (element: TElement) => boolean,
  ): AsyncGenerator<TElement, void, undefined> {
    for await (const element of source) {
      if (isMatch(element)) yield element;
    }
  }

  async function* mapStream<TInput, TOutput>(
    source: AsyncIterable<TInput>,
    convert: (element: TInput) => TOutput,
  ): AsyncGenerator<TOutput, void, undefined> {
    for await (const element of source) {
      yield convert(element);
    }
  }

  function isOverheated(reading: TemperatureReading): boolean {
    return reading.celsius >= ALERT_THRESHOLD_CELSIUS;
  }

  function formatAlert(reading: TemperatureReading): string {
    return `${reading.sensorId}: ${reading.celsius}`;
  }

  export async function sendOverheatAlerts(
    readings: AsyncIterable<TemperatureReading>,
    sendAlert: (alert: string) => Promise<void>,
  ): Promise<void> {
    const overheatedReadings = filterStream(readings, isOverheated);
    for await (const alert of mapStream(overheatedReadings, formatAlert)) {
      await sendAlert(alert);
    }
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「響應式」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」「CW-2.2 副作用隔離與純函式優先」「CW-2.3 最小化狀態與變數生命週期」「CW-2.4 消除魔術數字與字串」、模組、元件與物件導向設計原理憲章「SD-2.1 高內聚、低耦合」「SD-2.11 最小知識原則」

#### 實踐 : 背壓、完成與錯誤訊號

+ `AsyncIterable` 由消費端拉取：消費端處理完目前元素後才要求下一個，上游的產生速率因此受下游控制，不需要另設需求訊號。
+ 來源以回呼推送事件時，先放入緩衝區再由產生器取出；此時背壓不會自動成立，緩衝區的上限與溢位處理由設計決定。
+ 迴圈正常結束代表完成訊號；來源拋出的異常於 `for await...of` 處重新拋出，代表錯誤訊號。
+ 消費端以 `break` 或 `return` 離開迴圈時，執行環境會呼叫產生器的 `return()`，產生器中的 `finally` 與 `using` 隨之執行。

依據 : 軟體設計原則與程式設計範式知識「響應式」

## 通用寫法

以下條目來自整潔程式碼與可讀性原理憲章，以及防禦性編程、錯誤處理與資源安全原理憲章。

### CW-1.1 意圖導向命名

+ 強度 : 應
+ 要求 :
  - 變數、函式與類別的名稱應直接說明它代表什麼與做什麼，不應依賴註解解釋。
  - 類別與型別應使用名詞；函式應使用動詞或動詞片語；布林值應以 `is`、`has`、`can` 開頭。
  - 避免 `data`、`info`、`temp`、`flag` 等空泛名稱；除極短迴圈的索引外，避免單字母變數。
+ 寫法 :
  - 類別、`interface`、`type`、`enum` 使用 `PascalCase`；變數、函式與屬性使用 `camelCase`；模組層級的常數使用 `UPPER_SNAKE_CASE`，值為函式或服務物件的 `const` 使用 `camelCase`。
  - 回傳 `boolean` 的函式與型別述詞（`candidate is Order`）同樣以 `is`、`has`、`can` 開頭。
  - `interface` 不加 `I` 前綴，`type` 不加 `Type` 後綴；名稱描述角色，不描述語法種類。
  - 型別無法表達的單位寫入名稱，如 `timeoutMs`、`priceInCents`。
  - 回呼參數同樣使用完整名稱：`orders.filter((order) => order.isPaid)`。
+ 範例 :
  ```ts
  interface Invoice {
    readonly dueAtMs: number;
    readonly isPaid: boolean;
  }

  function isOverdue(invoice: Invoice, nowMs: number): boolean {
    return !invoice.isPaid && invoice.dueAtMs < nowMs;
  }

  function findOverdueInvoices(invoices: readonly Invoice[], nowMs: number): readonly Invoice[] {
    return invoices.filter((invoice) => isOverdue(invoice, nowMs));
  }
  ```

### CW-1.2 童子軍規則（可選手法）

+ 強度 : 建議
+ 要求 :
  - 修改既有檔案時，可順手改善一處模糊命名、抽出一段重複邏輯或移除死碼。
  - 改善限於本次變更涉及的程式碼，不擴大變更範圍。
+ 寫法 :
  - 可啟用 `noUnusedLocals`、`noUnusedParameters`，並將 `allowUnreachableCode` 設為 `false`，由編譯器指出死碼；這些選項不包含於 `strict`，需另行設定。
  - 可將本次變更觸及的 `any` 改為具體型別或 `unknown`。
  - 重新命名盡量使用編輯器的符號重新命名功能；匯出名稱會影響其他模組，超出本次變更範圍時不處理。
+ 範例 : 修改稅率邏輯時，將同一函式內的 `tmp` 改名為 `taxableAmountInCents`。
  ```ts
  const REDUCED_TAX_RATE = 0.02;

  function calculateReducedTax(subtotalInCents: number, discountInCents: number): number {
    const taxableAmountInCents = subtotalInCents - discountInCents;
    return Math.round(taxableAmountInCents * REDUCED_TAX_RATE);
  }
  ```

### CW-1.3 早返回／衛語句

+ 強度 : 應
+ 要求 :
  - 函式應在開頭先檢查無效條件，並直接 `return` 或拋出異常。
  - 避免以層層巢狀的條件分支包覆主要流程。
+ 寫法 :
  - 衛語句同時縮窄型別：排除 `undefined` 後，其後的程式碼不需要 `?.` 或非空斷言 `!`。
  - 以 `=== undefined`、`=== null` 明確比較；真值判斷會把 `0` 與空字串一併排除。
  - 迴圈內以 `continue` 作為衛語句。
  - 選擇 `return` 或拋出異常的判準依 CW-5.3。
+ 範例 :
  ```ts
  interface Coupon {
    readonly discountInCents: number;
    readonly expiresAtMs: number;
  }

  function calculateCouponDiscount(coupon: Coupon | undefined, nowMs: number): number {
    if (coupon === undefined) return 0;
    if (coupon.expiresAtMs <= nowMs) return 0;

    return coupon.discountInCents;
  }
  ```

### CW-1.4 單一抽象層級原則（SLAP）

+ 強度 : 應
+ 要求 : 同一個函式內的所有敘述應處於相同的業務或技術抽象層級。
+ 寫法 :
  - 流程函式只呼叫具名函式；字串處理、位元運算、`JSON.parse` 與正規表示式等細節抽為獨立函式。
  - 傳入陣列方法的回呼超過單一運算式時，抽為具名函式。
+ 範例 : `registerProduct` 只表達業務步驟，編碼細節位於 `encodeProductCode`。
  ```ts
  import { saveProduct } from './product-storage.js';

  const PRODUCT_CODE_RADIX = 36;
  const PRODUCT_CODE_LENGTH = 8;

  export async function registerProduct(serialNumber: number, productName: string): Promise<void> {
    const productCode = encodeProductCode(serialNumber);
    await saveProduct(productCode, productName);
  }

  function encodeProductCode(serialNumber: number): string {
    return serialNumber.toString(PRODUCT_CODE_RADIX).toUpperCase().padStart(PRODUCT_CODE_LENGTH, '0');
  }
  ```

### CW-1.5 解釋性變數

+ 強度 : 應
+ 要求 : 複雜的布林條件或數學運算式應拆解為具明確語意的區域變數。
+ 寫法 :
  - 以 `const` 宣告條件變數；條件存於 `const` 且被檢查的對象為 `const`、`readonly` 屬性或未被重新指派的參數時，TypeScript 仍能依該變數縮窄型別。
  - 避免巢狀的三元運算子；以條件變數搭配衛語句，或抽為函式。
+ 範例 :
  ```ts
  interface Shopper {
    readonly age: number;
    readonly memberYears: number;
  }

  const SENIOR_AGE = 65;
  const LOYAL_MEMBER_YEARS = 3;

  function isEligibleForDiscount(shopper: Shopper): boolean {
    const isSenior = shopper.age >= SENIOR_AGE;
    const isLoyalMember = shopper.memberYears > LOYAL_MEMBER_YEARS;
    return isSenior && isLoyalMember;
  }
  ```

### CW-1.6 自我文件化與有效註解

+ 強度 : 應
+ 要求 :
  - 註解應用於解釋 Why：業務規則、演算法取捨、規避外部 Bug 的原因。
  - 註解不應重複描述 What；What 由程式碼本身表達。
+ 寫法 :
  - TSDoc（`/** ... */`）不重複標註型別；`@param`、`@returns` 只寫型別無法表達的限制與原因。
  - 可由型別表達的說明改以型別表達，例如以 `readonly` 取代「請勿修改」、以 `enum` 取代「可用的值為」。
  - 以 `@ts-expect-error` 規避外部型別定義的錯誤時，於同一行註明原因；避免 `@ts-ignore`，原因消失後不會產生提示。
+ 範例 :
  ```ts
  function canSendPayment(amountInCents: number): boolean {
    // 外部金流 API 收到金額為 0 的請求時會回傳錯誤，故 0 元訂單不送出付款請求。
    return amountInCents > 0;
  }
  ```

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 所有來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式。
  - 發現輸入違反前置條件時，必須立即中止執行並回報明確錯誤。
  - 未通過邊界驗證的輸入不得進入內部狀態。
  - 依 AR-1，寬容僅限可安全忽略的未知擴充欄位；已知欄位違反型別、範圍或格式時一律快速失敗，不得做猜測式修正。
+ 寫法 :
  - 型別註記於編譯後不存在，不會驗證執行期的資料；外部輸入須以 `unknown` 接收，不得以 `as` 斷言為內部型別。
  - `JSON.parse` 的回傳型別為 `any`，須立即指派給標註為 `unknown` 的變數。
  - 驗證函式接收 `unknown`、回傳內部型別，並只取出已定義的欄位；未知欄位不帶入內部狀態。
  - 數值以 `Number.isInteger` 或 `Number.isFinite` 檢查，排除 `NaN` 與 `Infinity`；不得以 `parseInt` 寬鬆解析或 `??` 預設值修正已知欄位的錯誤值。
  - 錯誤訊息須指出欄位名稱與實際值。
+ 範例 : 型別、長度、格式與範圍皆於邊界驗證，未知欄位被忽略。
  ```ts
  const SKU_LENGTH = 8;
  const SKU_FORMAT = /^[A-Z]{2}\d{6}$/;
  const MIN_QUANTITY = 1;
  const MAX_QUANTITY = 999;

  class InvalidInputError extends Error {
    constructor(fieldName: string, actualValue: unknown) {
      super(`欄位 ${fieldName} 不符合規格，實際值：${JSON.stringify(actualValue)}`);
      this.name = 'InvalidInputError';
    }
  }

  interface OrderLine {
    readonly sku: string;
    readonly quantity: number;
  }

  function isRecord(candidate: unknown): candidate is Readonly<Record<string, unknown>> {
    return typeof candidate === 'object' && candidate !== null && !Array.isArray(candidate);
  }

  function parseSku(candidate: unknown): string {
    if (typeof candidate !== 'string') throw new InvalidInputError('sku', candidate);
    if (candidate.length !== SKU_LENGTH) throw new InvalidInputError('sku', candidate);
    if (!SKU_FORMAT.test(candidate)) throw new InvalidInputError('sku', candidate);
    return candidate;
  }

  function parseQuantity(candidate: unknown): number {
    if (typeof candidate !== 'number') throw new InvalidInputError('quantity', candidate);
    if (!Number.isInteger(candidate)) throw new InvalidInputError('quantity', candidate);
    const isInRange = candidate >= MIN_QUANTITY && candidate <= MAX_QUANTITY;
    if (!isInRange) throw new InvalidInputError('quantity', candidate);
    return candidate;
  }

  export function parseOrderLine(messageText: string): OrderLine {
    const message: unknown = JSON.parse(messageText);
    if (!isRecord(message)) throw new InvalidInputError('message', message);
    return { sku: parseSku(message['sku']), quantity: parseQuantity(message['quantity']) };
  }
  ```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 絕不撰寫空的 `catch` 區塊。
  - 捕捉異常後，至少須記錄完整上下文日誌，或轉換為具備業務語意的領域異常向上傳遞。
+ 寫法 :
  - 捕捉的變數型別須為 `unknown`（TypeScript 6 預設啟用的 `strict` 包含 `useUnknownInCatchVariables`），以 `instanceof` 縮窄後再使用。
  - 只能拋出 `Error` 或其子類別；字串與一般物件不含堆疊資訊。
  - 轉換異常時須以 `cause` 保留原始異常。
  - Promise 的拒絕同屬異常：每個 Promise 須被 `await`、回傳，或接上會記錄或轉換異常的 `catch`；不得撰寫 `.catch(() => {})`。
  - `Promise.allSettled` 不會因個別 Promise 遭拒絕而拋出異常，須逐一處理狀態為 `rejected` 的結果。
  - 於 `try` 內回傳 Promise 時須寫為 `return await`，否則拒絕不會進入該處的 `catch`。
  - 不得於 `finally` 內使用 `return` 或 `throw`，否則會覆蓋進行中的異常。
+ 範例 :
  ```ts
  import type { OrderRepository } from './order-repository.js';

  class OrderSaveError extends Error {
    constructor(orderId: string, cause: unknown) {
      super(`訂單 ${orderId} 儲存失敗`, { cause });
      this.name = 'OrderSaveError';
    }
  }

  export async function saveOrder(repository: OrderRepository, orderId: string): Promise<void> {
    try {
      await repository.insert(orderId);
    } catch (error: unknown) {
      throw new OrderSaveError(orderId, error);
    }
  }
  ```

### CW-5.3 不使用異常控制正常流程

+ 強度 : 應
+ 要求 :
  - 異常機制應僅用於非預期的錯誤狀況。
  - 可預期的業務分支（如查無資料、餘額不足）應透過明確的回傳型別表達。
  - 不應以拋出與捕捉異常實作可預期的業務分支。
+ 寫法 :
  - 標準函式庫沒有 `Option` 與 `Result`；查無資料以 `TValue | undefined` 表達，具失敗原因的結果以可辨識聯合表達。
  - 以布林欄位 `isOk` 作為辨識欄位，檢查後才能取得 `value` 或 `failure`；失敗原因以 `enum` 或 `readonly` 物件表達。
  - 避免以 `-1` 或空字串等特殊值代表失敗，型別無法區分其與正常值。
  - 專案中共用同一個 `Result` 型別。
+ 範例 :
  ```ts
  // result.ts
  export type Result<TValue, TFailure> =
    | { readonly isOk: true; readonly value: TValue }
    | { readonly isOk: false; readonly failure: TFailure };
  ```
  ```ts
  // account.ts
  import type { Result } from './result.js';

  export interface Account {
    readonly id: string;
    readonly balanceInCents: number;
  }

  export enum WithdrawalFailure {
    InsufficientBalance = 'INSUFFICIENT_BALANCE',
  }

  export function findAccount(accounts: readonly Account[], accountId: string): Account | undefined {
    return accounts.find((account) => account.id === accountId);
  }

  export function withdraw(account: Account, amountInCents: number): Result<Account, WithdrawalFailure> {
    if (account.balanceInCents < amountInCents) {
      return { isOk: false, failure: WithdrawalFailure.InsufficientBalance };
    }

    const balanceInCents = account.balanceInCents - amountInCents;
    return { isOk: true, value: { ...account, balanceInCents } };
  }
  ```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 檔案控制代碼、資料庫連線、網路 Socket 與互斥鎖等非記憶體資源，必須透過語言提供的自動釋放機制管理。
  - 資源釋放必須在發生異常時仍獲得保證。
+ 寫法 :
  - 同步釋放的資源須以 `using` 宣告，非同步釋放的資源須以 `await using` 宣告；離開區塊時依宣告的相反順序釋放。
  - 自行撰寫的資源類別須實作 `Disposable`（`[Symbol.dispose]`）或 `AsyncDisposable`（`[Symbol.asyncDispose]`）。
  - 第三方資源未實作上述介面時，須以包裝類別實作，或交由 `DisposableStack.adopt`、`AsyncDisposableStack.adopt` 管理。
  - 取得資源的敘述須直接位於 `using` 宣告，或直接作為 `DisposableStack.use`、`adopt` 的引數；先以 `const` 取得再於其他位置釋放，兩者之間拋出異常時會遺漏釋放。
  - 在使用資源的函式中回傳 Promise 時須寫為 `return await`；否則資源會在操作完成前釋放。
  - 不得依賴 `FinalizationRegistry` 或垃圾回收釋放資源，其執行時機不確定。
+ 範例 :
  ```ts
  import { openConnection, type Connection } from './connection.js';

  class OrderDatabase implements AsyncDisposable {
    readonly #connection: Connection;

    private constructor(connection: Connection) {
      this.#connection = connection;
    }

    static async open(connectionUrl: string): Promise<OrderDatabase> {
      return new OrderDatabase(await openConnection(connectionUrl));
    }

    async countOrders(): Promise<number> {
      return await this.#connection.countRows('orders');
    }

    async [Symbol.asyncDispose](): Promise<void> {
      await this.#connection.close();
    }
  }

  export async function countStoredOrders(connectionUrl: string): Promise<number> {
    await using database = await OrderDatabase.open(connectionUrl);
    return await database.countOrders();
  }
  ```

### CW-5.5 併發安全與執行緒紀律

+ 強度 : 應
+ 要求 : 避免多執行緒共享可變狀態；必須共享時，依下列三項細則處理。
+ 寫法 :
  - 同一執行緒的 JavaScript 程式碼不會同時執行，但 `await` 會讓出執行權，其他非同步流程可能於此時改寫共用狀態；跨越 `await` 的「讀取後寫回」視為共享可變狀態。
  - 不含 `await` 的同步區塊不會被同一執行緒的其他流程交錯執行，不需要鎖；優先將讀取與寫回放在同一段同步程式碼中。
  - 平行的非同步工作各自回傳結果，再由 `Promise.all` 彙整，不應各自寫入外層的變數。
  - 工作執行緒之間優先以複製的訊息傳遞資料；避免以 `SharedArrayBuffer` 共享記憶體，必須使用時以 `Atomics` 存取。
  - ECMAScript 標準函式庫沒有非同步互斥鎖；以 Promise 鏈實作，以 `Promise.withResolvers`（ES2024）取得釋放函式，並回傳 `Disposable` 使釋放符合 CW-5.4。
+ 範例 : 各工作回傳自己的結果，完成後才彙整。
  ```ts
  async function countAllVisits(
    pageIds: readonly string[],
    countVisits: (pageId: string) => Promise<number>,
  ): Promise<number> {
    const visitCounts = await Promise.all(pageIds.map((pageId) => countVisits(pageId)));
    return visitCounts.reduce((subtotal, visitCount) => subtotal + visitCount, 0);
  }
  ```

#### 鎖的取得順序

+ 強度 : 應
+ 要求 : 必須共享可變狀態時，應確保鎖的取得順序一致，以預防死鎖。
+ 寫法 : 依固定的鍵（如識別碼）排序後依序取得；避免以 `Promise.all` 同時取得多把鎖，其取得順序不固定。同一把鎖不重複取得，範例的 `Mutex` 不可重入。

#### 臨界區範圍

+ 強度 : 應
+ 要求 : 應將臨界區範圍縮小至最低限度。
+ 寫法 : 鎖以 `using` 或 `DisposableStack` 持有，並以函式或 `{ }` 區塊界定其範圍；與共享狀態無關的計算移至區塊之外。

#### 持有鎖期間的 I/O（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 : 絕不在持有鎖的期間執行耗時的外部網路 I/O。
+ 寫法 : 外部網路呼叫的 `await` 必須在取得鎖之前完成，或在釋放鎖之後才開始；先取得結果，再進入臨界區更新共享狀態。

三項細則的範例 : 兩份庫存檔案的紀錄需一併寫入，寫入期間含有本機檔案的 `await`，故以鎖保護。單位成本於鎖外取得，鎖依檔案路徑排序取得，且臨界區只包含寫入。`StockFile.lock()` 回傳該檔案所屬 `Mutex` 的 `acquire()` 結果。

```ts
// mutex.ts
export class Mutex {
  #lastRelease: Promise<void> = Promise.resolve();

  async acquire(): Promise<Disposable> {
    const previousRelease = this.#lastRelease;
    const { promise: currentRelease, resolve: release } = Promise.withResolvers<void>();
    this.#lastRelease = currentRelease;
    await previousRelease;
    return { [Symbol.dispose]: () => release() };
  }
}
```
```ts
// stock-transfer.ts
import type { StockFile } from './stock-file.js';
import { fetchUnitCost } from './supplier-client.js';

interface StockTransfer {
  readonly source: StockFile;
  readonly target: StockFile;
  readonly sku: string;
  readonly quantity: number;
}

export async function transferStock({ source, target, sku, quantity }: StockTransfer): Promise<void> {
  if (source.path === target.path) throw new Error(`來源與目的為同一份庫存檔案：${source.path}`);

  const unitCostInCents = await fetchUnitCost(sku);
  const isSourceFirst = source.path < target.path;
  const [firstFile, secondFile] = isSourceFirst ? [source, target] : [target, source];

  using heldLocks = new DisposableStack();
  heldLocks.use(await firstFile.lock());
  heldLocks.use(await secondFile.lock());
  await source.appendEntry({ sku, quantityChange: -quantity, unitCostInCents });
  await target.appendEntry({ sku, quantityChange: quantity, unitCostInCents });
}
```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 進行任何結構重構前，必須先確保具備自動化單元測試保護網；缺少測試時須先補齊，再進行重構。
  - 重構必須以小步提交進行，並持續驗證。
  - 改變外部可觀察行為的變更不屬於重構，不得混入重構的提交。
+ 寫法 :
  - 型別檢查不得取代測試：`tsc --noEmit` 只能驗證型別相容，無法驗證行為。
  - 每次提交前須同時通過 `tsc --noEmit` 與單元測試；型別檢查須依專案的 `tsconfig.json` 執行，不得於命令列只指定個別檔案。TypeScript 6 在目錄含有 `tsconfig.json` 而命令列另指定檔案時會產生錯誤。
  - 重構期間不得以 `any`、`as` 或 `@ts-ignore` 暫時消除編譯錯誤；型別錯誤代表仍有未更新之處。
  - 修改匯出的函式簽章時，須分步進行：新增新函式、逐一改寫呼叫端、移除舊函式，每一步各為一次提交。
+ 範例 : 將 `completeOrder` 中的計價邏輯抽為 `calculateTotal`。
  1. 為 `completeOrder` 的現有行為補齊單元測試並確認通過，提交。
  2. 抽出 `calculateTotal` 並由 `completeOrder` 呼叫，通過型別檢查與測試後提交。
  3. 將 `calculateTotal` 的參數改為 `readonly OrderItem[]`，通過型別檢查與測試後提交。

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 撰寫程式時必須落實安全編碼，包含輸出編碼與注入防禦。
  - 輸出編碼 : 資料輸出至其他直譯情境前，須依該情境編碼。
  - 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
  - 已通過 CW-5.1 驗證的資料用於查詢、指令或輸出時，仍須遵守本條目。
+ 寫法 :
  - 樣板字串只做字串拼接，不會編碼；不得以樣板字串將未編碼的外部資料組成 SQL、HTML 或系統指令。
  - 查詢文字與參數值須分開傳遞；可用標籤樣板（Tagged Template）將插入值轉為參數。
  - 輸出至 HTML 前須編碼 `&`、`<`、`>`、`"`、`'`；輸出至 URL 的片段須以 `encodeURIComponent` 編碼。
  - 不得將外部資料傳入 `eval`、`new Function`，或以字串形式傳入 `setTimeout`。
  - 系統指令的引數須以陣列逐項傳遞，不得經由 shell 解譯拼接後的字串。
  - 以外部資料作為鍵時須使用 `Map`，不得直接寫入一般物件，以免 `__proto__` 等鍵改變原型。
  - 外部資料須先以 `RegExp.escape`（ES2025）跳脫，才能傳入 `new RegExp`。
+ 適用邊界 : 本條目只涵蓋語言與標準函式庫層面的寫法；框架提供的機制由框架規約規範。
+ 範例 : 插入值成為查詢參數，文字輸出至 HTML 前先行編碼，關鍵字跳脫後才組成正規表示式。參數標記的形式（此處為 `$1`）依資料庫驅動而定。
  ```ts
  // query.ts
  export interface ParameterizedQuery {
    readonly text: string;
    readonly parameters: readonly unknown[];
  }

  export function buildQuery(
    fragments: TemplateStringsArray,
    ...parameters: readonly unknown[]
  ): ParameterizedQuery {
    const text = fragments.reduce((query, fragment, position) => `${query}$${position}${fragment}`);
    return { text, parameters };
  }

  export function buildCustomerQuery(email: string): ParameterizedQuery {
    return buildQuery`SELECT id, name FROM customers WHERE email = ${email}`;
  }
  ```
  ```ts
  // html.ts
  const HTML_ENTITIES: ReadonlyMap<string, string> = new Map([
    ['&', '&amp;'],
    ['<', '&lt;'],
    ['>', '&gt;'],
    ['"', '&quot;'],
    ["'", '&#39;'],
  ]);

  export function encodeHtml(text: string): string {
    return text.replace(/[&<>"']/g, (character) => HTML_ENTITIES.get(character) ?? character);
  }

  export function renderComment(comment: string): string {
    return `<p>${encodeHtml(comment)}</p>`;
  }
  ```
  ```ts
  // keyword-pattern.ts
  export function createKeywordPattern(keyword: string): RegExp {
    return new RegExp(RegExp.escape(keyword), 'iu');
  }
  ```

## 設計模式

各條目說明模式封裝的變化點、引入時機與 TypeScript 的寫法。範例情境皆已符合 CW-3.1 所列的引入準則。

### CW-3.1 創建型模式（Creational）

創建型模式將物件的建立與使用分離，使用端不依賴具體類別與組裝步驟。

引入準則（CW-3.4、SD-2.3、SD-2.6、AR-3） :

+ 強度 : 應
+ 要求 :
  - 應先寫出直接清晰的實作，不應為尚未出現的變化預先引入設計模式。
  - 「業務規則確實出現第二或第三種變體」與「導致既有程式碼頻繁修改」兩項條件同時成立時，應重構引入對應的設計模式；預期或假設的變體不計入，僅變體數量達到時優先維持直接實作。
  - 應以重構既有直接實作的方式引入，封裝對象為實際出現變體所對應的變化點；變化點尚未明確時，優先維持直接實作。
  - 符合條件前不應預留擴充點，亦不應僅為滿足 SD-2.6 預先建立抽象，高階模組可直接依賴具體實作；符合後應引入擴充點，並依 SD-2.6 引入抽象。
+ 寫法 :
  - 引入前以函式、物件字面值與 `switch` 直接實作；不預先宣告只有一個實作的 `interface`。
  - 引入時優先使用語言既有的構件：單一操作的變化點以函式型別表達，多個操作的變化點以 `interface` 表達。
  - 引入模式屬於結構重構，依 CW-5.6 進行。
+ 理由 : 避免過度設計；變體出現前引入的模式，封裝的是預測而非已出現的變化。

此引入準則適用於 CW-3.1、CW-3.2 與 CW-3.3 的所有模式，各條目只列出編號 CW-3.4 與該模式的具體時機。

依據 : 設計模式應用原理知識「CW-3.1 創建型模式」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」「AR-3 預留擴充 ⇄ 不預先抽象」、模組、元件與物件導向設計原理憲章「SD-2.3 OCP」「SD-2.6 DIP」

#### Factory Method／Abstract Factory（工廠方法／抽象工廠）

+ 變化點 : 使用端所建立的具體產品；Abstract Factory 為整組互相搭配的產品。
+ 引入時機（CW-3.4） :
  - Factory Method : 同一段流程需建立的產品已有第二或第三種，且每次新增皆修改流程中的建立程式碼。
  - Abstract Factory : 需一起替換的產品家族已有第二或第三組，且每次新增皆修改多處建立程式碼。
  - 在此之前，直接以 `new` 或建立函式取得產品。
+ 寫法 :
  - Factory Method 以傳入的建立函式（`() => Product`）表達，取代由子類別覆寫工廠方法，符合 SD-2.10。
  - Abstract Factory 以含有多個建立函式的 `interface` 表達，每個產品家族為一個符合該介面的物件。
+ 範例 : 發票與收據需依地區成對替換，地區已出現兩種且每次調整皆修改結帳程式碼。
  ```ts
  interface TaxDocument {
    readonly render: (amount: number) => string;
  }

  interface TaxDocumentFactory {
    readonly createInvoice: () => TaxDocument;
    readonly createReceipt: () => TaxDocument;
  }

  export const taiwanDocumentFactory: TaxDocumentFactory = {
    createInvoice: () => ({ render: (amount) => `統一發票 ${amount}` }),
    createReceipt: () => ({ render: (amount) => `收據 ${amount}` }),
  };

  export const japanDocumentFactory: TaxDocumentFactory = {
    createInvoice: () => ({ render: (amount) => `適格請求書 ${amount}` }),
    createReceipt: () => ({ render: (amount) => `領収書 ${amount}` }),
  };

  export function renderDocuments(factory: TaxDocumentFactory, amount: number): readonly string[] {
    const documents = [factory.createInvoice(), factory.createReceipt()];
    return documents.map((taxDocument) => taxDocument.render(amount));
  }
  ```

依據 : 設計模式應用原理知識「Factory Method / Abstract Factory」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Builder（建造者）

+ 變化點 : 相同建構步驟所產生的表示。
+ 引入時機（CW-3.4） : 同一組建構步驟的輸出表示已有第二或第三種，且每次新增皆修改組裝流程。在此之前，直接以函式組裝。
+ 寫法 :
  - 可選參數眾多的情境以參數物件表達（見 CW-2.1「參數物件」），具名欄位與 `?` 已提供 Builder 的具名與省略效果，不另建 Builder。
  - Builder 的設定方法回傳新的 Builder，不改寫自身，符合 CW-2.3；只有 `build` 回傳成品，外部取不到組裝中的內容。
+ 範例 : 月報已有純文字與 HTML 兩種表示，`composeMonthlyReport` 以相同步驟建構。
  ```ts
  import { encodeHtml } from './html.js';

  interface ReportBuilder {
    readonly addHeading: (text: string) => ReportBuilder;
    readonly addParagraph: (text: string) => ReportBuilder;
    readonly build: () => string;
  }

  export function createTextReportBuilder(lines: readonly string[] = []): ReportBuilder {
    return {
      addHeading: (text) => createTextReportBuilder([...lines, `[${text}]`]),
      addParagraph: (text) => createTextReportBuilder([...lines, text]),
      build: () => lines.join('\n'),
    };
  }

  export function createHtmlReportBuilder(elements: readonly string[] = []): ReportBuilder {
    return {
      addHeading: (text) => createHtmlReportBuilder([...elements, `<h1>${encodeHtml(text)}</h1>`]),
      addParagraph: (text) => createHtmlReportBuilder([...elements, `<p>${encodeHtml(text)}</p>`]),
      build: () => elements.join(''),
    };
  }

  export function composeMonthlyReport(builder: ReportBuilder, month: string, summary: string): string {
    return builder.addHeading(month).addParagraph(summary).build();
  }
  ```

依據 : 設計模式應用原理知識「Builder」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Singleton（單例）

+ 變化點 : 唯一實例所採用的具體實作。
+ 引入時機（CW-3.4） : 唯一實例的具體實作已有第二或第三種，且每次替換皆修改各使用端。在此之前，於程式進入點建立一次並以引數傳入即可；「只需要一個實例」本身不是變化點。
+ 寫法 :
  - 唯一性由程式進入點維持：只在該處建立一次，再依 SD-2.6 注入使用端。
  - 不採用 `getInstance()` 形式的全域存取點；使用端對它的依賴不出現在簽章中，與 SD-2.6 的依賴注入牴觸。
  - ES Module 於同一模組圖中只求值一次，模組層級的 `const` 即為單一實例；此形式只用於不可變的常數，不用於可變狀態。
+ 範例 : 識別碼產生器已有循序與時間戳記兩種實作，所有服務檯共用一個實例。
  ```ts
  type IdGenerator = () => string;

  export function createSequentialIdGenerator(): IdGenerator {
    let lastSequence = 0;
    return () => {
      lastSequence += 1;
      return String(lastSequence);
    };
  }

  export function createTimestampIdGenerator(readClock: () => number): IdGenerator {
    const generateSequence = createSequentialIdGenerator();
    return () => `${readClock()}-${generateSequence()}`;
  }

  class TicketDesk {
    readonly #generateId: IdGenerator;

    constructor(generateId: IdGenerator) {
      this.#generateId = generateId;
    }

    issueTicket(): string {
      return `ticket-${this.#generateId()}`;
    }
  }

  export function openTicketDesks(): readonly TicketDesk[] {
    const generateSharedId = createTimestampIdGenerator(() => Date.now());
    return [new TicketDesk(generateSharedId), new TicketDesk(generateSharedId)];
  }
  ```

依據 : 設計模式應用原理知識「Singleton」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

### CW-3.2 結構型模式（Structural）

結構型模式以包裝物件持有另一個物件並轉送請求，於不修改原物件的前提下轉換介面、增添職責或控制存取。引入時機依 CW-3.4，內容見 CW-3.1。

+ 寫法 :
  - 包裝以接收原物件、回傳相同或目標介面的函式表達，或以持有 `readonly` 參考的類別表達。
  - 使用函式包裝時，回傳的物件標註介面型別，使遺漏的成員於編譯期被檢出。

依據 : 設計模式應用原理知識「CW-3.2 結構型模式」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Adapter（轉接器）

+ 變化點 : 外部類別或服務的介面。
+ 引入時機（CW-3.4） : 功能相同而介面不同的外部來源已有第二或第三種，且每次新增皆修改業務程式碼。只有一個外部來源時，直接呼叫即可。
+ 寫法 :
  - 目標介面以內部的業務用語宣告，不含外部套件的型別。
  - 採用物件轉接器；類別轉接器依賴繼承，與 SD-2.10 牴觸，不採用。
  - 結構型別使介面已相符的物件可直接傳入，不需要轉接器。
+ 範例 : 已串接兩家簡訊供應商，方法名稱與參數順序不同。
  ```ts
  import type { AlphaSmsClient } from './alpha-sms.js';
  import type { BetaSmsClient } from './beta-sms.js';

  interface SmsSender {
    readonly sendSms: (phoneNumber: string, content: string) => Promise<void>;
  }

  export function adaptAlphaSms(client: AlphaSmsClient): SmsSender {
    return {
      sendSms: async (phoneNumber, content) => {
        await client.deliver({ to: phoneNumber, body: content });
      },
    };
  }

  export function adaptBetaSms(client: BetaSmsClient): SmsSender {
    return {
      sendSms: async (phoneNumber, content) => {
        await client.push(content, phoneNumber);
      },
    };
  }
  ```

依據 : 設計模式應用原理知識「Adapter」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Decorator（裝飾者）

+ 變化點 : 附加於同一介面的職責及其組合。
+ 引入時機（CW-3.4） : 附加職責的組合已有第二或第三種，且每次調整皆修改原類別。只有一種附加職責時，直接寫於呼叫處或原類別。
+ 寫法 :
  - 以高階函式包裝：參數與回傳值為同一介面，組裝順序決定執行順序，最外層最先執行。
  - ECMAScript 裝飾器的 `@decorator` 語法於類別定義時套用，無法逐一物件組合，與本模式為不同機制；需於執行期組合職責時使用函式包裝。
+ 範例 : 匯率查詢依使用情境組合快取與查詢紀錄。
  ```ts
  type FetchRate = (currencyCode: string) => Promise<number>;

  export function addRateCache(fetchRate: FetchRate): FetchRate {
    const cachedRates = new Map<string, number>();
    return async (currencyCode) => {
      const cachedRate = cachedRates.get(currencyCode);
      if (cachedRate !== undefined) return cachedRate;

      const rate = await fetchRate(currencyCode);
      cachedRates.set(currencyCode, rate);
      return rate;
    };
  }

  export function addRateLog(fetchRate: FetchRate, writeLog: (entry: string) => void): FetchRate {
    return async (currencyCode) => {
      const rate = await fetchRate(currencyCode);
      writeLog(JSON.stringify({ currencyCode, rate }));
      return rate;
    };
  }

  export function createReportingFetchRate(
    fetchRate: FetchRate,
    writeLog: (entry: string) => void,
  ): FetchRate {
    return addRateCache(addRateLog(fetchRate, writeLog));
  }
  ```

依據 : 設計模式應用原理知識「Decorator」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Facade（外觀）

+ 變化點 : 子系統的組成與呼叫順序。
+ 引入時機（CW-3.4） : 子系統的呼叫流程已有第二或第三種變體，且每次調整皆需修改多個使用端。只有一個使用端時，直接呼叫子系統。
+ 寫法 :
  - 以模組作為外觀：只 `export` 高階函式，子系統的類別與函式不重新匯出。
  - 外觀函式只協調呼叫順序與資料傳遞，不加入業務計算，符合 CW-2.1 與 CW-1.4。
+ 範例 : 一般訂單與預購訂單的結帳流程不同，網頁、客服與排程皆改由外觀進入。
  ```ts
  // checkout.ts
  import { reserveIncomingStock, reserveStock } from './inventory.js';
  import { authorizePayment, capturePayment } from './payment.js';
  import { scheduleShipment } from './shipping.js';

  export async function checkOutOrder(orderId: string): Promise<void> {
    await reserveStock(orderId);
    await capturePayment(orderId);
    await scheduleShipment(orderId);
  }

  export async function checkOutPreorder(orderId: string): Promise<void> {
    await reserveIncomingStock(orderId);
    await authorizePayment(orderId);
  }
  ```

依據 : 設計模式應用原理知識「Facade」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Proxy（代理）

+ 變化點 : 對同一物件的存取控制方式，如延遲建立、權限檢查或結果快取。
+ 引入時機（CW-3.4） : 存取控制方式已有第二或第三種，且每次調整皆修改真實物件或使用端。只有一種控制方式時，直接寫於該物件內。
+ 寫法 :
  - 代理與真實物件實作同一介面，使用端無須區分；代理不得改變契約，見 SD-2.4。
  - 以明確撰寫的包裝函式或類別為主；內建的 `Proxy` 物件以字串鍵攔截成員，攔截邏輯不受型別檢查，僅用於成員無法事先列舉的情形。
+ 範例 : 地區資料庫的載入成本高，部分程序需延遲開啟、部分程序需限制查詢範圍；介面契約載明無法查詢時回傳 `undefined`。
  ```ts
  interface RegionLookup {
    /** 查無地區或不允許查詢時回傳 undefined，使呼叫端以同一分支處理。 */
    readonly findRegion: (postalCode: string) => Promise<string | undefined>;
  }

  export function createLazyLookup(openLookup: () => Promise<RegionLookup>): RegionLookup {
    let openedLookup: Promise<RegionLookup> | undefined;
    return {
      findRegion: async (postalCode) => {
        openedLookup ??= openLookup();
        const lookup = await openedLookup;
        return await lookup.findRegion(postalCode);
      },
    };
  }

  export function createRestrictedLookup(
    lookup: RegionLookup,
    canQuery: (postalCode: string) => boolean,
  ): RegionLookup {
    return {
      findRegion: async (postalCode) => {
        if (!canQuery(postalCode)) return undefined;
        return await lookup.findRegion(postalCode);
      },
    };
  }
  ```

依據 : 設計模式應用原理知識「Proxy」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

### CW-3.3 行為型模式（Behavioral）

行為型模式將條件分支所選擇的行為抽為可替換的物件或函式，由持有者委派執行。引入時機依 CW-3.4，內容見 CW-3.1。

+ 寫法 :
  - 只含單一操作的行為以函式表達；需要多個操作時才使用 `interface`。
  - 引入前的分支以 `switch` 搭配 `satisfies never` 撰寫（見 CW-2.4），新增變體時由編譯器指出所有需修改之處，可作為判斷「頻繁修改」的依據。

依據 : 設計模式應用原理知識「CW-3.3 行為型模式」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Strategy（策略）

+ 變化點 : 可互換的演算法。
+ 引入時機（CW-3.4） : 同一計算已有第二或第三種演算法，且每次新增皆修改同一段分支。只有一種時，以單一函式直接實作。
+ 寫法 : 策略以函式型別表達；需要設定值的策略以回傳函式的函式建立。使用端接收策略作為參數，不包含選擇策略的分支。
+ 範例 : 計價規則已有原價、折扣與滿額折抵三種。
  ```ts
  type PricingRule = (subtotalInCents: number) => number;

  interface ThresholdRebate {
    readonly thresholdInCents: number;
    readonly rebateInCents: number;
  }

  export const keepRegularPrice: PricingRule = (subtotalInCents) => subtotalInCents;

  export function createRateDiscount(payableRate: number): PricingRule {
    return (subtotalInCents) => Math.round(subtotalInCents * payableRate);
  }

  export function createThresholdRebate({
    thresholdInCents,
    rebateInCents,
  }: ThresholdRebate): PricingRule {
    return (subtotalInCents) => {
      if (subtotalInCents < thresholdInCents) return subtotalInCents;
      return Math.max(subtotalInCents - rebateInCents, 0);
    };
  }

  export function calculatePayable(
    itemPricesInCents: readonly number[],
    applyPricing: PricingRule,
  ): number {
    const subtotalInCents = itemPricesInCents.reduce((subtotal, price) => subtotal + price, 0);
    return applyPricing(subtotalInCents);
  }
  ```

依據 : 設計模式應用原理知識「Strategy」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### State（狀態）

+ 變化點 : 隨狀態而異的行為與狀態轉移。
+ 引入時機（CW-3.4） : 狀態已有第二或第三種且各有不同行為，每次新增皆修改多個操作中相同的分支。在此之前，以 `enum` 與 `switch` 表達。
+ 寫法 :
  - 每個狀態為一個符合共同介面的物件；不含可變資料的狀態物件以模組層級的 `const` 共用。
  - 轉移以回傳下一個狀態表達，不改寫目前的物件，符合 CW-2.3；不允許的轉移屬可預期的分支，依 CW-5.3 以 `Result` 表達。
+ 範例 : 訂單已有待付款、已付款與已出貨三種狀態，付款與出貨在各狀態下的行為不同。
  ```ts
  import type { Result } from './result.js';

  enum TransitionFailure {
    NotPaid = 'NOT_PAID',
    AlreadyPaid = 'ALREADY_PAID',
    AlreadyShipped = 'ALREADY_SHIPPED',
  }

  type Transition = Result<OrderState, TransitionFailure>;

  interface OrderState {
    readonly label: string;
    readonly pay: () => Transition;
    readonly ship: () => Transition;
  }

  const pendingState: OrderState = {
    label: '待付款',
    pay: () => ({ isOk: true, value: paidState }),
    ship: () => ({ isOk: false, failure: TransitionFailure.NotPaid }),
  };

  const paidState: OrderState = {
    label: '已付款',
    pay: () => ({ isOk: false, failure: TransitionFailure.AlreadyPaid }),
    ship: () => ({ isOk: true, value: shippedState }),
  };

  const shippedState: OrderState = {
    label: '已出貨',
    pay: () => ({ isOk: false, failure: TransitionFailure.AlreadyPaid }),
    ship: () => ({ isOk: false, failure: TransitionFailure.AlreadyShipped }),
  };

  interface TrackedOrder {
    readonly id: string;
    readonly state: OrderState;
  }

  export function createTrackedOrder(id: string): TrackedOrder {
    return { id, state: pendingState };
  }

  export function payOrder(order: TrackedOrder): Result<TrackedOrder, TransitionFailure> {
    const transition = order.state.pay();
    if (!transition.isOk) return transition;
    return { isOk: true, value: { ...order, state: transition.value } };
  }
  ```

依據 : 設計模式應用原理知識「State」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Observer（觀察者）

+ 變化點 : 關心同一變化的接收者。
+ 引入時機（CW-3.4） : 同一變化的接收者已有第二或第三個，且每次新增皆修改發出變化的程式碼。只有一個接收者時，直接呼叫。
+ 寫法 :
  - 觀察者以函式型別表達，事件為 `readonly` 物件。
  - `subscribe` 回傳 `Disposable`，訂閱期間以 `using` 界定；未解除的訂閱會使觀察者持續被參照。
  - 範例的通知為同步呼叫，任一觀察者拋出異常會中止其後的通知並傳至發布端；觀察者需隔離失敗時，於自身內處理並依 CW-5.2 記錄。
+ 範例 : 訂單成立後，寄信、統計與庫存皆需接收通知。
  ```ts
  interface OrderPlaced {
    readonly orderId: string;
    readonly placedAtMs: number;
  }

  type OrderObserver = (event: OrderPlaced) => void;

  export class OrderEvents {
    readonly #observers = new Set<OrderObserver>();

    subscribe(observer: OrderObserver): Disposable {
      this.#observers.add(observer);
      return {
        [Symbol.dispose]: () => {
          this.#observers.delete(observer);
        },
      };
    }

    publish(event: OrderPlaced): void {
      for (const notifyObserver of this.#observers) {
        notifyObserver(event);
      }
    }
  }
  ```

依據 : 設計模式應用原理知識「Observer」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Command（命令）

+ 變化點 : 被發出、儲存或撤銷的請求。
+ 引入時機（CW-3.4） : 需排隊、記錄或撤銷的操作已有第二或第三種，且每次新增皆修改執行與撤銷的分支。在此之前，直接呼叫函式。
+ 寫法 :
  - 不含撤銷的命令以閉包（`() => void` 或 `() => Promise<void>`）表達；需要撤銷時以含 `execute` 與 `undo` 的 `interface` 表達。
  - 命令接收目前內容並回傳新內容，歷史清單以 `readonly` 陣列保存，符合 CW-2.3。
  - 命令需序列化時，以 `readonly` 資料物件表達請求；閉包無法序列化。
+ 範例 : 編輯器已有改名與附加內文兩種可撤銷的操作。
  ```ts
  interface Article {
    readonly title: string;
    readonly body: string;
  }

  interface EditCommand {
    readonly execute: (article: Article) => Article;
    readonly undo: (article: Article) => Article;
  }

  interface EditHistory {
    readonly article: Article;
    readonly executedCommands: readonly EditCommand[];
  }

  export function createRenameCommand(previousTitle: string, nextTitle: string): EditCommand {
    return {
      execute: (article) => ({ ...article, title: nextTitle }),
      undo: (article) => ({ ...article, title: previousTitle }),
    };
  }

  export function createAppendCommand(addedText: string): EditCommand {
    return {
      execute: (article) => ({ ...article, body: article.body + addedText }),
      undo: (article) => ({
        ...article,
        body: article.body.slice(0, article.body.length - addedText.length),
      }),
    };
  }

  export function executeCommand(history: EditHistory, command: EditCommand): EditHistory {
    return {
      article: command.execute(history.article),
      executedCommands: [...history.executedCommands, command],
    };
  }

  export function undoLastCommand(history: EditHistory): EditHistory {
    const lastCommand = history.executedCommands.at(-1);
    if (lastCommand === undefined) return history;

    return {
      article: lastCommand.undo(history.article),
      executedCommands: history.executedCommands.slice(0, -1),
    };
  }
  ```

依據 : 設計模式應用原理知識「Command」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Template Method（模板方法）

+ 變化點 : 固定流程中的個別步驟。
+ 引入時機（CW-3.4） : 步驟順序相同而步驟內容不同的流程已有第二或第三種，且每次調整順序皆修改多份流程。只有一種流程時，直接撰寫。
+ 寫法 :
  - 以繼承覆寫步驟的形式與 SD-2.10 牴觸；改以函式固定骨架，並以參數傳入各步驟，達成相同的骨架重用。
  - TypeScript 沒有 `final`，父類別的模板方法無法禁止覆寫；骨架寫成函式後，步驟順序不會被改變。
  - 掛鉤操作以可選的函式欄位表達，以 `?.()` 呼叫。
+ 範例 : 會員與商品的匯入皆依「讀取、轉換、儲存」進行，僅步驟內容不同。
  ```ts
  interface ImportSteps<TRecord> {
    readonly readLines: () => Promise<readonly string[]>;
    readonly parseLine: (line: string) => TRecord;
    readonly saveRecords: (records: readonly TRecord[]) => Promise<void>;
    readonly reportCompletion?: (recordCount: number) => void;
  }

  export async function runImport<TRecord>(steps: ImportSteps<TRecord>): Promise<void> {
    const lines = await steps.readLines();
    const records = lines.map((line) => steps.parseLine(line));
    await steps.saveRecords(records);
    steps.reportCompletion?.(records.length);
  }
  ```

依據 : 設計模式應用原理知識「Template Method」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

## 治理

+ 效力 : 本指南依憲章展開；同一事項另有規約規範時，以較細的規約為準；規約未規範的事項，先依本指南，再依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目與細則不適用「以較細的一層為準」，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離本指南強度為應的條目時，須於規約設計時說明衝突與理由，並於規約中制定規範；標示為可選手法者，規約可自行取捨，無須說明。
+ 承接 : SD-2.7、SD-2.8、SD-2.9 由模組規約規範；CW-5.7 由測試框架的框架規約規範；CW-5.8 的框架機制由框架規約規範。
+ 由規約決定的數值 : CW-2.1「參數物件」中參數過多的門檻。
+ 修訂程序 : 修訂先更新來源憲章或知識文件，再重新生成本指南，經開發人員確認後生效，並重跑依本指南展開的規約與其後的程式撰寫。「實踐」條目需成為要求時，先補入憲章再重新生成。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其展開未經說明不偏離本指南；撰寫程式時，於虛擬碼新舊比對與風險評估核對變更是否符合本指南。
+ 版本紀錄 :
  - 1.0.0 : 初版。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。
  - 1.1.0 : 次要版本，語言版本由 TypeScript 5.2 改為 TypeScript 6；依其預設編譯選項與 ES2025 標準函式庫補充寫法與範例。條目、強度與憲章要求不變。

**版本**: 1.1.0 | **通過日期**: 2026-12-22 | **最後修訂**: 2026-12-23
