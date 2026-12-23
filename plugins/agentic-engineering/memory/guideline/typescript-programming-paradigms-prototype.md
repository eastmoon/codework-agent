# TypeScript 語言範式指南（原型）

+ 依據 : 模組、元件與物件導向設計原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 軟體設計原則與程式設計範式知識

## 適用等級

+ 等級 : 原型。
+ 用途 : 驗證想法與一次性腳本，以最直接的寫法完成功能。
+ 選用 : 同一次產出只指定一個等級，不同時指定其他等級的 TypeScript 語言範式指南；專案可存放多個等級。
+ 不採用的條目 :
  - 模組、元件與物件導向設計原理憲章 : SD-2.1、SD-2.2、SD-2.3、SD-2.5、SD-2.6、SD-2.10、SD-2.11。
  - 程式撰寫條目 : CW-1.1、CW-1.2、CW-1.3、CW-1.4、CW-1.5、CW-1.6、CW-2.1、CW-2.2、CW-2.3、CW-2.4、CW-3.4。
  - 防禦性編程、錯誤處理與資源安全原理憲章 : CW-5.3，以及 CW-5.5 除細則「持有鎖期間的 I/O」以外的內容（主鐵律、細則「鎖的取得順序」與「臨界區範圍」）。
+ 不採用的理由 : 程式生命週期短，結構與可讀性的投入難以回收。
+ 底線 : 標示 `NON-NEGOTIABLE` 的要求不因原型等級而放寬。
+ 範例前提 :
  - 語言版本為 TypeScript 6，`strict` 維持預設的開啟，`target` 為 `ES2025`，`lib` 為 `ES2025` 與 `ESNext.Disposable`，`module` 為 `NodeNext`，`package.json` 的 `type` 為 `module`，模組格式為 ES 模組。
  - TypeScript 6 的 `types` 預設為空陣列，不再自動載入所有 `@types` 套件；範例以 `"types": ["node"]` 載入 Node.js 的型別宣告。
  - TypeScript 沒有自己的執行期函式庫，`target` 與 `lib` 也不會補上執行環境缺少的內建 API；檔案、行程與網路的範例使用 Node.js 24 內建模組（`node:` 前綴）。其他執行環境以對等的內建 API 替換，要求不變。

## 範式

四種範式可在同一支程式中混用。標示「要求」者為規範；標示「實踐」者描述原型等級常見的寫法，不具強制力。

### 命令式（Imperative）

以指派、循序、條件分支與迴圈逐步改寫狀態。一次性腳本以此為起點最直接。

+ 實踐 :
  - 可變狀態 : 會重新指派的變數用 `let`，其餘用 `const`。`const` 只固定變數的綁定，陣列、`Map` 與物件的內容仍可改寫，累加結果時可直接對其 `push` 或 `set`。
  - 控制流程 : 走訪值用 `for...of`，需要索引時用 `array.entries()`；`for...in` 走訪的是字串鍵且包含繼承的屬性，不用於陣列。迴圈內可直接使用 `await`、`break` 與 `continue`，`forEach` 的回呼則無法中斷，也不會等待非同步工作。
  - 條件分支 : 以 `===` 比較；`switch` 每個分支以 `break`、`return` 或 `throw` 結尾。以 `typeof`、`in` 或可辨識聯集的標籤欄位分支時，編譯器會自動窄化型別。
  - 程序抽象 : 同一段步驟第二次用到時抽成 `function`；只執行一次的步驟留在模組頂層，依序寫下即可，ES 模組的頂層可直接使用 `await`。
+ 替代寫法 : TypeScript 不提供手動配置與釋放記憶體的語法，記憶體由執行環境回收。數值迴圈需要固定大小、連續配置的空間時，以 `Float64Array`、`Uint8Array` 等 TypedArray 一次配置後重複使用。
+ 範例 :

```typescript
function countWords(text: string): Map<string, number> {
  const counts = new Map<string, number>();
  for (const word of text.split(/\s+/)) {
    if (word === "") continue;
    counts.set(word, (counts.get(word) ?? 0) + 1);
  }
  return counts;
}

for (const [word, count] of countWords("to be or not to be")) {
  console.log(`${word}: ${count}`);
}
```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 程式設計範式／命令式」

### 物件導向（Object-Oriented Programming, OOP）

以物件結合狀態與操作該狀態的方法。原型中，只有需要保存狀態或存在多種可互換實作時，類別才比函式與物件字面值更省事。

#### 要求 : SD-2.4 LSP（里氏替換原則）（NON-NEGOTIABLE）

+ 鐵律 :
  - 子型別必須能夠完全替換其父型別，且不得破壞程式原有的行為語意。
  - 子型別不得加嚴父型別的前置條件、不得放寬父型別的後置條件，亦不得拋出父型別契約未涵蓋的異常。
+ TypeScript 的落實方式 :
  - 適用對象 : TypeScript 採結構化型別，`extends` 的子類別、`implements` 的類別，以及結構相符而被指派給該型別的物件字面值與函式，都是子型別，皆受本要求約束。
  - 編譯通過不等於符合 : 編譯器只比對成員與型別，不檢查數值範圍、回傳內容的語意與拋出的異常；這些契約須以註解寫在父型別上，實作須逐項遵守。
  - 參數型別 : 以方法語法（`load(name: string): T`）宣告的成員，參數採雙變檢查，實作把參數收窄仍可通過編譯。供他人實作的介面須以函式屬性語法（`load: (name: string) => T`）宣告，讓 `strict` 所含的 `strictFunctionTypes` 擋下收窄的參數；TypeScript 6 預設開啟 `strict`，不得將兩者關閉。
  - 異常 : 非同步方法回傳的 Promise 遭拒絕，等同拋出異常，同樣須在父型別契約之內。底層異常不在契約內時，須轉換為契約所列的異常。
  - 未支援的操作 : 不得以拋出「尚未實作」的覆寫充當實作；做不到的成員不列入該型別的宣告。
+ 理由 : 呼叫端依父型別的契約撰寫；子型別違反契約時，呼叫端會在不知情的情況下取得錯誤的行為。

#### 實踐

+ 封裝 : `#field` 在執行期也無法由外部存取；`private` 只在編譯期檢查，輸出的 JavaScript 仍可讀寫。需要維持不變條件的狀態用 `#field`，只讀的公開資料用 `readonly`。
+ 繼承 : `extends` 為單一繼承；覆寫的成員加上 `override`，配合不含於 `strict` 的 `noImplicitOverride`，可在父類別改名時得到編譯錯誤。只為共用一小段程式碼時，抽成一般函式更直接。
+ 多型 : 呼叫端的參數型別寫成 `interface`，具體物件依實際實作動態分派；泛型 `<T>` 提供參數多型。
+ 替代寫法 : TypeScript 不支援同名方法各有獨立實作的多載。多個多載簽章共用一個實作，或把參數宣告為聯集型別，在函式內窄化後分支。
+ 類別與原型 : `class` 建立在 JavaScript 的原型委派上。方法從實例取出後單獨傳遞會失去 `this`，傳遞時以箭頭函式包裝，或把該成員寫成箭頭函式屬性。`JSON.parse` 還原的物件沒有類別的原型，也就沒有其方法。

#### 範例

```typescript
import { readFile } from "node:fs/promises";

class SourceError extends Error {
  override name = "SourceError";
}

interface TextSource {
  /** 接受任意字串；回傳該名稱的完整內容，無法取得時一律以 SourceError 拒絕。 */
  readonly load: (name: string) => Promise<string>;
}

class MemorySource implements TextSource {
  readonly #entries: ReadonlyMap<string, string>;

  constructor(entries: ReadonlyMap<string, string>) {
    this.#entries = entries;
  }

  readonly load = async (name: string): Promise<string> => {
    const text = this.#entries.get(name);
    if (text === undefined) throw new SourceError(`查無內容：name=${name}`);
    return text;
  };
}

class FileSource implements TextSource {
  readonly #root: URL;

  constructor(root: URL) {
    this.#root = root;
  }

  readonly load = async (name: string): Promise<string> => {
    try {
      return await readFile(new URL(encodeURIComponent(name), this.#root), "utf8");
    } catch (error) {
      // 檔案系統的異常不在 TextSource 的契約內，轉換後再向上傳遞。
      throw new SourceError(`讀取失敗：name=${name}`, { cause: error });
    }
  };
}

async function countCharacters(source: TextSource, name: string): Promise<number> {
  return (await source.load(name)).length;
}
```

#### 反例

```typescript
class ShortNameSource implements TextSource {
  readonly load = async (name: string): Promise<string> => {
    if (name.length > 8) throw new RangeError("名稱過長"); // 加嚴前置條件，且異常不在契約內
    return ""; // 放寬後置條件：查無內容時未拒絕
  };
}
```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 程式設計範式／物件導向」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

### 函數式（Functional Programming, FP）

以函式的求值與組合描述計算。適合原型中的資料轉換與規則計算。

+ 適用要求 : SD-2.4（傳入高階函式的回呼是其參數型別的子型別）。
+ 實踐 :
  - 純函數 : 計算寫成只依賴參數的函式；目前時間、亂數與環境變數由呼叫端取得後以參數傳入，同一份輸入就能重現結果。
  - 不可變性 : 參數型別標為 `readonly T[]` 或 `Readonly<T>`，以展開語法 `{ ...item, price }` 產生新值。兩者皆為編譯期檢查且只涵蓋一層；`Object.freeze` 在執行期生效，同樣只涵蓋一層。
  - 排序 : `sort` 與 `reverse` 會改寫原陣列；`toSorted` 與 `toReversed` 回傳新陣列，型別已含於 `ES2025`。
  - 分組與集合運算 : `Map.groupBy` 依鍵分組並回傳新的 `Map`；`Set` 的 `union`、`intersection`、`difference` 回傳新的 `Set`，皆不改寫來源。
  - 高階函式 : 用 `map`、`filter`、`flatMap`、`reduce` 表達轉換。`reduce` 的初始值為空物件或空陣列時，以型別參數標明累加型別；累加邏輯難以一眼看懂時，改用迴圈更直接。
  - 非同步轉換 : `map` 搭配 `async` 回呼得到的是 Promise 陣列，以 `await Promise.all(...)` 收集；`filter` 的 `async` 回呼回傳的 Promise 恆為真值，會失去過濾效果。
  - 副作用 : 讀檔、網路與輸出集中在模組頂層或 `main` 函式，中間的計算維持純函數。
+ 替代寫法 :
  - 函數組合與柯里化 : 沒有管線運算子與自動柯里化；組合以具名的中間變數或巢狀呼叫表達，柯里化以回傳箭頭函式的閉包表達。
  - 單子 : 沒有通用的單子語法；非同步結果以 `Promise` 與 `async`/`await` 表達，多種結果以可辨識聯集表達。
  - 惰性求值 : 陣列方法會立即求值；需要逐項產生時用產生器函式 `function*` 與 `yield`，再以迭代器的 `map`、`filter`、`take` 逐項轉換，以 `toArray` 收集；這些方法的型別含於 `ES2025`。
  - 遞迴 : 執行環境不保證尾呼叫最佳化，深度隨資料量增加的遞迴改寫為迴圈。
+ 範例 :

```typescript
interface OrderLine {
  readonly category: string;
  readonly price: number;
  readonly quantity: number;
}

const atLeast = (minimum: number) => (line: OrderLine): boolean =>
  line.price * line.quantity >= minimum;

function totalByCategory(lines: readonly OrderLine[]): ReadonlyMap<string, number> {
  return lines.reduce<ReadonlyMap<string, number>>(
    (totals, line) =>
      new Map([
        ...totals,
        [line.category, (totals.get(line.category) ?? 0) + line.price * line.quantity],
      ]),
    new Map(),
  );
}

const lines: readonly OrderLine[] = [
  { category: "book", price: 300, quantity: 2 },
  { category: "pen", price: 20, quantity: 1 },
  { category: "book", price: 150, quantity: 1 },
];

console.log(totalByCategory(lines.filter(atLeast(100)))); // Map(1) { 'book' => 750 }
```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 程式設計範式／函數式」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

### 響應式（Reactive）

以資料流與變化傳播描述計算。原型中只有處理連續到達的事件或資料時才值得採用；單次的非同步結果用 `await` 即可。

+ 適用要求 : SD-2.4（自行實作的 `AsyncIterable` 與事件監聽函式是其介面的子型別）。
+ 實踐 :
  - 非同步事件傳播 : 元素於可用時經由事件迴圈送達，等待期間不阻塞其他工作；長時間的同步計算仍會阻塞同一個事件迴圈，移至 Worker 執行。
  - 結束與取消 : `for await...of` 迴圈以 `break`、`return` 或異常離開時，會呼叫來源的 `return()`，產生器中的 `finally` 與 `using` 隨之執行。由外部取消時傳入 `AbortSignal`。
+ 替代寫法 : TypeScript 6 的語言與標準函式庫沒有可觀察序列（Observable），各機制以下列寫法替代。
  - 資料流 : 以 `AsyncIterable<T>` 表達，由非同步產生器 `async function*` 產生元素，`for await...of` 消費。
  - 訂閱與推送 : 來源主動推送且有多個消費者時，用 `EventTarget` 的 `addEventListener`，以 `{ signal }` 選項統一取消訂閱。
  - 運算子組合 : `map`、`filter`、`take` 等運算子各寫成接收並回傳 `AsyncIterable<T>` 的產生器函式，只寫用得到的幾個；`ES2025` 的迭代器方法只適用於同步迭代器。
  - 背壓 : 非同步產生器由消費者拉取，處理完一個元素才要求下一個，生產速度自然受限；`EventTarget` 沒有背壓，元素多於處理能力時改用拉取式來源或 `ReadableStream`。
  - 排程 : 沒有排程器抽象；以 `queueMicrotask` 或 `setTimeout` 決定在事件迴圈中的執行時機。
  - 相依值的自動重算 : 沒有內建機制；相依關係少時以 getter 在讀取時重算，或在變更事件的監聽函式中重算。
+ 範例 :

```typescript
import { memoryUsage } from "node:process";
import { setInterval } from "node:timers/promises";

async function* sampleHeap(intervalMs: number): AsyncGenerator<number> {
  for await (const _ of setInterval(intervalMs)) {
    yield memoryUsage().heapUsed;
  }
}

async function* map<T, U>(
  source: AsyncIterable<T>,
  transform: (value: T) => U,
): AsyncGenerator<U> {
  for await (const value of source) yield transform(value);
}

async function* take<T>(source: AsyncIterable<T>, count: number): AsyncGenerator<T> {
  if (count <= 0) return;
  let taken = 0;
  for await (const value of source) {
    yield value;
    taken += 1;
    if (taken >= count) return; // 離開迴圈時一併結束上游的計時器
  }
}

const megabytes = map(sampleHeap(100), (bytes) => bytes / 1024 / 1024);
for await (const value of take(megabytes, 3)) {
  console.log(`${value.toFixed(1)} MB`);
}
```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 程式設計範式／響應式」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

## 安全底線

本章條目皆為必須，一次性腳本亦不例外。

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 鐵律 :
  - 所有來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式，四項缺一不可。
  - 一旦發現輸入違反前置條件，必須立即中止執行並回報明確錯誤。
  - 未通過邊界驗證的輸入不得進入內部狀態。
+ TypeScript 的落實方式 :
  - 型別註記在執行期不存在。`JSON.parse` 與 `response.json()` 的結果須以 `unknown` 接收，經執行期檢查後才轉為內部型別；不得以 `as`、`any` 或非空斷言 `!` 代替檢查。
  - 命令列參數與環境變數同樣視為外部輸入，取得的值為字串或 `undefined`，須先檢查再轉換。
  - 型別 : 以 `typeof`、`Array.isArray` 檢查；`typeof null` 為 `"object"`，須另行排除。
  - 範圍 : 數值須以 `Number.isInteger` 或 `Number.isFinite` 排除 `NaN` 與無限大，再比對上下限。
  - 格式 : 正規表示式須以 `^` 與 `$` 比對完整字串。
  - 不得猜測式修正 : `parseInt("12abc", 10)` 得到 `12`、`Number("")` 得到 `0`，字串轉數值前須先確認格式。已提供但不合法的值，不得以 `??`、`||` 或截斷替換後繼續。
  - 回報 : 以 `throw` 中止，錯誤訊息須含欄位名稱與實際值；欄位屬機密時只寫欄位名稱與違反的條件。
  - 未知欄位 : 只取用已定義的欄位組成新物件，未定義的擴充欄位可忽略；寬容僅限於此（AR-1）。
  - 長度與範圍的上下限數值由規約決定。
+ 理由 : 避免髒資料污染內部狀態。
+ 範例 :

```typescript
interface ImportJob {
  readonly name: string;
  readonly batchSize: number;
  readonly startDate: string;
}

// 上限的數值由規約決定。
interface ImportLimits {
  readonly maxNameLength: number;
  readonly maxBatchSize: number;
}

function fail(field: string, value: unknown): never {
  throw new Error(`設定欄位不合法：${field}=${JSON.stringify(value)}`);
}

function isCalendarDate(value: string): boolean {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const date = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(date.getTime()) && date.toISOString().startsWith(value);
}

function parseImportJob(text: string, limits: ImportLimits): ImportJob {
  const data: unknown = JSON.parse(text); // 非 JSON 時拋出 SyntaxError，直接中止
  if (typeof data !== "object" || data === null) return fail("(root)", data);

  const { name, batchSize, startDate } = data as Record<string, unknown>; // 欄位仍為 unknown
  if (typeof name !== "string" || name.length === 0 || name.length > limits.maxNameLength) {
    return fail("name", name);
  }
  if (
    typeof batchSize !== "number" ||
    !Number.isInteger(batchSize) ||
    batchSize < 1 ||
    batchSize > limits.maxBatchSize
  ) {
    return fail("batchSize", batchSize);
  }
  if (typeof startDate !== "string" || !isCalendarDate(startDate)) {
    return fail("startDate", startDate);
  }
  return { name, batchSize, startDate };
}
```

+ 反例 :

```typescript
const job = JSON.parse(text) as ImportJob; // 未做任何執行期檢查
const batchSize = Math.max(job.batchSize, 1); // 把不合法的值改成 1 後繼續
```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 鐵律 :
  - 絕不撰寫空的 `catch {}` 或 `catch (error) {}`。
  - 捕捉異常後，至少須記錄完整上下文日誌，或轉換為具備業務語意的領域異常向上傳遞。
+ TypeScript 的落實方式 :
  - 原型以不捕捉為優先 : 沒有要補充的上下文時不寫 `try`，讓異常傳到頂層中止程式。
  - 轉換 : 重新拋出時須以 `new XxxError(message, { cause: error })` 保留原始異常；訊息含操作名稱與相關識別碼。
  - 記錄 : 日誌須包含操作名稱、相關識別碼與異常物件本身，不得只寫 `error.message`。
  - `catch` 變數 : `strict` 下型別為 `unknown`，讀取屬性前須以 `instanceof Error` 窄化；只處理特定異常時，其餘須原樣 `throw`。
  - Promise : 每個 Promise 須以 `await`、`return` 或含處理內容的 `.catch` 接手；`.catch(() => undefined)` 等同空的 `catch`，以 `void` 運算子丟棄 Promise 也不算處理。
  - `Array.prototype.forEach` 與事件監聽函式不等待 `async` 回呼：前者須改用 `for...of` 或 `Promise.all`，後者須在回呼內自行捕捉並記錄。
  - `Promise.allSettled` 不會拒絕，須逐一檢查 `status` 為 `"rejected"` 的結果並記錄或拋出。
  - `finally` 區塊不得使用 `return`、`break` 或 `continue` 離開，否則進行中的異常會被丟棄。
+ 理由 : 異常被吞沒後，錯誤狀況不再可見，程式在錯誤狀態下繼續執行。
+ 範例 :

```typescript
import { writeFile } from "node:fs/promises";

class ReportSaveError extends Error {
  override name = "ReportSaveError";
}

async function saveReport(reportId: string, path: string, content: string): Promise<void> {
  try {
    await writeFile(path, content, "utf8");
  } catch (error) {
    throw new ReportSaveError(`報表儲存失敗：reportId=${reportId}, path=${path}`, {
      cause: error,
    });
  }
}

async function saveAll(reports: ReadonlyMap<string, string>): Promise<void> {
  for (const [reportId, content] of reports) {
    await saveReport(reportId, `${encodeURIComponent(reportId)}.txt`, content);
  }
}
```

+ 反例 :

```typescript
reports.forEach(async (content, reportId) => {
  await saveReport(reportId, `${reportId}.txt`, content); // 回傳的 Promise 無人接手
});

const text = await readFile(path, "utf8").catch(() => null); // 無日誌也未向上傳遞
```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 鐵律 :
  - 檔案控制代碼、資料庫連線、網路 Socket 與互斥鎖等非記憶體資源，必須透過語言提供的自動釋放機制管理。
  - 資源釋放必須在發生異常時仍獲得保證。
+ TypeScript 的落實方式 :
  - 同步釋放的資源（實作 `Symbol.dispose`）須以 `using` 宣告，非同步釋放的資源（實作 `Symbol.asyncDispose`）須以 `await using` 宣告；離開區塊時依宣告的相反順序釋放，異常離開時亦同。
  - 取得資源的運算式須直接寫在 `using` 宣告，或 `DisposableStack`、`AsyncDisposableStack` 的 `use`、`adopt` 引數中；取得與登記之間不插入可能拋出異常的敘述。
  - 資源型別只有 `close()` 之類的方法時，須以 `adopt` 將釋放動作登記於 `DisposableStack` 或 `AsyncDisposableStack`，並以 `using` 或 `await using` 宣告該堆疊，不得以手動呼叫代替。
  - 以回呼界定範圍、並於回呼結束或異常時自動釋放的 API（如 Web Locks 的 `navigator.locks.request`）視為自動釋放機制，可直接使用。
  - 在 `using` 的範圍內回傳使用該資源的 Promise 時，須寫 `return await`，否則資源會先於工作完成而釋放。
  - 資源持有期間不得呼叫 `process.exit()`，它會略過釋放；需要指定結束代碼時設定 `process.exitCode`。
  - 只需整份內容時，優先使用自行開關檔案的 `readFile` 與 `writeFile`，不取得控制代碼。
  - 型別前提 : `ES2025` 不含資源管理的型別，`lib` 須另列 `ESNext.Disposable`。
  - 執行前提 : `target` 為 `ES2025` 時 `using` 由編譯器轉譯，但 `Symbol.dispose`、`Symbol.asyncDispose`、`DisposableStack` 與 `AsyncDisposableStack` 須由執行環境提供；Node.js 24 已內建，其他執行環境缺少時須在使用前補上定義。
+ 理由 : 若釋放動作只存在於正常執行路徑，異常發生時釋放即被跳過，資源持續被佔用。
+ 範例 :

```typescript
import { open } from "node:fs/promises";

async function readSignature(path: string): Promise<string> {
  await using file = await open(path, "r");
  const { buffer, bytesRead } = await file.read(Buffer.alloc(8), 0, 8, 0);
  return buffer.toString("hex", 0, bytesRead);
}

interface Connection {
  readonly ping: () => Promise<string>;
  readonly close: () => Promise<void>;
}

async function pingOnce(connect: () => Promise<Connection>): Promise<string> {
  await using stack = new AsyncDisposableStack();
  // Connection 只提供 close()，以 adopt 登記釋放動作。
  const connection = stack.adopt(await connect(), (opened) => opened.close());
  return await connection.ping();
}
```

+ 反例 :

```typescript
const file = await open(path, "r");
const text = await file.readFile("utf8"); // 此處拋出異常時，下一行不會執行
await file.close();
```

### CW-5.5 併發安全：持有鎖期間的 I/O（NON-NEGOTIABLE）

本條只採用 CW-5.5 的細則「持有鎖期間的 I/O」。

+ 鐵律 : 絕不在持有鎖的期間執行耗時的外部網路 I/O。
+ TypeScript 的落實方式 :
  - 適用對象 : 以 Promise 實作的互斥鎖、`navigator.locks.request` 的回呼，以及以 `Atomics` 對 `SharedArrayBuffer` 實作的鎖。單一事件迴圈中，不含 `await` 的同步區段不會被其他工作插入，不需要鎖。
  - 持有鎖的範圍內不得 `await` 外部網路呼叫，包含 `fetch`，以及間接發出網路請求的函式。
  - 外部網路呼叫須在取得鎖之前完成並驗證結果；更新後需要通知外部時，在釋放鎖之後才發出。
  - 以 `using` 持有的鎖在區塊結束時才釋放；函式後段還有網路呼叫時，須以獨立的 `{ }` 區塊界定持有範圍。
+ 理由 : 鎖外執行外部網路 I/O，可避免其他等待同一把鎖的工作因外部回應時間而停滯。
+ 範例 :

```typescript
import { readFile, writeFile } from "node:fs/promises";

class Mutex {
  #tail: Promise<void> = Promise.resolve();

  async acquire(): Promise<Disposable> {
    const previous = this.#tail;
    let release!: () => void;
    this.#tail = new Promise<void>((resolve) => {
      release = resolve;
    });
    await previous;
    return { [Symbol.dispose]: () => release() };
  }
}

const logLock = new Mutex();

// maxLength 的數值由規約決定。
async function fetchStatus(url: URL, maxLength: number): Promise<string> {
  const response = await fetch(url);
  const text = await response.text();
  if (!response.ok) throw new Error(`取得狀態失敗：url=${url.href}, status=${response.status}`);
  if (text.length > maxLength || !/^[a-z]+$/.test(text)) {
    throw new Error(`狀態內容不合法：url=${url.href}, length=${text.length}`);
  }
  return text;
}

async function recordStatus(url: URL, logPath: string, maxLength: number): Promise<void> {
  const status = await fetchStatus(url, maxLength); // 網路呼叫在鎖外完成

  using _lock = await logLock.acquire();
  const log = await readFile(logPath, "utf8"); // 讀取與寫回之間不允許其他工作插入
  await writeFile(logPath, `${log}${url.href} ${status}\n`, "utf8");
}
```

+ 反例 :

```typescript
using _lock = await logLock.acquire();
const status = await fetchStatus(url, maxLength); // 其他等待者隨外部回應時間停滯
```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 鐵律 :
  - 進行任何結構重構前，必須先確保具備自動化單元測試保護網；缺少時須先補齊測試，再進行重構。
  - 重構必須以小步提交進行，並持續驗證。
+ TypeScript 的落實方式 :
  - 重構是在不改變外部可觀察行為的前提下改善內部結構；改變行為的變更不屬於重構。原型沒有測試時，可以新增或改變功能，但不得進行結構重構。
  - 型別檢查不等於測試 : `tsc --noEmit` 通過只代表型別相容，不能取代單元測試。專案有 `tsconfig.json` 時，TypeScript 6 的 `tsc` 在引數另外指定檔案時會回報錯誤（除非加上 `--ignoreConfig`）；須不帶檔名執行 `tsc --noEmit`，使專案的編譯選項生效。
  - 目標程式碼寫在模組頂層而無法單獨匯入時，測試前的調整只限於加上 `export` 與把頂層執行移入另一個進入點檔案，其餘結構在測試通過後才變更。
  - 每次提交只含一項重構（如抽出一個函式、把回呼改為 `async`/`await`），提交前須執行 `tsc --noEmit` 與單元測試並全數通過。
  - 測試須以自動化方式執行，以 `console.log` 人工比對輸出不算保護網。測試框架的選用與寫法由規約決定，範例使用 Node.js 內建的 `node:test`。
+ 理由 : 自動化單元測試是驗證行為未改變的依據，小步提交使每一步的驗證範圍可控。
+ 範例 : 先為「命令式」條目的 `countWords` 補上測試並確認通過，再改寫其內部結構。

```typescript
import assert from "node:assert/strict";
import { test } from "node:test";
import { countWords } from "./count-words.js";

await test("重複的單字累計次數", () => {
  assert.deepEqual(countWords("to be to"), new Map([["to", 2], ["be", 1]]));
});

await test("空白字串沒有單字", () => {
  assert.deepEqual(countWords("  "), new Map());
});
```

+ 反例 : 在沒有測試的腳本上，一次把所有函式改寫為類別並以單一提交完成，只以編譯通過作為驗證。

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

+ 鐵律 :
  - 撰寫程式時必須落實安全編碼，包含輸出編碼與注入防禦。
  - 輸出編碼 : 資料輸出至其他直譯情境前，須依該情境編碼。
  - 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
  - 通過 CW-5.1 驗證的資料用於查詢、指令或輸出時，仍受本條約束。
+ TypeScript 的落實方式 :
  - 樣板字串只是字串拼接，不具任何編碼或跳脫效果；不得直接把外部資料插入 HTML、SQL 或命令字串。
  - HTML : 瀏覽器中以 `textContent` 寫入文字，不得把未編碼的外部資料指派給 `innerHTML`；自行組成 HTML 字串時，文字與加引號的屬性值須先編碼 `&`、`<`、`>`、`"`、`'`。此編碼不適用於 `<script>`、`<style>` 與網址情境。
  - 網址 : 查詢參數以 `URLSearchParams` 組成，單一路徑片段以 `encodeURIComponent` 編碼；輸出至 `href` 或 `src` 的外部網址，另須以 `new URL()` 解析並確認 `protocol` 為允許的協定。
  - JSON : 以 `JSON.stringify` 產生，不得手動拼接；嵌入 `<script>` 時另須把 `<` 取代為 `\u003c`。
  - SQL : 敘述與值須分開傳給驅動程式的參數化查詢；資料表與欄位名稱無法參數化，須從程式內的固定清單選取。
  - 外部命令 : 須使用 `execFile` 或 `spawn`，以陣列傳遞引數且不開啟 `shell`，不得以 `exec` 執行含外部資料的命令字串；被呼叫的程式支援時，以 `--` 隔開選項與外部資料。
  - 正規表示式 : 外部文字組入 `new RegExp()` 的樣式前，須以 `RegExp.escape` 編碼；其型別含於 `ES2025`，執行環境須提供該方法。
  - 動態程式碼 : 外部資料不得傳入 `eval`、`new Function`、字串形式的 `setTimeout`，也不得作為 `import()` 的模組路徑。
+ 理由 : 未編碼的輸出與未隔離的外部資料會被當成程式碼或指令執行，造成注入與跨站腳本等漏洞。
+ 範例 :

```typescript
import { execFile } from "node:child_process";
import { promisify } from "node:util";

const HTML_ENTITIES: Readonly<Record<string, string>> = {
  "&": "&amp;",
  "<": "&lt;",
  ">": "&gt;",
  '"': "&quot;",
  "'": "&#39;",
};

function escapeHtml(value: string): string {
  return value.replace(/[&<>"']/g, (character) => HTML_ENTITIES[character] ?? character);
}

function renderComment(author: string, body: string): string {
  return `<p title="${escapeHtml(author)}">${escapeHtml(body)}</p>`;
}

// 標記樣板把敘述與值分開；佔位符的形式依資料庫驅動程式而定。
function sql(strings: TemplateStringsArray, ...values: readonly unknown[]) {
  return { text: strings.join("?"), values };
}

function findUserQuery(email: string) {
  return sql`SELECT id, name FROM users WHERE email = ${email}`;
}

const run = promisify(execFile);

async function fileHistory(path: string): Promise<string> {
  const { stdout } = await run("git", ["log", "--oneline", "--", path]);
  return stdout;
}
```

+ 反例 :

```typescript
const query = `SELECT id FROM users WHERE email = '${email}'`;
exec(`git log --oneline ${path}`);
element.innerHTML = `<p>${comment}</p>`;
```

## 治理

+ 效力 : 本指南適用於選用原型等級的 TypeScript 專案；同一事項另有規約規範時，以規約為準；規約未規範的事項，先依本指南，再依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的要求，規約僅能加嚴，不得放寬或覆寫。
+ 實踐的效力 : 標示為實踐或替代寫法的內容不具強制力；須成為要求時，先補入憲章再重新生成本指南。
+ 等級變更 : 程式轉為長期維護時，改選用其他等級的語言範式指南，並依該等級檢視既有程式碼；結構調整依 CW-5.6 進行。
+ 修訂程序 : 依據的憲章或知識文件修訂時，重新生成本指南，並檢視依本指南展開的規約與程式。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其展開未放寬本指南的要求；審查程式時，逐條核對 SD-2.4 與「安全底線」各條目，不以原型為由略過。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄適用等級、四種範式與六項安全底線。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。
  - 1.1.0 : 次要版本，方向由 TypeScript 5.2 改為 TypeScript 6，條目與鐵律不變；範例前提改為 `ES2025` 與 Node.js 24，並寫明 `types` 的預設值；函數式補充分組、集合運算與迭代器方法；CW-5.4 改以 `DisposableStack` 與 `AsyncDisposableStack` 管理只有 `close()` 的資源；CW-5.6 補充 `tsc` 的執行方式；CW-5.8 新增正規表示式的編碼。

**版本**: 1.1.0 | **通過日期**: 2026-12-22 | **最後修訂**: 2026-12-23
