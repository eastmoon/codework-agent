# TypeScript 語言範式指南（標準）

+ 依據 : 模組、元件與物件導向設計原理憲章, 函式、控制流與局部結構原理憲章, 整潔程式碼與可讀性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 軟體設計原則與程式設計範式知識

## 適用等級

### 等級與選用

+ 等級 : 標準。
+ 用途 : 一般工具與內部服務，要求行為穩定且易於局部理解與修改。
+ 語言版本 : TypeScript 6。
  - 型別檢查的敘述以 `strict` 啟用為前提；TypeScript 6 未指定 `strict` 時預設為啟用。
  - 範例使用 ES2025 的標準函式庫；TypeScript 6 未指定 `target` 時預設為 ES2025，未指定 `lib` 時隨 `target` 載入對應的標準函式庫與 DOM。
  - `using` 所需的 `Disposable` 等型別不在 ES2025 內，`lib` 需另外加入 `esnext.disposable`；指定 `lib` 後不再載入預設內容，`ES2025` 與 `DOM` 需一併列出。
  - `target` 與 `lib` 只決定語法轉換與型別宣告，不為執行環境補上缺少的 API；編譯選項與執行環境版本由規約決定。
+ 選用 : 同一次產出只指定一個等級，不同時指定其他等級的 TypeScript 語言範式指南；專案可存放多個等級。

### 不採用的條目

下列憲章條目於本等級不採用，理由為規模與變動頻率尚不足以回收抽象與解耦的成本。

| 編號 | 名稱 |
| --- | --- |
| SD-2.1 | 高內聚、低耦合 |
| SD-2.2 | SRP（單一職責原則） |
| SD-2.3 | OCP（開放封閉原則） |
| SD-2.5 | ISP（介面隔離原則） |
| SD-2.6 | DIP（依賴反轉原則） |
| SD-2.10 | 組合優於繼承 |
| SD-2.11 | 最小知識原則 / 迪米特法則 |
| CW-3.4 | 模式選用準則 |

## 範式

+ 標有「要求」的內容為規範，附憲章條目編號；標有「實踐」的內容描述 TypeScript 的寫法，不構成要求。
+ 同一項要求適用於多個範式時，只於最先對應的條目寫明，其他位置以「沿用條目」列出編號。

### 命令式

+ 沿用條目 : CW-2.2（要求見「函數式」的「純函數」）。

#### 可變狀態

+ 要求（CW-2.3） :
  - 變數應預設以 `const` 宣告，僅在確實需要重新指派時使用 `let`；不應使用 `var`，其作用域為整個函式，無法縮小至區塊。
  - 介面與類別的屬性應預設標註 `readonly`，陣列、`Map`、`Set` 參數應預設使用 `readonly T[]`、`ReadonlyMap`、`ReadonlySet`。
  - 變數應宣告在最接近首次使用的位置；`let` 變數的作用域應限縮至需要變更的區塊或函式。
  - 修改物件或陣列時應回傳新實例，如 `{ ...reading, celsius }`、`[...items, item]`；不應以 `push`、`sort`、`splice` 或屬性指派修改傳入的實例。
+ 寫法細節 :
  - `const` 只固定變數的綁定，不固定物件內容；物件內容的唯讀由 `readonly` 表達。
  - `sort`、`reverse`、`splice` 會改寫原陣列；回傳新陣列的對應方法為 `toSorted`、`toReversed`、`toSpliced`，替換單一元素使用 `with(index, value)`（ES2023）。
  - `readonly T[]` 不具有 `push`、`sort` 等改寫方法，但仍可呼叫 `toSorted` 等回傳新陣列的方法。
  - `Set` 的 `union`、`intersection`、`difference` 回傳新的 `Set`，不改寫原集合（ES2025）。
+ 理由 : 降低意外修改的風險。
+ 範例 :
  ```ts
  interface Reading {
    readonly sensorId: string;
    readonly celsius: number;
  }

  function findPeakCelsius(readings: readonly Reading[]): number | undefined {
    let peakCelsius: number | undefined; // 逐筆比較時需要重新指派
    for (const { celsius } of readings) {
      if (peakCelsius === undefined || celsius > peakCelsius) peakCelsius = celsius;
    }
    return peakCelsius;
  }

  function calibrate(reading: Reading, offsetCelsius: number): Reading {
    return { ...reading, celsius: reading.celsius + offsetCelsius };
  }

  function sortByCelsius(readings: readonly Reading[]): readonly Reading[] {
    return readings.toSorted((left, right) => left.celsius - right.celsius);
  }
  ```
+ 反例 :
  ```ts
  function calibrate(reading: { celsius: number }, offsetCelsius: number): void {
    reading.celsius += offsetCelsius; // 直接修改傳入的實例
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 命令式：可變狀態」 × 函式、控制流與局部結構原理憲章「CW-2.3 最小化狀態與變數生命週期」

#### 控制流程

+ 要求（CW-2.4） :
  - 分支與迴圈條件中具備業務含義的常數、狀態碼或閾值，應定義為具名常數或列舉；常數以模組層級的 `const` 宣告，狀態碼以字串 `enum`，或以 `as const` 物件搭配其導出的聯集型別宣告。
  - 同一業務值於多處使用時，應引用同一具名常數或列舉成員；即使型別為字串字面值聯集，比較時亦不應散落字面值。
+ 寫法細節 :
  - `switch` 以列舉為判斷對象時，於 `default` 將剩餘值傳入 `never` 參數，新增列舉成員而漏寫分支時產生編譯錯誤。
  - `enum` 於編譯後產生執行期物件，不屬於可直接移除的型別語法；專案啟用 `erasableSyntaxOnly`，或由執行環境直接移除型別後執行時，使用 `as const` 物件搭配聯集型別。
  - 走訪元素使用 `for...of`；`for...in` 走訪的是字串鍵，並包含原型鏈上的可列舉屬性。
+ 理由 : 確保單一修改點與語意清晰。
+ 範例 :
  ```ts
  enum DeliveryMethod {
    Standard = 'STANDARD',
    Express = 'EXPRESS',
  }

  const FREE_SHIPPING_THRESHOLD_CENTS = 100_000;
  const STANDARD_FEE_CENTS = 6_000;
  const EXPRESS_FEE_CENTS = 15_000;

  function rejectUnhandledCase(unhandled: never): never {
    throw new Error(`未處理的分支 : ${String(unhandled)}`);
  }

  function calculateShippingFee(method: DeliveryMethod, subtotalCents: number): number {
    if (subtotalCents >= FREE_SHIPPING_THRESHOLD_CENTS) return 0;

    switch (method) {
      case DeliveryMethod.Standard:
        return STANDARD_FEE_CENTS;
      case DeliveryMethod.Express:
        return EXPRESS_FEE_CENTS;
      default:
        return rejectUnhandledCase(method);
    }
  }
  ```
+ 反例 :
  ```ts
  if (subtotalCents >= 100000) return 0;      // 閾值未具名
  if (method === 'EXPRESS') return 15000;     // 狀態碼與費用以字面值散落
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 命令式：控制流程」 × 函式、控制流與局部結構原理憲章「CW-2.4 消除魔術數字與字串」

#### 程序抽象

+ 要求（CW-2.1） :
  - 每個函式應只完成一件事；串接流程的函式將各步驟委派給單一職責的函式，本身不實作步驟細節。
  - 參數數量（可選手法） : 函式的參數數量盡量控制在 0～3 個以內；選用參數與有預設值的參數一併計入。
  - 參數物件 : 參數過多時，應以具名的 `interface` 或 `type` 封裝為單一參數物件，欄位標註 `readonly`，選用欄位以 `?` 表達。「參數過多」的門檻由規約決定。
  - 布林旗標參數 : 避免以 `boolean` 參數切換函式的執行路徑，應拆分為兩個語意明確的函式；將旗標移入參數物件後仍切換執行路徑者，同屬此情形。
+ 理由 : 函式只完成一件事時，僅檢視該函式即可掌握其行為；具名欄位使呼叫端不需依賴參數位置，拆分旗標使呼叫端的語意可辨識。
+ 範例 :
  ```ts
  interface InvoiceLine {
    readonly description: string;
    readonly amountCents: number;
  }

  interface CreateInvoiceParams {
    readonly customerId: string;
    readonly lines: readonly InvoiceLine[];
    readonly issuedAt: Date;
    readonly dueAt: Date;
    readonly note?: string;
  }

  interface Invoice extends CreateInvoiceParams {
    readonly totalCents: number;
  }

  function calculateInvoiceTotal(lines: readonly InvoiceLine[]): number {
    return lines.reduce((totalCents, line) => totalCents + line.amountCents, 0);
  }

  function createInvoice(params: CreateInvoiceParams): Invoice {
    return { ...params, totalCents: calculateInvoiceTotal(params.lines) };
  }

  function formatInvoiceSummary(invoice: Invoice): string {
    return `${invoice.customerId} : ${invoice.totalCents}`;
  }

  function formatInvoiceDetails(invoice: Invoice): string {
    return invoice.lines.map((line) => `${line.description} : ${line.amountCents}`).join('\n');
  }
  ```
+ 反例 :
  ```ts
  // 呼叫端的 formatInvoice(invoice, true) 無法辨識 true 的語意
  function formatInvoice(invoice: Invoice, isDetailed: boolean): string {
    return isDetailed ? formatInvoiceDetails(invoice) : formatInvoiceSummary(invoice);
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 命令式：程序抽象」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」

#### 執行模型

+ 實踐 :
  - TypeScript 編譯為 JavaScript 執行，記憶體由執行環境的垃圾回收管理，語言不提供指標或手動配置與釋放。
  - 替代寫法為以 `ArrayBuffer` 配置連續的位元組區段，經由 `Float64Array`、`Uint8Array` 等型別化陣列或 `DataView` 讀寫；效能敏感的數值迴圈以此取得固定的元素型別與連續配置。
  - 型別化陣列以型別參數標示底層緩衝區：`Float64Array` 等同 `Float64Array<ArrayBufferLike>`，可能以 `SharedArrayBuffer` 為底層；`Float64Array<ArrayBuffer>` 則排除共享記憶體。
  - 迴圈累計使用函式內的區域變數，可變狀態不離開該函式。
+ 範例 :
  ```ts
  function calculateRootMeanSquare(samples: Float64Array): number {
    if (samples.length === 0) return 0;

    let sumOfSquares = 0;
    for (const sample of samples) {
      sumOfSquares += sample * sample;
    }
    return Math.sqrt(sumOfSquares / samples.length);
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 命令式：執行模型」

### 物件導向

+ 沿用條目 : CW-2.1、CW-2.3、CW-2.4（要求見「命令式」）；CW-2.2（要求見「函數式」的「純函數」）。

#### 封裝

+ 實踐 :
  - ECMAScript 私有欄位 `#field` 於執行期即無法由類別外部存取；`private` 修飾詞只在型別檢查時生效，編譯後仍為一般屬性。
  - 內部狀態以唯讀的 `get` 存取子或方法公開；公開集合時以 `ReadonlyMap`、`readonly T[]` 為回傳型別，或回傳複本。
  - 不變條件於建構函式與變更狀態的方法內檢查，物件自建立起即處於有效狀態。
  - 沒有不變條件的資料以 `interface` 搭配物件字面值表達，不另建立類別。
+ 範例 :
  ```ts
  type ReservationResult =
    | { readonly isReserved: true }
    | { readonly isReserved: false; readonly shortage: number };

  function assertNonNegativeInteger(quantity: number): void {
    const isNonNegativeInteger = Number.isInteger(quantity) && quantity >= 0;
    if (!isNonNegativeInteger) throw new RangeError(`數量不是非負整數 : ${quantity}`);
  }

  class InventoryItem {
    readonly sku: string;
    #quantityOnHand: number;

    constructor(sku: string, initialQuantity: number) {
      assertNonNegativeInteger(initialQuantity);
      this.sku = sku;
      this.#quantityOnHand = initialQuantity;
    }

    get quantityOnHand(): number {
      return this.#quantityOnHand;
    }

    reserve(quantity: number): ReservationResult {
      assertNonNegativeInteger(quantity);
      if (quantity > this.#quantityOnHand) {
        return { isReserved: false, shortage: quantity - this.#quantityOnHand };
      }
      this.#quantityOnHand -= quantity;
      return { isReserved: true };
    }
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 物件導向：封裝」

#### 繼承

+ 要求（SD-2.4，NON-NEGOTIABLE） :
  - 子型別必須能夠完全替換其父型別，且不得破壞程式原有的行為語意；適用於 `extends`、`implements`，以及僅因結構相符而指派給該型別的物件。
  - 子類別不得加嚴父類別的前置條件、不得放寬父類別的後置條件，亦不得拋出父類別契約未涵蓋的異常。
  - 型別檢查不涵蓋上述行為語意；父型別的前置條件、後置條件與可能拋出的異常，須以 TSDoc 寫於父型別的宣告，異常使用 `@throws`。
  - 不得以型別斷言（`as`）或 `@ts-expect-error` 掩蓋子型別與父型別不相容的編譯錯誤。
+ 寫法細節 :
  - 覆寫成員時標註 `override`，父類別成員更名或移除時產生編譯錯誤；`noImplicitOverride` 是否啟用由規約決定。
  - 以方法語法宣告的成員，其參數採雙變（bivariant）檢查，子類別縮小參數型別仍可通過編譯；以函式型別屬性宣告（如 `readonly handle: (message: Message) => void`）時，`strictFunctionTypes`（包含於 `strict`）才會以逆變檢查參數。
+ 理由 : 呼叫端依父型別的契約撰寫；子型別違反該契約時，呼叫端會在不知情的情況下取得錯誤的行為。
+ 範例 :
  ```ts
  abstract class MessageStore {
    /**
     * 依時間順序回傳主題中最近的訊息，查無訊息時回傳空陣列。
     *
     * @param limit - 1 以上的整數
     * @throws {StorageReadError} 儲存媒介無法讀取
     */
    abstract readRecent(topic: string, limit: number): readonly string[];
  }

  class StorageReadError extends Error {
    override readonly name = 'StorageReadError';
  }

  class InMemoryMessageStore extends MessageStore {
    readonly #messagesByTopic: ReadonlyMap<string, readonly string[]>;

    constructor(messagesByTopic: ReadonlyMap<string, readonly string[]>) {
      super();
      this.#messagesByTopic = messagesByTopic;
    }

    override readRecent(topic: string, limit: number): readonly string[] {
      const messages = this.#messagesByTopic.get(topic) ?? [];
      return messages.slice(-limit);
    }
  }
  ```
+ 反例 :
  ```ts
  class ArchivedMessageStore extends MessageStore {
    override readRecent(topic: string, limit: number): readonly string[] {
      if (limit > 10) throw new RangeError('limit 上限為 10'); // 加嚴前置條件，並拋出契約未涵蓋的異常
      return [];
    }
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 物件導向：繼承」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

#### 多型

+ 沿用條目 : SD-2.4（NON-NEGOTIABLE，要求見「繼承」）。
+ 寫法細節 :
  - 子型別多型 : TypeScript 採結構型別，物件的成員相符即可指派給介面，不以 `implements` 為前提；標註 `implements` 時，不相符的錯誤出現於類別宣告處。
  - 參數多型 : 以泛型表達輸入與輸出的型別關係，以 `extends` 約束型別參數；型別參數於編譯後抹除，執行期無法據以判斷型別。
  - 特設多型 : 函式多載由多個多載簽章與單一實作組成，實作內自行判別引數型別；只有參數型別不同而回傳型別相同時，以聯集型別參數表達即可。
  - 變體集合固定時，以可辨識聯集搭配 `switch` 分派，寫法同「控制流程」的 `never` 檢查。
+ 範例 :
  ```ts
  interface PriceRule {
    /** 回傳套用規則後的金額，結果介於 0 與 subtotalCents 之間。 */
    applyTo(subtotalCents: number): number;
  }

  class FixedDiscount implements PriceRule {
    readonly #discountCents: number;

    constructor(discountCents: number) {
      if (discountCents < 0) throw new RangeError(`折扣金額為負數 : ${discountCents}`);
      this.#discountCents = discountCents;
    }

    applyTo(subtotalCents: number): number {
      return Math.max(0, subtotalCents - this.#discountCents);
    }
  }

  const fullPriceRule: PriceRule = {
    applyTo: (subtotalCents) => subtotalCents, // 結構相符即可指派
  };

  function applyPriceRules(subtotalCents: number, rules: readonly PriceRule[]): number {
    return rules.reduce((currentCents, rule) => rule.applyTo(currentCents), subtotalCents);
  }

  // 參數多型 : 回傳的 Map 保留呼叫端的鍵與元素型別
  function indexBy<Item, Key>(
    items: readonly Item[],
    selectKey: (item: Item) => Key,
  ): ReadonlyMap<Key, Item> {
    return new Map(items.map((item): readonly [Key, Item] => [selectKey(item), item]));
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 物件導向：多型」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

#### 類別與原型

+ 實踐 :
  - `class` 是原型機制的語法；方法定義於建構函式的 `prototype`，由所有實例經原型鏈共用。物件結構以 `class` 或物件字面值表達，不直接改寫 `prototype`。
  - `instanceof` 沿原型鏈判斷，與結構型別的相容性無關；物件字面值即使結構相符，`instanceof` 仍為 `false`。純資料物件的判別使用可辨識欄位或型別述詞。
  - 方法取出後單獨呼叫會失去 `this`；作為回呼傳遞時以箭頭函式包覆。
+ 範例 :
  ```ts
  class VisitCounter {
    #visitCount = 0;

    get visitCount(): number {
      return this.#visitCount;
    }

    recordVisit(): void {
      this.#visitCount += 1;
    }
  }

  function subscribeToVisits(page: EventTarget, counter: VisitCounter): void {
    page.addEventListener('pageshow', () => counter.recordVisit()); // 保留 this
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 物件導向：類別與原型」

### 函數式

+ 沿用條目 : CW-2.1、CW-2.4（要求見「命令式」）。

#### 純函數

+ 要求（CW-2.2） :
  - 核心業務計算應寫成純函式：相同輸入永遠產生相同輸出，且不修改外部狀態，包含模組層級變數與傳入的物件。
  - 資料庫讀寫、網路請求、系統時間讀取與檔案 I/O 應集中推移至程式邊界；核心計算需要這些資料時，優先由邊界取得後以參數傳入。
  - 核心計算內不應呼叫 `new Date()`、`Date.now()`、`Temporal.Now` 的方法、`Math.random()`、`crypto.randomUUID()`、`fetch`，或讀取環境變數。
+ 寫法細節 :
  - 核心計算以同步函式撰寫；回傳型別為 `Promise` 時，通常表示其中含有 I/O。
  - 型別系統不標示函式是否具有副作用，是否為純函式由審查確認。
  - `Date` 為可變物件，`setDate` 等方法會改寫傳入的實例，計算新日期時建立新的 `Date`。
  - `Temporal` 的日期時間物件不可變，運算回傳新實例；型別宣告位於 `lib` 的 `esnext.temporal`，不包含於 ES2025，且需執行環境支援。
+ 理由 : 純函式的結果僅取決於輸入，閱讀與驗證時不需追蹤外部狀態。
+ 範例 :
  ```ts
  const MILLISECONDS_PER_DAY = 86_400_000;
  const DAILY_LATE_FEE_CENTS = 500;

  interface Loan {
    readonly id: string;
    readonly dueAt: Date;
  }

  interface LoanStore {
    load(loanId: string): Promise<Loan>;
    saveLateFee(loanId: string, lateFeeCents: number): Promise<void>;
  }

  // 核心 : 純函式，時間由參數傳入
  function calculateLateFee(loan: Loan, now: Date): number {
    const elapsedMilliseconds = now.getTime() - loan.dueAt.getTime();
    const overdueDays = Math.max(0, Math.ceil(elapsedMilliseconds / MILLISECONDS_PER_DAY));
    return overdueDays * DAILY_LATE_FEE_CENTS;
  }

  // 邊界 : 集中執行副作用
  async function settleLateFee(loanId: string, loanStore: LoanStore): Promise<void> {
    const loan = await loanStore.load(loanId);
    const lateFeeCents = calculateLateFee(loan, new Date());
    await loanStore.saveLateFee(loanId, lateFeeCents);
  }
  ```
+ 反例 :
  ```ts
  function calculateLateFee(loan: { dueAt: Date; lateFeeCents: number }): number {
    const elapsedMilliseconds = Date.now() - loan.dueAt.getTime(); // 核心計算內讀取系統時間
    loan.lateFeeCents = elapsedMilliseconds > 0 ? DAILY_LATE_FEE_CENTS : 0; // 修改傳入的物件
    return loan.lateFeeCents;
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 函數式：純函數」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

#### 不可變性

+ 沿用條目 : CW-2.3（要求見「命令式」的「可變狀態」）。
+ 寫法細節 :
  - `readonly` 只作用於所標註的一層，且只在型別檢查時生效；巢狀物件的每一層各自標註。
  - `as const` 將字面值推導為唯讀的字面值型別；`satisfies` 檢查字面值符合指定型別，同時保留推導出的型別。
  - `Object.freeze` 於執行期凍結物件的第一層屬性，巢狀物件不受影響。
  - 展開語法為淺層複製，更新巢狀欄位時逐層展開。
+ 範例 :
  ```ts
  const SUPPORTED_LOCALES = ['zh-TW', 'en-US'] as const;
  type SupportedLocale = (typeof SUPPORTED_LOCALES)[number];

  interface UserPreferences {
    readonly locale: SupportedLocale;
    readonly notification: {
      readonly isEmailEnabled: boolean;
      readonly isPushEnabled: boolean;
    };
  }

  function enableEmailNotification(preferences: UserPreferences): UserPreferences {
    return {
      ...preferences,
      notification: { ...preferences.notification, isEmailEnabled: true },
    };
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 函數式：不可變性」 × 函式、控制流與局部結構原理憲章「CW-2.3 最小化狀態與變數生命週期」

#### 高階函數

+ 實踐 :
  - 轉換、篩選與彙總以 `map`、`filter`、`reduce` 表達，回呼為不產生副作用的函式；只為執行副作用而走訪時使用 `for...of`。
  - 未標註回傳型別、只有單一 `return` 且未改寫參數的函式，編譯器可由判斷式推導型別述詞；`filter((value) => value !== undefined)` 因此將元素型別由 `T | undefined` 縮小為 `T`。
  - 以真值判斷 `number` 或 `string`（如 `filter((count) => !!count)`）不會推導型別述詞；依屬性判斷而物件型別不是可辨識聯集時亦同，於函式標註 `candidate is T`。
  - 分組使用標準函式庫的 `Map.groupBy` 或 `Object.groupBy`（ES2024）。
  - 柯里化以回傳函式的函式撰寫，用於預先固定部分引數。
  - 語言沒有管線運算子，標準函式庫也沒有函數組合函式；替代寫法為方法串接，或以具名的 `const` 承接各步驟結果。
  - 惰性求值以產生器函式 `function*` 撰寫，元素於被取用時才計算；迭代器的 `map`、`filter`、`take` 同為惰性，以 `toArray` 取得陣列（ES2025）。
+ 範例 :
  ```ts
  interface Article {
    readonly title: string;
    readonly tags: readonly string[];
    readonly publishedAt?: Date;
  }

  type PublishedArticle = Article & { readonly publishedAt: Date };

  function isPublished(article: Article): article is PublishedArticle {
    return article.publishedAt !== undefined;
  }

  // 柯里化 : 預先固定標籤
  const createTagMatcher =
    (tag: string) =>
    (article: Article): boolean =>
      article.tags.includes(tag);

  function listPublicationLabels(articles: readonly Article[], tag: string): readonly string[] {
    return articles
      .filter(isPublished)
      .filter(createTagMatcher(tag))
      .map((article) => `${article.title} : ${article.publishedAt.toISOString()}`);
  }

  // 篩選的回呼由編譯器推導型別述詞
  function listPublicationDates(articles: readonly Article[]): readonly Date[] {
    return articles
      .map((article) => article.publishedAt)
      .filter((publishedAt) => publishedAt !== undefined);
  }

  // 惰性求值 : 找到足夠的筆數後不再計算其餘元素
  function listFirstTitles(articles: readonly Article[], tag: string, limit: number): readonly string[] {
    return articles
      .values()
      .filter(createTagMatcher(tag))
      .map((article) => article.title)
      .take(limit)
      .toArray();
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 函數式：高階函數」

#### 無副作用

+ 沿用條目 : CW-2.2（要求見「純函數」）。
+ 寫法細節 :
  - 核心計算以回傳值描述後續動作，由程式邊界讀取該值後執行。
  - 標準函式庫沒有 `Option`、`Result` 等單子型別；替代寫法為 `T | undefined` 與可辨識聯集，使用要求見 CW-5.3。
+ 範例 :
  ```ts
  const MILLISECONDS_PER_DAY = 86_400_000;
  const REMINDER_WINDOW_DAYS = 7;

  interface Subscription {
    readonly subscriberId: string;
    readonly expiresAt: Date;
  }

  type ReminderDecision =
    | { readonly isReminderNeeded: false }
    | { readonly isReminderNeeded: true; readonly recipientId: string; readonly daysLeft: number };

  // 核心 : 只決定是否提醒
  function decideReminder(subscription: Subscription, now: Date): ReminderDecision {
    const remainingMilliseconds = subscription.expiresAt.getTime() - now.getTime();
    const daysLeft = Math.ceil(remainingMilliseconds / MILLISECONDS_PER_DAY);
    const isWithinReminderWindow = daysLeft >= 0 && daysLeft <= REMINDER_WINDOW_DAYS;
    if (!isWithinReminderWindow) return { isReminderNeeded: false };

    return { isReminderNeeded: true, recipientId: subscription.subscriberId, daysLeft };
  }

  // 邊界 : 依決定執行副作用
  async function remindSubscriber(
    subscription: Subscription,
    sendReminder: (recipientId: string, daysLeft: number) => Promise<void>,
  ): Promise<void> {
    const decision = decideReminder(subscription, new Date());
    if (!decision.isReminderNeeded) return;

    await sendReminder(decision.recipientId, decision.daysLeft);
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 函數式：無副作用」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

### 響應式

+ 沿用條目 : CW-2.1、CW-2.3、CW-2.4（要求見「命令式」）；CW-2.2（要求見「函數式」的「純函數」）。

#### 資料流

+ 實踐 :
  - 語言與標準函式庫沒有 `Observable`；替代寫法為 `AsyncIterable<T>`，以非同步產生器 `async function*` 產生元素，以 `for await...of` 消費。
  - 資料流的完成對應迭代結束，錯誤對應迭代時拋出的異常，由消費端的 `try...catch` 接收。
  - 非同步產生器於被取用時才開始執行，每次呼叫產生獨立的序列，對應冷流。
+ 範例 :
  ```ts
  async function* readLines(chunks: AsyncIterable<string>): AsyncGenerator<string, void, undefined> {
    let pendingText = '';
    for await (const chunk of chunks) {
      const segments = `${pendingText}${chunk}`.split('\n');
      pendingText = segments.at(-1) ?? '';
      yield* segments.slice(0, -1);
    }
    if (pendingText !== '') yield pendingText;
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 響應式：資料流」

#### 訂閱與推送

+ 實踐 :
  - 推送以觀察者物件表達，元素、錯誤與完成各對應一個方法；平台事件則使用 `EventTarget` 的 `addEventListener`。
  - 訂閱函式回傳 `Disposable`，消費端以 `using` 宣告，離開作用域時自動取消訂閱。
  - `addEventListener` 的訂閱以 `signal` 選項傳入 `AbortSignal`，一次中止即取消多個訂閱。
+ 範例 :
  ```ts
  interface PriceTick {
    readonly symbol: string;
    readonly priceCents: number;
  }

  interface PriceObserver {
    readonly onTick: (tick: PriceTick) => void;
    readonly onFailure: (reason: unknown) => void;
    readonly onCompleted: () => void;
  }

  class PriceFeed {
    readonly #observers = new Set<PriceObserver>();

    subscribe(observer: PriceObserver): Disposable {
      this.#observers.add(observer);
      return {
        [Symbol.dispose]: () => {
          this.#observers.delete(observer);
        },
      };
    }

    publish(tick: PriceTick): void {
      for (const observer of this.#observers) observer.onTick(tick);
    }

    fail(reason: unknown): void {
      for (const observer of this.#observers) observer.onFailure(reason);
    }

    complete(): void {
      for (const observer of this.#observers) observer.onCompleted();
    }
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 響應式：訂閱與推送」

#### 運算子組合

+ 實踐 :
  - 標準函式庫沒有資料流運算子；替代寫法為接收 `AsyncIterable` 並回傳 `AsyncGenerator` 的函式，由外層呼叫內層形成管線。
  - 傳入運算子的轉換與判斷函式不產生副作用，副作用集中於管線末端的 `for await...of`。
  - `merge` 以 `Promise.race` 等待多個迭代器的下一個結果撰寫；`debounce` 以 `setTimeout` 與 `clearTimeout` 重設計時撰寫。
+ 範例 :
  ```ts
  async function* filterStream<Item>(
    source: AsyncIterable<Item>,
    isIncluded: (item: Item) => boolean,
  ): AsyncGenerator<Item> {
    for await (const item of source) {
      if (isIncluded(item)) yield item;
    }
  }

  async function* mapStream<Item, Mapped>(
    source: AsyncIterable<Item>,
    convert: (item: Item) => Mapped,
  ): AsyncGenerator<Mapped> {
    for await (const item of source) yield convert(item);
  }

  const ERROR_LINE_PREFIX = 'ERROR ';

  function selectErrorMessages(logLines: AsyncIterable<string>): AsyncIterable<string> {
    const errorLines = filterStream(logLines, (line) => line.startsWith(ERROR_LINE_PREFIX));
    return mapStream(errorLines, (line) => line.slice(ERROR_LINE_PREFIX.length));
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 響應式：運算子組合」

#### 非同步事件傳播

+ 實踐 :
  - 同一執行環境的程式碼於單一事件迴圈執行；`await` 之後的程式碼與 `queueMicrotask` 排入微任務，`setTimeout` 排入後續任務。
  - `EventTarget.dispatchEvent` 與直接呼叫觀察者皆為同步執行，處理函式結束前呼叫端不會繼續；不阻塞呼叫端的傳播以微任務或計時器排入。
  - 語言沒有可指定執行緒的排程器；替代寫法為將長時間運算分段並讓出事件迴圈，或交由 `Worker` 執行並以 `postMessage` 傳遞結果。
+ 範例 :
  ```ts
  const AMOUNTS_PER_BATCH = 1_000;

  function yieldToEventLoop(): Promise<void> {
    return new Promise((resolve) => {
      setTimeout(resolve, 0);
    });
  }

  async function sumInBatches(amounts: readonly number[]): Promise<number> {
    let total = 0;
    for (let start = 0; start < amounts.length; start += AMOUNTS_PER_BATCH) {
      const batch = amounts.slice(start, start + AMOUNTS_PER_BATCH);
      total += batch.reduce((subtotal, amount) => subtotal + amount, 0);
      await yieldToEventLoop(); // 批次之間讓其他事件得以處理
    }
    return total;
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 響應式：非同步事件傳播」

#### 背壓

+ 實踐 :
  - `for await...of` 於處理完目前元素後才取用下一個元素，非同步產生器因此依消費速度產生資料。
  - 事件與觀察者的推送不具需求訊號，來源速度高於處理速度時元素持續累積；替代寫法為轉為 `ReadableStream`，以 `highWaterMark` 界定緩衝上限，由 `pull` 於緩衝有餘裕時取得資料。
  - TypeScript 6 的 `DOM` 型別宣告已包含非同步迭代，`ReadableStream` 可直接以 `for await...of` 消費，`lib` 不需另列 `dom.asynciterable`。
  - 緩衝上限的數值由規約決定。
+ 範例 :
  ```ts
  const MAX_BUFFERED_ROWS = 100;

  function createRowStream(rows: AsyncIterable<string>): ReadableStream<string> {
    const rowIterator = rows[Symbol.asyncIterator]();
    return new ReadableStream<string>(
      {
        async pull(controller) {
          const nextRow = await rowIterator.next();
          if (nextRow.done) {
            controller.close();
            return;
          }
          controller.enqueue(nextRow.value);
        },
        async cancel() {
          await rowIterator.return?.();
        },
      },
      { highWaterMark: MAX_BUFFERED_ROWS },
    );
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 響應式：背壓」

## 通用寫法

### CW-1.1 意圖導向命名

+ 要求 :
  - 變數、函式與類別的名稱應直接說明「它代表什麼」與「它做什麼」，不應依賴註解解釋。
  - 類別、`interface`、`type` 與 `enum` 應使用名詞，以 PascalCase 撰寫；函式與方法應使用動詞或動詞片語，以 camelCase 撰寫。
  - 布林變數、屬性與型別述詞函式應以 `is`、`has`、`can` 開頭。
  - 不應以 `data`、`info`、`temp`、`flag` 等空泛字眼命名；極短迴圈索引以外不應使用單字母變數，箭頭函式的參數亦同。
+ 寫法細節 :
  - 型別已由標註表達，名稱不重複型別資訊，如 `customerNames` 而非 `customerNameArray`。
  - 數值名稱帶有單位，如 `timeoutMs`、`amountCents`；`number` 型別本身不表達單位。
+ 理由 : 名稱直接說明意圖時，無需另查註解即可理解程式碼。
+ 範例 :
  ```ts
  interface Coupon {
    readonly code: string;
    readonly expiresAt: Date;
  }

  function isExpired(coupon: Coupon, now: Date): boolean {
    return coupon.expiresAt.getTime() <= now.getTime();
  }

  function listUsableCoupons(coupons: readonly Coupon[], now: Date): readonly Coupon[] {
    return coupons.filter((coupon) => !isExpired(coupon, now));
  }
  ```
+ 反例 :
  ```ts
  const temp = data.filter((d) => !check(d)); // 名稱未說明內容與判斷
  ```

### CW-1.3 早返回／衛語句

+ 要求 :
  - 函式應在開頭先檢查無效條件，並直接 `return` 或拋出異常；可預期的業務分支以回傳值表達（見 CW-5.3）。
  - 避免以層層巢狀的條件分支包覆主要流程。
+ 寫法細節 :
  - 衛語句返回後，控制流分析會將 `T | undefined` 縮小為 `T`，主要流程不需非空斷言 `!`。
  - 縮小後的型別於箭頭函式與函式表達式內仍保留，條件為被判斷的 `let` 變數或參數在該函式建立後不再重新指派；函式宣告因提升而不保留。
  - 迴圈內以 `continue` 作為衛語句。
  - 以 `=== undefined` 或 `=== null` 檢查缺值；`!quantity` 會將 `0` 與空字串一併視為缺值。
+ 理由 : 無效條件在開頭處理完畢後，閱讀主要流程時無需記住外層的條件分支。
+ 範例 :
  ```ts
  interface Member {
    readonly displayName: string;
    readonly nickname?: string;
  }

  function formatGreeting(member: Member | undefined): string {
    if (member === undefined) return '訪客，您好';
    if (member.nickname === undefined) return `${member.displayName}，您好`;

    return `${member.nickname}（${member.displayName}），您好`;
  }
  ```
+ 反例 :
  ```ts
  function formatGreeting(member: Member | undefined): string {
    if (member !== undefined) {
      if (member.nickname !== undefined) {
        return `${member.nickname}（${member.displayName}），您好`;
      } else {
        return `${member.displayName}，您好`;
      }
    } else {
      return '訪客，您好';
    }
  }
  ```

### CW-1.4 單一抽象層級原則

+ 要求 :
  - 同一個函式內的所有敘述應處於相同的業務或技術抽象層級。
  - 低階細節應抽出為具名函式；僅供同一檔案使用時不加 `export`，僅供類別內部使用時宣告為 `#` 私有方法。
+ 寫法細節 : 函式宣告會提升，高階函式可置於檔案前段，所呼叫的低階函式置於其後；以 `const` 宣告的箭頭函式於初始化前無法使用。
+ 理由 : 敘述處於相同抽象層級時，無需在業務流程與實作細節之間來回切換。
+ 範例 :
  ```ts
  export function createShareLink(documentTitle: string, documentId: string): string {
    const slug = createSlug(documentTitle);
    return joinPathSegments(['documents', documentId, slug]);
  }

  function createSlug(title: string): string {
    return title.trim().toLowerCase().replaceAll(/\s+/g, '-');
  }

  function joinPathSegments(segments: readonly string[]): string {
    return `/${segments.map(encodeURIComponent).join('/')}`;
  }
  ```
+ 反例 :
  ```ts
  export function createShareLink(documentTitle: string, documentId: string): string {
    const slug = createSlug(documentTitle);
    let path = '';
    for (const segment of ['documents', documentId, slug]) {
      path += '/' + encodeURIComponent(segment); // 低階字串組裝與高階流程混寫
    }
    return path;
  }
  ```

### CW-1.5 解釋性變數

+ 要求 :
  - 複雜的布林條件或數學運算式應拆解為具明確語意的 `const` 區域變數。
+ 寫法細節 :
  - 判斷式存入 `const` 後仍可縮小型別，條件為被判斷的對象是 `const` 變數、`readonly` 屬性，或函式內未重新指派的參數。
  - 拆解為變數後各項皆會求值；後項依賴前項成立時，保留 `&&` 短路或以衛語句先行返回。
  - 巢狀的條件運算子 `? :` 屬複雜運算式，以具名變數或函式拆解。
+ 理由 : 以具語意的變數名稱承載運算式的意圖，無需逐項解讀即可理解判斷。
+ 範例 :
  ```ts
  const MIN_LOYAL_MEMBER_YEARS = 3;
  const MIN_LARGE_ORDER_CENTS = 100_000;

  interface Purchase {
    readonly memberYears: number;
    readonly subtotalCents: number;
    readonly discountCents: number;
  }

  function isEligibleForGift(purchase: Purchase): boolean {
    const payableCents = purchase.subtotalCents - purchase.discountCents;
    const isLoyalMember = purchase.memberYears >= MIN_LOYAL_MEMBER_YEARS;
    const isLargeOrder = payableCents >= MIN_LARGE_ORDER_CENTS;
    return isLoyalMember && isLargeOrder;
  }
  ```
+ 反例 :
  ```ts
  if (purchase.memberYears >= 3 && purchase.subtotalCents - purchase.discountCents >= 100000) { /* ... */ }
  ```

### CW-1.6 自我文件化與有效註解

+ 要求 :
  - 註解應用於解釋 Why：業務規則、演算法取捨、規避外部 Bug 的原因。
  - 註解不應重複描述 What；TSDoc 不應以 `@param {string}` 等形式重複型別標註。
  - 使用 `@ts-expect-error` 或型別斷言 `as` 時，應以註解說明型別系統無法表達的原因。
+ 寫法細節 :
  - TSDoc 用於型別無法表達的契約，如數值範圍、單位與 `@throws`。
  - `@ts-expect-error` 於錯誤消失後會產生編譯錯誤，`@ts-ignore` 則持續靜默；抑制型別錯誤時使用前者。
+ 理由 : 過時或與程式碼矛盾的註解比沒有註解更具誤導性。
+ 範例 :
  ```ts
  /**
   * 將金額分攤至各期，餘數計入第一期。
   *
   * @param installmentCount - 1 以上的整數
   */
  function splitInstallments(totalCents: number, installmentCount: number): readonly number[] {
    const baseCents = Math.floor(totalCents / installmentCount);
    const remainderCents = totalCents - baseCents * installmentCount;
    // 合約規定差額於首期收取，後續各期金額一致
    return Array.from({ length: installmentCount }, (_unused, index) =>
      index === 0 ? baseCents + remainderCents : baseCents,
    );
  }
  ```
+ 反例 :
  ```ts
  // 將 retryCount 加 1
  retryCount += 1;
  ```

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 要求 :
  - 所有來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式。
  - 外部輸入於驗證前必須以 `unknown` 承接，包含 `JSON.parse` 與 `response.json()` 的結果；不得以 `any` 或型別斷言 `as` 代替驗證，型別標註於執行期不做任何檢查。
  - 輸入違反前置條件時，必須立即中止執行並拋出指出欄位名稱與實際值的錯誤。
  - 未通過驗證的輸入不得進入內部狀態；驗證函式只能於全部通過後回傳具體型別。
  - 已知欄位違反型別、範圍或格式時，一律快速失敗，不得做猜測式修正，如以 `??` 補預設值或以 `Number()` 強制轉型後繼續；寬容僅限可安全忽略的未知擴充欄位。
+ 寫法細節 :
  - 以 `typeof`、`Array.isArray` 與型別述詞縮小 `unknown`；`typeof null` 為 `'object'`，物件判斷需另行排除 `null`。
  - `NaN` 與 `Infinity` 的 `typeof` 為 `'number'`，數值以 `Number.isInteger` 或 `Number.isFinite` 檢查。
  - 只挑選已定義的欄位組成新物件，未知擴充欄位不帶入內部。
+ 理由 : 避免髒資料污染內部狀態。
+ 範例 : 各欄位的界限數值由規約決定，下列數值僅為示意。
  ```ts
  const MAX_HOST_LENGTH = 253;
  const HOST_PATTERN = /^[a-z0-9.-]+$/i;
  const MIN_TIMEOUT_MS = 100;
  const MAX_TIMEOUT_MS = 30_000;

  interface ServerSettings {
    readonly host: string;
    readonly timeoutMs: number;
  }

  class InvalidSettingsError extends Error {
    override readonly name = 'InvalidSettingsError';

    constructor(fieldName: string, actual: unknown) {
      super(`設定值無效 : ${fieldName}=${JSON.stringify(actual)}`);
    }
  }

  function isRecord(candidate: unknown): candidate is Readonly<Record<string, unknown>> {
    return typeof candidate === 'object' && candidate !== null && !Array.isArray(candidate);
  }

  function parseHost(candidate: unknown): string {
    if (typeof candidate !== 'string') throw new InvalidSettingsError('host', candidate);
    if (candidate.length > MAX_HOST_LENGTH) throw new InvalidSettingsError('host', candidate);
    if (!HOST_PATTERN.test(candidate)) throw new InvalidSettingsError('host', candidate);
    return candidate;
  }

  function parseTimeoutMs(candidate: unknown): number {
    if (typeof candidate !== 'number') throw new InvalidSettingsError('timeoutMs', candidate);
    if (!Number.isInteger(candidate)) throw new InvalidSettingsError('timeoutMs', candidate);

    const isWithinRange = candidate >= MIN_TIMEOUT_MS && candidate <= MAX_TIMEOUT_MS;
    if (!isWithinRange) throw new InvalidSettingsError('timeoutMs', candidate);
    return candidate;
  }

  function parseServerSettings(settingsText: string): ServerSettings {
    const candidate: unknown = JSON.parse(settingsText);
    if (!isRecord(candidate)) throw new InvalidSettingsError('settings', candidate);

    return {
      host: parseHost(candidate['host']),
      timeoutMs: parseTimeoutMs(candidate['timeoutMs']),
    };
  }
  ```
+ 反例 :
  ```ts
  const settings = JSON.parse(settingsText) as ServerSettings; // 斷言不做執行期檢查
  const timeoutMs = Number(settings.timeoutMs) || 1000;        // 猜測式修正
  ```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 要求 :
  - 絕不撰寫空的 `catch {}` 或 `.catch(() => {})`。
  - 捕捉異常後，至少須記錄完整上下文日誌，或轉換為具備業務語意的領域異常向上傳遞；轉換時須以 `new Error(message, { cause })` 的 `cause` 保留原始異常。
  - 每個 `Promise` 須由 `await`、`return`，或含錯誤處理的 `.catch` 承接；不得以 `void` 運算子或忽略回傳值的方式丟棄可能拒絕的 `Promise`。
  - 使用 `Promise.allSettled` 時，須檢查並處理狀態為 `rejected` 的結果。
  - 不得於 `finally` 區塊使用 `return`、`break` 或 `continue`，其會取代進行中的異常。
  - 只能拋出 `Error` 或其子類別的實例，不得拋出字串或純物件，以保留堆疊資訊。
+ 寫法細節 :
  - `strict` 啟用時，未標註的 `catch` 變數型別為 `unknown`；範例明確標註 `unknown`，使其不受編譯選項影響。讀取屬性前以 `instanceof` 縮小型別。
  - 於 `try` 區塊內回傳 `Promise` 時寫為 `return await`；省略 `await` 時，拒絕不會進入同一函式的 `catch`。
+ 理由 : 異常被吞沒後，錯誤狀況不再可見，程式在錯誤狀態下繼續執行。
+ 範例 :
  ```ts
  class ProfileLoadError extends Error {
    override readonly name = 'ProfileLoadError';
  }

  async function loadProfileText(profileUrl: URL): Promise<string> {
    try {
      const response = await fetch(profileUrl);
      if (!response.ok) throw new Error(`HTTP 狀態碼 ${response.status}`);
      return await response.text();
    } catch (error: unknown) {
      throw new ProfileLoadError(`讀取個人檔案失敗 : ${profileUrl.pathname}`, { cause: error });
    }
  }
  ```
+ 反例 :
  ```ts
  async function loadProfileText(profileUrl: URL): Promise<string | null> {
    try {
      const response = await fetch(profileUrl);
      return response.text(); // 省略 await，讀取失敗不會進入 catch
    } catch {
      return null; // 既無日誌也未向上傳遞
    }
  }
  ```

### CW-5.3 不使用異常控制正常流程

+ 要求 :
  - 異常機制應僅用於非預期的錯誤狀況。
  - 可預期的業務分支應透過明確的回傳型別表達：查無資料以 `T | undefined` 表達，具有失敗原因的結果以可辨識聯集表達。
  - 不應以 `throw` 與 `catch` 實作可預期的業務分支。
+ 寫法細節 :
  - 函式簽章不標示可能拋出的異常；失敗結果寫入回傳型別後，呼叫端於縮小型別前無法讀取成功結果的欄位。
  - 失敗原因以 `enum` 或 `as const` 物件宣告（見 CW-2.4）。
  - 外部輸入未通過邊界驗證時依 CW-5.1 拋出錯誤，不屬本條的業務分支。
+ 理由 : 可預期的分支由回傳型別明確表達，異常的出現即代表非預期的錯誤狀況。
+ 範例 :
  ```ts
  enum WithdrawalFailure {
    InsufficientBalance = 'INSUFFICIENT_BALANCE',
    AccountFrozen = 'ACCOUNT_FROZEN',
  }

  type WithdrawalResult =
    | { readonly isSuccess: true; readonly balanceCents: number }
    | { readonly isSuccess: false; readonly failure: WithdrawalFailure };

  interface Account {
    readonly id: string;
    readonly balanceCents: number;
    readonly isFrozen: boolean;
  }

  function findAccount(accounts: readonly Account[], accountId: string): Account | undefined {
    return accounts.find((account) => account.id === accountId);
  }

  function withdraw(account: Account, amountCents: number): WithdrawalResult {
    if (account.isFrozen) return { isSuccess: false, failure: WithdrawalFailure.AccountFrozen };
    if (amountCents > account.balanceCents) {
      return { isSuccess: false, failure: WithdrawalFailure.InsufficientBalance };
    }
    return { isSuccess: true, balanceCents: account.balanceCents - amountCents };
  }
  ```
+ 反例 :
  ```ts
  try {
    return getAccountOrThrow(accountId);
  } catch {
    return createAccount(accountId); // 以異常實作「查無資料」的正常分支
  }
  ```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 要求 :
  - 檔案控制代碼、資料庫連線、網路 Socket 與互斥鎖等非記憶體資源，必須以 `using` 或 `await using` 宣告；同步釋放者實作 `Disposable`，非同步釋放者實作 `AsyncDisposable`。
  - 資源釋放必須在發生異常時仍獲得保證；不得只在正常執行路徑手動呼叫 `close()`。
  - 資源型別未實作 `Symbol.dispose` 或 `Symbol.asyncDispose` 時，須包裝為實作該方法的物件後再以 `using` 宣告。
  - 於 `using` 所在函式回傳使用該資源的 `Promise` 時，必須寫為 `return await`；省略 `await` 時，資源於操作完成前即被釋放。
+ 寫法細節 :
  - `target` 為 ES2025 以下時，`using` 轉換為 `try...finally` 結構；`target` 為 `ESNext` 時保留原語法，由執行環境支援。
  - `Disposable`、`AsyncDisposable` 的型別宣告位於 `lib` 的 `esnext.disposable`；執行環境未提供 `Symbol.dispose` 或 `Symbol.asyncDispose` 時，於程式進入點最先載入其補充定義。
  - 同一作用域的多個資源依宣告的相反順序釋放。
  - 作用域內已拋出異常而釋放時又拋出異常者，以 `SuppressedError` 拋出，`error` 為釋放時的異常，`suppressed` 為原先的異常。
  - 執行環境支援 `DisposableStack` 時，以 `adopt` 或 `defer` 登記未實作 `Symbol.dispose` 的資源；非同步釋放使用 `AsyncDisposableStack`。
  - 計時器與事件訂閱同樣可包裝為 `Disposable`。
+ 理由 : 若釋放動作只存在於正常執行路徑，異常發生時釋放即被跳過，資源持續被佔用。
+ 範例 :
  ```ts
  interface FeedConnection extends Disposable {
    readonly socket: WebSocket;
  }

  function openFeedConnection(feedUrl: URL): FeedConnection {
    const socket = new WebSocket(feedUrl);
    return {
      socket,
      [Symbol.dispose]: () => {
        socket.close();
      },
    };
  }

  function receiveFirstMessage(socket: WebSocket): Promise<unknown> {
    return new Promise((resolve, reject) => {
      socket.addEventListener('message', (event) => resolve(event.data), { once: true });
      socket.addEventListener('close', () => reject(new Error('連線於收到訊息前關閉')), { once: true });
    });
  }

  // 回傳值為未驗證的外部輸入，以 unknown 表達
  async function requestSnapshot(feedUrl: URL): Promise<unknown> {
    using connection = openFeedConnection(feedUrl);
    return await receiveFirstMessage(connection.socket);
  }
  ```
+ 反例 :
  ```ts
  async function requestSnapshot(feedUrl: URL): Promise<unknown> {
    const socket = new WebSocket(feedUrl);
    const snapshot = await receiveFirstMessage(socket);
    socket.close(); // 前一行拋出異常時不會執行
    return snapshot;
  }
  ```

### CW-5.5 併發安全與執行緒紀律

+ 要求 :
  - 避免多個執行緒共享可變狀態；`Worker` 之間應以 `postMessage` 傳遞複製或轉移的資料，避免以 `SharedArrayBuffer` 共享記憶體。
  - 同一事件迴圈內的並行非同步工作應各自回傳結果，由 `Promise.all` 彙整後再合併，避免各工作直接修改共用變數。
  - 必須共享可變狀態時，依下列三項細則處理。
+ 寫法細節 :
  - 單一事件迴圈內，兩個 `await` 之間的同步程式碼不會被其他工作插入；讀取、`await`、寫入同一狀態的流程則會交錯。更新可於同一段同步程式碼內完成時，不需要鎖。
  - 標準函式庫沒有行程內的非同步互斥鎖；替代寫法為下列以 `Promise` 串接的 `Mutex`，取得的鎖為 `Disposable`，以 `using` 釋放（見 CW-5.4）。
  - `Promise.withResolvers` 同時取得 `Promise` 與其 `resolve`、`reject`（ES2024），不需於建構函式外宣告 `let` 變數承接。
  - 使用 `SharedArrayBuffer` 時，以 `Atomics` 讀寫共享的元素。
+ 理由 : 共享可變狀態是併發競爭的來源；不共享即無須以鎖協調。
+ 範例 :
  ```ts
  async function countTotalWords(
    documentIds: readonly string[],
    countWords: (documentId: string) => Promise<number>,
  ): Promise<number> {
    const wordCounts = await Promise.all(documentIds.map((documentId) => countWords(documentId)));
    return wordCounts.reduce((total, wordCount) => total + wordCount, 0);
  }

  // 必須共享可變狀態時使用
  class Mutex {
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
+ 反例 :
  ```ts
  let total = 0;
  await Promise.all(documentIds.map(async (documentId) => {
    total += await countWords(documentId); // 先讀取 total 再等待，其他工作的累計會遺失
  }));
  ```

#### 鎖的取得順序

+ 要求 : 必須共享可變狀態而需取得多把鎖時，應確保鎖的取得順序一致，以預防死鎖；順序以穩定的鍵（如識別碼）決定，不依引數順序。
+ 寫法細節 : 上述 `Mutex` 不可重入，持有鎖時再次取得同一把鎖會永久等待。
+ 理由 : 以不同順序取得同一組鎖時，可能各自持有其中一把並等待對方釋放。
+ 範例 :
  ```ts
  interface Ledger {
    readonly id: string;
    readonly mutex: Mutex;
  }

  async function updateLedgerPair(
    source: Ledger,
    destination: Ledger,
    writeLocalFiles: () => Promise<void>,
  ): Promise<void> {
    if (source.id === destination.id) throw new Error(`來源與目的帳冊相同 : ${source.id}`);

    const isSourceFirst = source.id < destination.id;
    const firstLedger = isSourceFirst ? source : destination;
    const secondLedger = isSourceFirst ? destination : source;

    using _firstLock = await firstLedger.mutex.acquire();
    using _secondLock = await secondLedger.mutex.acquire();
    await writeLocalFiles();
  }
  ```
+ 反例 : 一律先鎖 `source` 再鎖 `destination`；兩個方向相反的呼叫同時執行時互相等待。

#### 臨界區範圍

+ 要求 : 應將臨界區範圍縮小至最低限度；`using` 宣告的鎖於所在區塊結束時釋放，應以獨立函式或 `{ }` 區塊限定其作用域，與共享狀態無關的計算移至鎖外。
+ 理由 : 縮小臨界區可縮短其他工作等待鎖的時間。
+ 範例 : 見「持有鎖期間的 I/O」的範例，鎖僅涵蓋檔案的讀取與寫入。
+ 反例 : 於函式第一行取得鎖，使與共享狀態無關的計算一併位於臨界區內。

#### 持有鎖期間的 I/O（NON-NEGOTIABLE）

+ 要求 :
  - 絕不在持有鎖的期間執行耗時的外部網路 I/O；鎖的作用域內不得 `await` `fetch` 或其他外部網路呼叫，包含經由所呼叫函式間接執行者。
  - 須先於鎖外取得外部結果，再進入臨界區讀取最新的共享狀態並更新。
+ 理由 : 避免其他等待同一把鎖的工作因外部回應時間而停滯。
+ 範例 :
  ```ts
  type ExchangeRates = Readonly<Record<string, number>>;

  interface RateFile {
    readonly mutex: Mutex;
    read(): Promise<ExchangeRates>;
    write(rates: ExchangeRates): Promise<void>;
  }

  async function refreshExchangeRate(
    rateFile: RateFile,
    currency: string,
    fetchLatestRate: (currency: string) => Promise<number>,
  ): Promise<void> {
    const latestRate = await fetchLatestRate(currency); // 鎖外執行外部網路 I/O

    using _lock = await rateFile.mutex.acquire();
    const savedRates = await rateFile.read(); // 本機檔案
    await rateFile.write({ ...savedRates, [currency]: latestRate });
  }
  ```
+ 反例 :
  ```ts
  using _lock = await rateFile.mutex.acquire();
  const latestRate = await fetchLatestRate(currency); // 持有鎖時等待外部網路回應
  ```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 要求 :
  - 進行任何結構重構前，必須先確保具備自動化單元測試保護網；缺少時須先補齊測試，再進行重構。
  - 重構必須以小步提交進行，並於每一步執行型別檢查（`tsc --noEmit`）與單元測試。
  - 型別檢查通過不得視為具備測試保護網；型別不涵蓋執行期行為。
  - 重構不得改變外部可觀察行為，包含匯出函式的回傳值、拋出的異常與副作用；不得為使重構通過編譯而新增 `any`、型別斷言或 `@ts-expect-error`。
+ 理由 : 自動化單元測試是驗證外部可觀察行為不變的依據，小步提交使每一步的驗證範圍可控。
+ 範例 : 將以 `string` 表達的狀態改為 `enum` 時，依序執行：為使用該狀態的匯出函式補齊單元測試並確認通過；新增值相同的字串 `enum` 並提交；逐一替換函式的參數型別與比較式，每次替換後執行型別檢查與測試並提交。
+ 反例 : 於沒有測試的模組一次改寫多個類別的結構，僅以 `tsc` 通過為依據，並以單一提交完成。

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

+ 要求 :
  - 撰寫程式時必須落實安全編碼，包含輸出編碼與注入防禦；通過 CW-5.1 驗證的資料用於查詢、指令或輸出時，仍受本條約束。
  - 輸出編碼 : 資料輸出至其他直譯情境前，須依該情境編碼。
    + HTML : 寫入 DOM 時須以 `textContent` 設定文字，不得將外部資料寫入 `innerHTML`、`outerHTML` 或 `insertAdjacentHTML`；產生 HTML 字串時須先轉換 `&`、`<`、`>`、`"`、`'`。
    + URL : 查詢參數須以 `URL` 與 `URLSearchParams` 組成，路徑區段須以 `encodeURIComponent` 編碼。
    + JSON : 須以 `JSON.stringify` 產生，不得以字串拼接組成。
  - 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
    + 查詢 : 查詢文字與參數須分離傳遞，不得以樣板字串或 `+` 將外部資料併入查詢文字。
    + 程式碼 : 不得將外部資料傳入 `eval`、`new Function`，或以字串作為 `setTimeout`、`setInterval` 的處理函式。
    + 系統指令 : 須以執行檔與引數陣列分離的介面執行（如 Node.js 的 `execFile`），不得經由殼層執行含有外部資料的指令字串。
    + 正規表示式 : 外部資料作為 `RegExp` 的樣式時，須先以 `RegExp.escape` 跳脫特殊字元；執行環境未提供時，須以集中實作的具名函式跳脫。
+ 寫法細節 :
  - 標籤樣板函式分別接收固定文字與插入值，可用於將插入值轉為查詢參數。
  - 標準函式庫沒有 HTML 編碼函式，以具名函式集中實作。
  - `RegExp.escape` 的型別宣告包含於 ES2025；編譯通過不代表執行環境已提供。
+ 理由 : 未編碼的輸出與未隔離的外部資料會被當成程式碼或指令執行，造成注入與跨站腳本等漏洞。
+ 範例 :
  ```ts
  interface ParameterizedQuery {
    readonly text: string;
    readonly parameters: readonly unknown[];
  }

  // 插入值只進入 parameters；占位符號依資料庫驅動的格式調整
  function buildQuery(
    fragments: TemplateStringsArray,
    ...parameters: readonly unknown[]
  ): ParameterizedQuery {
    return { text: fragments.join('?'), parameters };
  }

  function buildUserQuery(email: string): ParameterizedQuery {
    return buildQuery`SELECT id FROM users WHERE email = ${email}`;
  }

  function escapeHtml(plainText: string): string {
    return plainText
      .replaceAll('&', '&amp;') // 最先轉換，避免重複編碼後續產生的 &
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');
  }

  function createKeywordPattern(keyword: string): RegExp {
    return new RegExp(RegExp.escape(keyword), 'iu');
  }

  function buildSearchUrl(baseUrl: URL, keyword: string): URL {
    const searchUrl = new URL('/search', baseUrl);
    searchUrl.searchParams.set('keyword', keyword);
    return searchUrl;
  }

  function showComment(container: HTMLElement, comment: string): void {
    container.textContent = comment;
  }
  ```
+ 反例 :
  ```ts
  const queryText = `SELECT id FROM users WHERE email = '${email}'`; // 外部資料併入查詢文字
  container.innerHTML = `<p>${comment}</p>`;                         // 未編碼即輸出至 HTML
  ```

## Governance

+ 效力 : 本指南為憲章於 TypeScript 6 的展開；同一事項另有規約規範時，以規約為準；規約未規範的事項，先依本指南，再依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的要求不適用「以較細的一層為準」，規約僅能加嚴，不得放寬或覆寫。
+ 強度用語 : 「必須、須、只能、不得、嚴禁、絕不」為必須；「應、不應、優先、避免」為應；「可、盡量」且標示（可選手法）者為建議；「實踐」與「寫法細節」為描述，不具強度。
+ 偏離 : 「不採用的條目」與規約對強度為應之要求的偏離，須於規約設計時說明衝突與理由，並於規約中制定規範；標示為可選手法者可自行取捨，無須說明。
+ 修訂程序 : 本指南經開發人員確認後生效，以版本控管；憲章、知識文件或語言版本變更時重新生成本指南，並重跑依本指南展開的規約與其後的程式撰寫。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更，包含等級或不採用條目的變更。
  - 次要版本 : 新增條目或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其展開未經說明不偏離本指南；撰寫程式時，於虛擬碼新舊比對與風險評估核對變更是否符合本指南，並逐項確認標示 `NON-NEGOTIABLE` 的要求。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄四種程式設計範式與通用寫法。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。
  - 1.1.0 : 語言版本由 TypeScript 5.2 改為 TypeScript 6；補充編譯選項預設值與標準函式庫的前提，寫法細節與範例改用 ES2023～ES2025 的標準函式庫；CW-2.2 的禁止呼叫清單加入 `Temporal.Now`，CW-5.8 的正規表示式跳脫指定 `RegExp.escape`。條目、等級與不採用條目不變，既有要求未放寬，故遞增次要版本。

**Version**: 1.1.0 | **Ratified**: 2026-12-22 | **Last Amended**: 2026-12-23
