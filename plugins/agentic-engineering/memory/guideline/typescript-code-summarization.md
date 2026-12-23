# TypeScript 程式摘要指南

+ 依據 : 抽象層級提升原理憲章, 資料流、狀態變遷與副作用追蹤原理憲章, 控制流簡化與邊界條件捕捉原理憲章, 設計模式與程式慣用法還原原理憲章, 結構化表達與事實忠實度原理憲章, 設計模式應用原理知識

## 抽象層級

本指南規範如何將既有的 TypeScript 6 程式碼解讀並還原為邏輯描述，不規範程式碼的撰寫方式。範例的程式碼為解讀對象，部分刻意包含待揭露的缺陷，並於範例註明。

範例以 `strict` 啟用、`lib` 為 `esnext` 與 `dom` 為前提。辨識表所列的標準函式庫用法，其型別是否可用取決於被解讀專案的 `target` 與 `lib`，實際行為由執行環境提供。

條目的要求沿用憲章的條目編號；要求句末以括號列出多個編號者，為多份憲章共同規範的同一事項，只寫於該處。

### SM-1.1 從「How（語法操作）」轉向「What & Why（業務意圖）」

+ 強度 : 應
+ 要求 :
  - 摘要應以業務意圖陳述程式碼所做的事，避免描述宣告、遍歷、條件判斷與寫入容器等語法操作。
  - 陣列方法鏈應合併為一個意圖，不應逐一轉述每個方法呼叫。
  - 僅作用於編譯期的語法（`interface`、`type`、泛型參數、`satisfies`、`as const`）不應寫成執行步驟；其承載的限制屬於對外契約時，依 SM-1.2 的介面層陳述。
  - `enum`、含值的 `namespace`、建構子的參數屬性（如 `constructor(private readonly x: X)`）會產生執行期程式碼，不應視為僅作用於編譯期的語法；參數屬性應解讀為欄位的初始化。
  - 資料結構的選用屬於設計決策時，應於 SM-1.2 的實作細節層陳述，並說明選用的目的。
+ 辨識與表述 :

  | 語法結構 | 摘要表述 |
  | --- | --- |
  | 陣列的 `filter` / `map` / `flatMap` 鏈 | 「篩選出……並轉為……」，以領域條件取代述詞 |
  | 迭代器輔助方法鏈，如 `values().filter(...).map(...).take(n)` | 同樣合併為一個意圖；延遲求值依 SM-2.1 陳述 |
  | `Object.groupBy`、`Map.groupBy` | 「依……分組」 |
  | `reduce`、累加的 `for...of` | 依累積結果陳述：「加總」「分組」「合併」，不寫「逐一累加」 |
  | `new Map(...)`、`Object.fromEntries(...)`、`Record<K, V>` 的填入 | 「建立以……查詢的索引」 |
  | `new Set(...)` | 用於去重時寫「去除重複的……」；用於 `has` 時寫「判斷是否屬於……」 |
  | `Set` 的 `union`、`intersection`、`difference`、`symmetricDifference`、`isSubsetOf` | 「合併……」「同時屬於……」「屬於……但不屬於……」「只屬於其中一方的……」「……皆包含於……」；前四者產生新的 `Set`，不修改來源 |
  | 解構、展開 `...`、選擇性串連 `?.` | 不單獨敘述；`?.` 改變結果時依 SM-3.4 列為邊界行為 |

+ 範例 :

  ```ts
  interface Order {
    readonly id: string;
    readonly status: "pending" | "paid";
  }

  export function indexPaidOrders(orders: readonly Order[]): ReadonlyMap<string, Order> {
    return new Map(
      orders.filter((o) => o.status === "paid").map((o) => [o.id, o] as const),
    );
  }
  ```

  摘要 :
  - 目的 : 篩選出已付款的訂單，並建立以訂單編號查詢的索引。
  - 資料形態 : `readonly Order[]` → 篩選已付款者 → `ReadonlyMap<string, Order>`；索引的值為原訂單物件的參考，未複製。
  - 副作用 : 無（純粹運算）。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上拋出：無顯式拋出。
  - 邊界行為 : 訂單編號重複時，後出現者覆蓋先出現者（依據：`Map` 建構時同鍵後者取代前者）。

+ 反例 : 「呼叫 `filter` 檢查 `status` 是否等於 `"paid"`，再呼叫 `map` 產生二元組，最後傳入 `Map` 建構子。」——依序翻譯方法呼叫，未陳述目的。

### SM-1.2 分層金字塔摘要（Hierarchical Pyramidal Summarization）

+ 強度 : 應
+ 要求 :
  - 摘要應依閱讀者需求決定展開到哪一層，並由外而內展開，避免略過外層直接陳述內層細節。
  - 各層應限於陳述該層的內容，避免將內層細節混入外層。
  - 只展開外層時，仍必須保留 SM-2.3 的副作用標註與 SM-3.3 的失敗反應，兩者可置於介面層的後置條件。
+ 辨識與表述 :

  | 層次 | 辨識對象 | 摘要表述 |
  | --- | --- | --- |
  | 系統／模組層 | `export` 的項目、`import` 的來源、模組頂層的狀態與執行陳述式 | 模組的角色、外部相依與核心職責 |
  | 介面／公開契約層 | 匯出函式與類別的簽章、多載簽章、`public` 成員、參數預設值、`asserts x is T` 與 `x is T` | 輸入、回傳、前置與後置條件；回傳 `Promise<T>` 時寫明為非同步，並說明完成時已達成的事項 |
  | 執行流程層 | 函式本體的階段、分支、`await` 點、狀態更新 | 關鍵階段、決策分支與狀態轉換 |
  | 演算法與實作細節層 | `WeakMap`、`TypedArray`、記憶化、`structuredClone`、註解標明的變通寫法、`@ts-expect-error` | 選用的目的；限於特殊選用、最佳化與變通寫法 |

  - 多載應摘要為一份契約，並列出各簽章的輸入與輸出對應；行為以實作簽章的本體為準。
  - 型別標註只在編譯期檢查，前置條件應區分「型別宣告的限制」與「執行期檢查的限制」。
  - TypeScript 6 的 `strict` 預設啟用；`tsconfig.json` 明確關閉 `strict` 或 `strictNullChecks` 時，型別未列出 `null` 與 `undefined` 不表示已排除，不應據以寫成前置條件。無法得知編譯設定時，依 SM-5.4 標註。
+ 範例 : 含待揭露的缺陷，註解與並行呼叫時的行為不符。

  ```ts
  const cache = new Map<string, number>();

  /** 取得幣別匯率；同一幣別只會查詢一次。 */
  export async function getRate(
    currency: string,
    load: (currency: string) => Promise<number>,
  ): Promise<number> {
    const hit = cache.get(currency);
    if (hit !== undefined) return hit;
    const rate = await load(currency);
    cache.set(currency, rate);
    return rate;
  }
  ```

  摘要 :
  - 系統／模組層 : 提供匯率查詢，並於模組內保存已查得的匯率；實際查詢依賴呼叫端傳入的 `load`。
  - 介面／公開契約層 :
    - 輸入幣別與查詢函式，非同步回傳匯率（`number`）；幣別的合法性未於執行期檢查。
    - 後置條件 : 成功後該幣別的匯率已存在於快取。
    - 〔副作用〕寫入模組層級的快取 `cache`。
    - 〔副作用：未確認〕`load` 由呼叫端提供，是否變更外部狀態無法從此處確認。
    - 失敗反應 : 降級處理：無；重試或補償：無；向上拋出：`load` 的失敗未被攔截，直接傳給呼叫端，且不寫入快取。
  - 執行流程層 :
    - 不再查詢的條件 : 快取已有該幣別時，直接回傳快取值。
    - 主流程 : 1. 查詢匯率。2. 寫入快取。3. 回傳匯率。
  - 演算法與實作細節層 : 以 `Map` 依幣別保存匯率以省去重複查詢；程式碼中沒有過期或清除機制。
  - 〔名實不符〕註解稱同一幣別只會查詢一次；第一次查詢完成前再次呼叫時，快取仍無值，會重複查詢（依據：`cache.set` 位於 `await` 之後）。

### SM-1.3 語意分塊（Semantic Chunking）

+ 強度 : 應
+ 要求 :
  - 摘要應將連續的程式碼行切分為具備獨立子目標的區塊，以區塊為單位歸納，避免逐行對應。
  - 區塊名稱應陳述子目標；區塊構成線性流程時，應以編號步驟呈現（SM-1.3、SM-5.3）。
  - 切分應依子目標的內聚程度，不應以行數、`await` 的位置或 `{}` 區塊作為切分依據。
  - 程式碼僅具單一子目標時，整段應視為一個區塊。
+ 辨識與表述 :

  | 語法結構 | 摘要表述 |
  | --- | --- |
  | 連續的 `if (...) throw` / `return`、斷言函式呼叫 | 合併為「輸入校驗」或「權限檢查」區塊，內容依 SM-3.1 |
  | 連續多個服務於同一結果的 `const` | 合併為一個計算區塊，以結果命名 |
  | `await Promise.all([...])` | 合併為一個「同時取得……」區塊，不拆為多個步驟 |
  | 函式內的區域函式、立即呼叫函式運算式 | 依其服務的子目標併入所屬區塊 |

+ 範例 :

  ```ts
  interface CartLine {
    readonly sku: string;
    readonly unitPrice: number;
    readonly quantity: number;
  }
  interface Quote {
    readonly lines: readonly CartLine[];
    readonly total: number;
  }

  export function quote(lines: readonly CartLine[], taxRate: number): Quote {
    if (lines.length === 0) throw new RangeError("empty cart");
    if (!(taxRate >= 0)) throw new RangeError("invalid tax rate");

    const subtotal = lines.reduce((sum, l) => sum + l.unitPrice * l.quantity, 0);
    const total = Math.round(subtotal * (1 + taxRate));

    return { lines, total };
  }
  ```

  摘要 :
  - 目的 : 依購物車品項與稅率產生含稅報價。
  - 資料形態 : `readonly CartLine[]` 與稅率 → 計算含稅總額 → `Quote`（沿用傳入的品項陣列，加上總額）。
  - 流程 :
    1. 輸入校驗 : 購物車為空，或稅率不是大於等於 0 的數值（含 `NaN`）時，拋出 `RangeError`。
    2. 含稅計價 : 加總各品項的單價乘數量，加計稅額後四捨五入至整數。
    3. 組成報價 : 回傳品項與總額。
  - 副作用 : 無（純粹運算）。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上拋出：上述兩種 `RangeError`。
  - 邊界行為 : 捨入前以 `number` 計算，單價或稅率含小數時可能帶有浮點誤差（依據：`subtotal * (1 + taxRate)`）。
  - 隱含假設 : 單價與數量為有效數值（依據：未檢查 `unitPrice` 與 `quantity`）。

## 資料流與副作用

### SM-2.1 輸入－轉換－輸出映射（IPO, Input-Process-Output Mapping）

+ 強度 : 應
+ 要求 :
  - 摘要應依序呈現輸入形態、轉換步驟與輸出形態，並以具體的型別或結構名稱指稱各階段的資料。
  - 輸入形態應標示資料來源；輸出形態未改變時，應寫明形態不變並說明內容的變化。
  - 摘要應優先追蹤核心資料結構，避免羅列迴圈索引、計數器等輔助變數。
  - 型別斷言不應寫成驗證或轉換；應寫明該形態是宣稱而未經執行期檢查。
  - 僅委派呼叫而未改變資料形態時，簡述委派對象即可。
+ 辨識與表述 :

  | 語法結構 | 摘要表述 |
  | --- | --- |
  | `JSON.parse(s) as T`、`(await res.json()) as T` | 「將 JSON 字串解析後視為 `T`，未驗證結構」 |
  | `unknown` 經 `typeof`、`in`、`instanceof` 或 `x is T` 函式縮窄 | 「驗證……後作為 `T` 使用」，寫出實際檢查的欄位 |
  | 未標註回傳型別而由編譯器推斷為型別述詞的函式，如 `filter((x) => x !== undefined)` | 「排除……」；述詞由本體推斷，與明寫的 `x is T` 不同，依本體的條件陳述即可 |
  | 物件展開 `{ ...a, x }`、`Array.from`、`slice` | 「建立……的淺層複本並改變……」；巢狀物件仍與來源共用 |
  | `structuredClone(a)` | 「建立……的深層複本」 |
  | `toSorted`、`toReversed`、`toSpliced`、`with` | 「產生新陣列」；對應的 `sort`、`reverse`、`splice` 為就地修改，依 SM-2.3 標註 |
  | `Number(s)`、`parseInt`、`new Date(s)`、`String(x)` | 寫明轉換前後的型別；無效輸入的結果依 SM-3.4 陳述 |
  | `function*`、`async function*` | 「依序產出 `T`」，不寫成一次回傳集合 |
  | `Iterator.from(...)`、`values()` 之後的 `map`、`filter`、`take`、`drop`、`flatMap` | 「取用時才逐項……」，輸出形態寫為迭代器並註明只能取用一次；以 `toArray`、`reduce`、`forEach`、`some`、`every`、`find` 或 `for...of` 取用時才執行 |

+ 範例 1 : 形態轉換。

  ```ts
  interface InvoiceDto {
    readonly no: string;
    readonly amount: string;
    readonly issued_at: string;
  }
  interface Invoice {
    readonly invoiceNo: string;
    readonly amount: number;
    readonly issuedAt: Date;
  }

  export function toInvoice(json: string): Invoice {
    const dto = JSON.parse(json) as InvoiceDto;
    return {
      invoiceNo: dto.no.trim(),
      amount: Number(dto.amount),
      issuedAt: new Date(dto.issued_at),
    };
  }
  ```

  摘要 :
  - 目的 : 將發票的 JSON 字串轉為內部的發票物件。
  - 輸入形態 : 呼叫端傳入的 JSON 字串，解析後視為 `InvoiceDto`，未驗證結構。
  - 轉換步驟 :
    1. 去除發票號碼前後的空白。
    2. 將金額由字串轉為 `number`。
    3. 將開立時間（`issued_at`）由字串轉為 `Date`。
  - 輸出形態 : `Invoice`。
  - 副作用 : 無（純粹運算）。
  - 失敗反應 :
    - 降級處理 : 無。
    - 重試或補償 : 無。
    - 向上拋出 : JSON 格式錯誤時拋出 `SyntaxError`；解析結果為 `null`，或發票號碼不是字串時拋出 `TypeError`。
  - 邊界行為 :
    - 金額無法解析時為 `NaN`，空字串為 0，皆不報錯（依據：`Number(dto.amount)`）。
    - 開立時間無法解析時得到無效的 `Date`，不報錯（依據：`new Date(dto.issued_at)`）。

+ 範例 2 : 延遲求值。

  ```ts
  interface Reading {
    readonly sensorId: string;
    readonly celsius: number | null;
  }

  export function firstOverheated(
    readings: Iterable<Reading>,
    limit: number,
  ): IteratorObject<string> {
    return Iterator.from(readings)
      .filter((r) => r.celsius !== null && r.celsius > limit)
      .map((r) => r.sensorId)
      .take(3);
  }
  ```

  摘要 :
  - 目的 : 依來源順序提供前三筆溫度超過上限的讀數所屬的感測器編號。
  - 資料形態 : `Iterable<Reading>` → 篩選溫度超過上限者並取前三筆 → 感測器編號的迭代器 `IteratorObject<string>`。
  - 〔副作用：未確認〕取用結果時會推進傳入的 `readings`；來源為陣列時不受影響，為產生器等一次性的迭代器時其進度會改變。實際來源由呼叫端決定，無法從此處確認。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上拋出：無顯式拋出，讀取來源時的失敗於取用結果時傳給取用端。
  - 邊界行為 :
    - 呼叫時不篩選，取用結果時才逐項執行，且結果只能取用一次（依據：迭代器輔助方法為延遲求值）。
    - 沒有溫度的讀數靜默略過（依據：`r.celsius !== null`）。
    - 同一感測器有多筆超溫讀數時，編號會重複出現（依據：未去除重複）。

### SM-2.2 狀態變遷顯性化（Explicit State Transition Extraction）

+ 強度 : 應
+ 要求 :
  - 以布林旗標、狀態欄位或計數欄位推進的業務生命週期，應還原為狀態轉移，並以狀態轉移表呈現（SM-2.2、SM-5.3）。
  - 每一則轉移應包含起始狀態、觸發條件與目標狀態；轉移伴隨動作時應一併標示。
  - 維持原狀態的分支應與發生轉移的分支一併列出；達到上限、逾時等終止條件應標示目標狀態。
  - 程式碼未定義狀態名稱時，應以旗標或欄位的組合描述，避免自行命名。
  - 單一旗標僅控制一次性分支時，不套用本條目。
+ 辨識與表述 :

  | 語法結構 | 摘要表述 |
  | --- | --- |
  | 可辨識聯合（Discriminated Union），如 `kind`、`status` 為字面值型別 | 以辨識欄位的字面值作為狀態名稱 |
  | 字串字面值聯合、`enum`、`as const` 物件 | 以成員名稱作為狀態名稱；數值 `enum` 寫成員名稱而非數字 |
  | 多個 `boolean` 或可為 `undefined` 的欄位 | 以欄位組合描述，如「`startedAt` 有值且 `endedAt` 為 `undefined`」 |
  | 回傳新狀態物件 `{ ...s, status: "x" }` | 列為轉移，並寫明由回傳值交付、未修改原物件 |
  | 直接賦值 `this.status = "x"`、`obj.status = "x"` | 列為轉移；修改傳入物件時依 SM-2.3 標註 |
  | `switch` 的 `default` 以 `never` 檢查窮盡性 | 寫明型別未涵蓋的值於執行期的結果 |

+ 範例 : 含待揭露的名實不符，函式名稱為「提醒」但未發出提醒。

  ```ts
  type Ticket =
    | { readonly kind: "open"; readonly reminders: number }
    | { readonly kind: "escalated"; readonly at: Date }
    | { readonly kind: "closed" };

  const MAX_REMINDERS = 2;

  export function remind(ticket: Ticket, now: Date): Ticket {
    switch (ticket.kind) {
      case "open":
        return ticket.reminders < MAX_REMINDERS
          ? { kind: "open", reminders: ticket.reminders + 1 }
          : { kind: "escalated", at: now };
      case "escalated":
      case "closed":
        return ticket;
    }
  }
  ```

  摘要 :
  - 目的 : 依提醒次數計算工單的下一個狀態，次數達上限時升級。
  - 資料形態 : `Ticket` 與目前時間 → 依狀態轉移 → `Ticket`；形態不變，狀態或提醒次數改變。
  - 狀態轉移 :

    | 起始狀態 | 觸發條件 | 目標狀態 | 伴隨動作 |
    | --- | --- | --- | --- |
    | `open` | 提醒次數小於 2 | `open`（維持） | 提醒次數加一 |
    | `open` | 提醒次數大於等於 2 | `escalated` | 記錄升級時間為傳入的 `now` |
    | `escalated` | 任何呼叫 | `escalated`（維持） | 無 |
    | `closed` | 任何呼叫 | `closed`（維持） | 無 |

  - 副作用 : 無（純粹運算）；新狀態由回傳值交付，未修改傳入的工單。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上拋出：無顯式拋出。
  - 邊界行為 : 執行期傳入型別以外的 `kind` 時回傳 `undefined`（依據：`switch` 無 `default`）。
  - 〔名實不符〕函式名稱 `remind` 意為提醒，實作只計算狀態，未發出任何提醒。

### SM-2.3 副作用與純粹性隔離（Side-Effect Isolation）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 摘要必須嚴格區分純粹的記憶體運算與外部狀態變更；未產生外部狀態變更的運算不得標註為副作用。
  - 所有外部狀態變更必須逐項獨立列出，並以 `〔副作用〕` 開頭，寫明變更的對象與方式；沒有時須寫明「副作用：無（純粹運算）」。
  - 函式名稱、註解或型別未反映的隱藏狀態修改，必須同樣標註，不得遺漏（SM-2.3、SM-5.1）。
  - 狀態轉移伴隨的外部狀態變更，必須於轉移描述之外依本條目標註（SM-2.2、SM-2.3）。
  - 副作用經由被呼叫的函式間接發生時必須標註；無法確認被呼叫函式是否產生副作用時，須以 `〔副作用：未確認〕` 標示並寫明原因，不得標示為純粹運算（SM-2.3、SM-5.4）。
  - 資料庫的寫入、更新或刪除必須標示交易邊界；程式碼中看不到交易時，須寫明「未見交易邊界」。
  - 指標、追蹤或日誌若經由網路或檔案送出，必須標註為副作用，並與業務副作用分開列出（SM-2.3、SM-4.3）。
  - 函式內部建立且未傳出的物件，其修改不得標註為副作用。
+ 辨識與表述 :

  | 類別 | 語法結構或標準函式庫用法 | 摘要表述 |
  | --- | --- | --- |
  | 傳入物件的就地修改 | 對參數屬性賦值、`delete`、`Object.assign(param, ...)`、`sort`、`reverse`、`splice`、`push`、`pop`、`shift`、`unshift`、`fill`、`copyWithin`，以及 `Map` / `Set` 的 `set`、`add`、`delete`、`clear` | 「〔副作用〕就地修改傳入的……」 |
  | 讀取時寫入 | `Map` / `WeakMap` 的 `getOrInsert`、`getOrInsertComputed` | 「〔副作用〕鍵不存在時寫入……」，不得只寫為查詢；容器為函式內部建立且未傳出者除外 |
  | 經共用參考的修改 | `filter`、`slice`、展開產生淺層複本後，修改其中的元素物件 | 「〔副作用〕修改與傳入資料共用的……」 |
  | 模組層級與全域狀態 | 模組頂層的 `let`、可變的 `const` 容器、`static` 欄位、`globalThis`、閉包外部的變數 | 「〔副作用〕更新模組層級的……」 |
  | 執行個體狀態 | 方法中對 `this` 欄位的賦值、`set` 存取子、會寫入狀態的 `get` 存取子 | 「〔副作用〕更新物件的……」 |
  | 網路 | `fetch`、`WebSocket.send`、`navigator.sendBeacon` | 「〔副作用〕呼叫外部 API……」，寫出方法與端點 |
  | 訊息傳遞 | `postMessage`、`BroadcastChannel`、`dispatchEvent` | 「〔副作用〕發布……」 |
  | 儲存 | `localStorage`、`sessionStorage`、`indexedDB`、`document.cookie`、執行環境的檔案 API | 「〔副作用〕寫入……」；IndexedDB 以 `transaction` 的範圍作為交易邊界 |
  | 排程與註冊 | `setTimeout`、`setInterval`、`addEventListener` | 「〔副作用〕排定……」「〔副作用〕註冊……」，寫明是否有對應的清除 |
  | 模組載入 | 頂層執行陳述式、`import "./x"`、動態 `import()` | 「〔副作用〕載入模組時……」；看不到來源時標示未確認 |
  | 延遲的模組執行 | `import defer * as ns from "./x"` | 「〔副作用〕首次存取 `ns` 的成員時執行該模組……」；看不到來源時標示未確認 |

  - `import type` 於編譯後移除，不會載入模組，不得列為模組載入的副作用；啟用 `verbatimModuleSyntax` 時，`import { type A } from "./x"` 仍會載入模組。
  - `readonly`、`ReadonlyArray`、`Readonly<T>` 只在編譯期限制，不得作為「不會被修改」的依據；`Object.freeze` 於執行期生效，但只限第一層，於模組中對凍結物件的屬性賦值會拋出 `TypeError`。
  - 傳入的回呼函式視為無法確認的被呼叫函式，除非其本體在摘要範圍內。
+ 範例 : 含待揭露的缺陷，函式名稱為「檢查」但實際保留座位。

  ```ts
  interface Seat {
    readonly no: string;
    holder: string | null;
  }
  const holdCounts = new Map<string, number>();

  export async function checkSeats(seats: readonly Seat[], userId: string): Promise<string[]> {
    const free = seats.filter((s) => s.holder === null);
    for (const seat of free) seat.holder = userId;
    holdCounts.set(userId, (holdCounts.get(userId) ?? 0) + free.length);
    const seatNos = free.map((s) => s.no);
    await fetch("/api/holds", {
      method: "POST",
      body: JSON.stringify({ userId, seatNos }),
    });
    return seatNos;
  }
  ```

  摘要 :
  - 目的 : 將清單中所有空位保留給指定使用者，並回傳保留的座位號碼。
  - 資料形態 : `readonly Seat[]` → 篩選無持有人的座位 → 座位號碼 `string[]`。
  - 流程 : 1. 找出空位（純粹運算）。2. 將空位登記給使用者。3. 累計使用者的保留數。4. 通知保留 API。5. 回傳座位號碼。
  - 外部狀態變更 :
    - 〔副作用〕就地修改傳入座位物件的持有人（`holder`）；`filter` 產生的新陣列與傳入清單共用座位物件。
    - 〔副作用〕更新模組層級的使用者保留數 `holdCounts`。
    - 〔副作用〕以 `POST` 呼叫外部 API `/api/holds`，沒有空位時仍會呼叫。
  - 失敗反應 :
    - 降級處理 : 無；未檢查 HTTP 回應狀態，API 回覆錯誤狀態碼時靜默忽略並照常回傳。
    - 重試或補償 : 無；API 呼叫失敗時，已登記的持有人與保留數不會還原。
    - 向上拋出 : `fetch` 的失敗（如網路錯誤的 `TypeError`）未被攔截，直接傳給呼叫端。
  - 〔名實不符〕函式名稱 `checkSeats` 意為檢查，實作會保留座位並呼叫外部 API；參數的 `readonly` 只限制陣列本身，未限制座位物件。

## 控制流與邊界條件

### SM-3.1 守衛條件與主路徑分離（Guard Clauses vs. Happy Path Separation）

+ 強度 : 應
+ 要求 :
  - 摘要應先歸納早返回與前置驗證為「拒絕執行的條件」，再集中描述主流程。
  - 每一條拒絕執行的條件應寫出觸發條件與結果：返回值、拋出的異常或直接結束。
  - 以外層條件包覆主流程時，應將條件反轉為拒絕執行的條件；不應依巢狀層次逐層轉述。
  - 主流程應依執行順序以業務步驟陳述，不應再夾帶已歸納的前置驗證。
  - 主流程中依業務狀態分派的分支不應歸為拒絕執行的條件；沒有前置驗證時直接描述主流程。
+ 辨識與表述 :

  | 語法結構 | 摘要表述 |
  | --- | --- |
  | `if (!x) return;`、`if (x == null) return undefined;` | 「……不存在時直接結束」或「回傳 `undefined`」；`== null` 同時涵蓋 `null` 與 `undefined` |
  | `if (!x)`（`x` 為 `string` 或 `number`） | 寫出空字串、0 與 `NaN` 同樣被拒絕 |
  | `asserts x is T` 函式、`x ?? fail()` | 列為拒絕執行的條件，結果取自該函式拋出的異常；看不到本體時依 SM-5.4 標註 |
  | `if (x) { 主流程 }`、`x && 主流程()` | 反轉為「……不成立時不執行」 |
  | `switch` 對可辨識聯合的分派 | 屬於主流程 |
  | 迴圈內的 `continue` | 「略過……的項目」，屬於逐項的拒絕條件 |

  - 編譯期已排除的情形（如參數型別不含 `undefined`）不列為拒絕執行的條件，除非程式碼於執行期檢查。
+ 範例 : 含待揭露的缺陷，點數不足時不報錯，且名稱「兌換」未反映點數未寫回。

  ```ts
  interface Member {
    readonly active: boolean;
    readonly points: number;
  }

  export function redeem(member: Member | undefined, cost: number): number {
    if (member) {
      if (!member.active) throw new Error("inactive member");
      if (member.points >= cost) {
        return member.points - cost;
      }
      return member.points;
    }
    throw new Error("member not found");
  }
  ```

  摘要 :
  - 目的 : 計算會員兌換後的剩餘點數。
  - 拒絕執行的條件 :
    - 會員不存在 : 拋出 `Error`（`member not found`）。
    - 會員未啟用 : 拋出 `Error`（`inactive member`）。
    - 點數不足 : 回傳原點數，不報錯。
  - 主流程 : 由會員點數扣除兌換所需點數，回傳剩餘點數。
  - 副作用 : 無（純粹運算）。
  - 失敗反應 : 降級處理：點數不足時以原點數作為回傳值；重試或補償：無；向上拋出：上述兩種 `Error`。
  - 邊界行為 : 呼叫端無法由回傳值區分「點數不足」與「所需點數為 0」（依據：兩者皆回傳 `member.points` 的值）。
  - 隱含假設 : 所需點數不為負；為負時回傳值大於原點數（依據：未檢查 `cost`）。
  - 〔名實不符〕函式名稱 `redeem` 意為兌換，實作只回傳計算結果，未更新會員點數。

### SM-3.2 布林邏輯正規化與業務規則還原（Boolean Predicate De-Morgan & Simplification）

+ 強度 : 應
+ 要求 :
  - 摘要應將複雜、多重否定或位元運算的條件式還原為正面的業務規則，不應逐字轉述運算子。
  - 應先依運算子優先順序釐清結合關係，再以德摩根定律展開否定，最後轉寫為正面敘述。
  - 還原後的敘述應與原條件式等價，不應省略或合併任何條件。
  - 條件式已是單一、正面的判斷時，依原意直述。
  - 旗標或常數的意義無法確認時，依 SM-5.4 處理。
+ 辨識與表述 :

  | 語法結構 | 解讀 |
  | --- | --- |
  | `&&`、`\|\|` 混用 | `&&` 先結合；`??` 與兩者混用時語法強制加括號，依括號解讀 |
  | `!(a >= b)` | 與 `a < b` 不完全等價：任一方為 `NaN` 時前者為真，還原時寫出 `NaN` 的歸屬 |
  | `a?.b === x` | 「`a` 存在且其 `b` 為 `x`」；`a?.b !== x` 則包含 `a` 不存在的情形 |
  | `!!x`、`if (x)` | 依 `x` 的型別寫出成立的意義，如「有品項」；0、`NaN`、`""`、`0n`、`null`、`undefined`、`false` 不成立 |
  | `flags & MASK`、`flags & ~MASK`、`flags \|= MASK` | 「具備……狀態」「移除……狀態」「加上……狀態」；位元運算以 32 位元整數進行 |
  | `arr.some(p)`、`!arr.some(p)`、`arr.every(p)` | 「任一……」「沒有任何……」「全部……」；空陣列時 `every` 為真、`some` 為假 |
  | `["a", "b"].includes(x)` | 「`x` 為……之一」 |

+ 範例 :

  ```ts
  const DocFlag = { Locked: 1 << 0, Archived: 1 << 1 } as const;

  interface Doc {
    readonly flags: number;
    readonly ownerId: string;
  }
  interface User {
    readonly id: string;
    readonly role: "admin" | "member";
  }

  export function canEdit(doc: Doc, user: User | null): boolean {
    return !(
      user === null ||
      (doc.flags & (DocFlag.Locked | DocFlag.Archived)) !== 0 ||
      (user.role !== "admin" && user.id !== doc.ownerId)
    );
  }
  ```

  摘要 :
  - 目的 : 判斷使用者能否編輯文件。
  - 規則 : 使用者存在、文件既未鎖定也未封存，且使用者為管理員或文件擁有者時，才可編輯。

    | 使用者 | 文件狀態 | 身分 | 可編輯 |
    | --- | --- | --- | --- |
    | 不存在 | 任意 | 不適用 | 否 |
    | 存在 | 已鎖定或已封存 | 任意 | 否 |
    | 存在 | 未鎖定且未封存 | 管理員或擁有者 | 是 |
    | 存在 | 未鎖定且未封存 | 非管理員且非擁有者 | 否 |

  - 副作用 : 無（純粹運算）。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上拋出：無顯式拋出。

+ 反例 : 「不是『使用者為 `null`，或旗標與遮罩的交集不為 0，或角色不是 admin 且編號不等於擁有者』時回傳真。」——逐字轉述運算子。

### SM-3.3 異常路徑與容錯語意解讀（Exception & Fallback Semantics）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 摘要不得僅說明正常情況，必須同時寫出失敗時的反應，包含以拋出、`Promise` 拒絕（Rejection）與回傳值表示的失敗。
  - 摘要必須逐一回答下列三項；不存在該類處理時須寫「無」，不得省略：
    - 降級處理 : 被攔截的錯誤類型，以及採用的預設值或替代行為；攔截後未處理即繼續者，須寫明為靜默忽略。
    - 重試或補償 : 觸發條件；程式碼有定義時，須寫出次數、間隔，以及補償或回滾的範圍。
    - 向上拋出 : 異常類型，包含未被攔截而向上傳遞者，以及守衛條件拋出者（SM-3.1、SM-3.3）。
  - 不得以「處理錯誤」「做例外處理」等籠統字眼帶過。
  - 摘要範圍外的失敗處理不得臆測。
+ 辨識與表述 :

  | 語法結構 | 摘要表述 |
  | --- | --- |
  | `catch (e)` 未以 `instanceof` 或欄位縮窄 | 「攔截所有錯誤」；`catch` 無法依型別分流，`strict` 啟用時 `e` 的型別為 `unknown`，須依本體的判斷寫出各類型的去向 |
  | `catch {}`、`.catch(() => {})` | 「靜默忽略所有錯誤」 |
  | `.catch(() => v)`、`catch { return v; }` | 「任何錯誤皆降級為 `v`」 |
  | `throw new Error(m, { cause: e })` | 「包裝為……後向上拋出，並保留原始錯誤」；沒有 `cause` 時寫明原始錯誤未保留 |
  | `finally` | 寫出成功與失敗皆會執行的動作；`finally` 內有 `return` 或 `throw` 時，須寫明原結果或原錯誤被取代 |
  | `using` / `await using` 的釋放動作拋出錯誤 | 本體成功時，釋放的錯誤向上拋出；本體也失敗時，拋出 `SuppressedError`，其 `error` 為釋放的錯誤，`suppressed` 為本體的錯誤 |
  | `try { return p; }`（`p` 為 `Promise`，未 `await`） | `p` 的拒絕不會被該 `catch` 攔截，須列為向上傳遞 |
  | 未 `await`、未回傳且未接 `.catch` 的 `Promise`，含 `void p` 與 `forEach(async ...)` | 「失敗不會傳回呼叫端，成為未處理的拒絕」 |
  | `Promise.try(f)` | `f` 同步拋出的錯誤也轉為拒絕，與非同步失敗循同一去向 |
  | `Promise.all` | 「任一失敗即整體失敗；其餘作業不會被取消」 |
  | `Promise.allSettled` | 「個別失敗不中斷」，並寫出 `rejected` 結果的去向 |
  | `Promise.any` / `Promise.race` | 「採用最先成功者，全部失敗時拋出 `AggregateError`」／「採用最先完成者，不論成敗」 |
  | `AbortSignal.timeout(ms)`、`AbortController` | 寫出逾時或取消的條件，以及觸發後的去向 |
  | 回傳 `null`、`undefined`、`NaN`、`-1` 或 `{ ok: false, error }` | 視為以回傳值表示的失敗，寫出代表失敗的值 |
  | `fetch` 的回應 | HTTP 錯誤狀態碼不會造成拒絕；未檢查 `ok` 或 `status` 時，須寫明錯誤狀態被忽略 |

  - TypeScript 的函式簽章不宣告會拋出的異常，須由本體的 `throw`、未攔截的呼叫與標準函式庫的行為（如 `JSON.parse` 拋出 `SyntaxError`）推導；看不到本體的呼叫，須寫明其異常類型未確認。
+ 範例 :

  ```ts
  const DEFAULT_LIMIT = 100;

  export async function loadLimit(url: string): Promise<number> {
    let lastError: unknown;
    for (let attempt = 1; attempt <= 2; attempt++) {
      try {
        const res = await fetch(url, { signal: AbortSignal.timeout(1000) });
        if (res.status === 404) return DEFAULT_LIMIT;
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        return Number(await res.text());
      } catch (e) {
        if (!(e instanceof DOMException && e.name === "TimeoutError")) throw e;
        lastError = e;
      }
    }
    throw new Error("limit unavailable", { cause: lastError });
  }
  ```

  摘要 :
  - 目的 : 由指定網址取得上限值。
  - 主流程 : 1. 請求網址，每次限時 1 秒。2. 將回應文字轉為 `number` 後回傳。
  - 〔副作用〕以 `GET` 呼叫外部 API（`url`）。
  - 失敗反應 :
    - 降級處理 : 回應狀態為 404 時採用預設上限 100。
    - 重試或補償 : 逾時觸發重試，連同首次最多請求兩次，無間隔；補償：無。
    - 向上拋出 :
      - 404 以外的錯誤狀態碼 : 拋出 `Error`（`HTTP <狀態碼>`），不重試。
      - 逾時以外的請求失敗（如網路錯誤） : 原錯誤直接向上拋出，不重試。
      - 兩次皆逾時 : 拋出 `Error`（`limit unavailable`），以 `cause` 保留最後一次的逾時錯誤。
  - 邊界行為 : 回應內容不是數值時回傳 `NaN`，空內容回傳 0，皆不報錯（依據：`Number(await res.text())`）。

### SM-3.4 隱含假設與邊界行為識別（Implicit Assumptions & Edge Cases）

+ 強度 : 應
+ 要求 :
  - 摘要應列出程式碼未檢查但依賴的前提為「隱含假設」，並將以不報錯的方式改變結果者列為「邊界行為」。
  - 每一項應註明所依據的程式碼細節；找不到依據的推測不應列入（SM-3.4、SM-5.1）。
  - 已由守衛條件拒絕的情形依 SM-3.1 歸納，不應重複列為隱含假設。
  - 應優先檢視輸入的順序或結構、空值、數值的截斷與精度、時間與時區。
+ 辨識與表述 :

  | 面向 | 語法結構或標準函式庫用法 | 應檢視的行為 |
  | --- | --- | --- |
  | 型別斷言 | `as T`、`x!`、`any`、`@ts-ignore` | 編譯期略過檢查，執行期不驗證；列為「假設……」 |
  | 索引存取 | `arr[i]`、`record[key]` | 不存在時為 `undefined`，不報錯；`noUncheckedIndexedAccess` 不包含於 `strict`，須另行啟用，未啟用時型別不會顯示 |
  | 空值 | `?.`、`??`、`\|\|`、參數預設值 | `??` 只取代 `null` 與 `undefined`；`\|\|` 另取代 0、`""`、`NaN`、`false`；參數預設值只對 `undefined` 生效 |
  | 排序 | `sort()` / `toSorted()` 未傳比較函式 | 依字串順序比較，數值 10 排在 9 之前 |
  | 空集合 | `reduce` 無初始值、`Math.max(...[])` | 前者拋出 `TypeError`；後者為 `-Infinity` |
  | 除法與捨去 | `/`、`Math.trunc`、`Math.floor`、`x \| 0`、`bigint` 的 `/` | `number` 除以 0 為 `Infinity` 或 `NaN`，不報錯；`Math.floor` 向負無限大捨去；`x \| 0` 另截為 32 位元；`bigint` 相除捨去小數，除以 `0n` 拋出 `RangeError` |
  | 精度 | `number` 的小數運算、大於 `Number.MAX_SAFE_INTEGER` 的整數 | 浮點誤差與整數失真 |
  | 字串轉數值 | `Number("")`、`parseInt("12px", 10)` | 前者為 0；後者為 12，忽略後段 |
  | 時間 | `new Date("2024-01-01")`、`new Date("2024-01-01T00:00:00")`、`getMonth()`、`getDate()` | 僅日期的字串以 UTC 解析，含時間而無時區者以本地時區解析；`getMonth()` 由 0 起算；`get*` 為本地時區，`getUTC*` 為 UTC |
  | 時間（`Temporal`） | `Temporal.PlainDate`、`PlainDateTime`、`Instant`、`ZonedDateTime` | `Plain*` 不含時區，列為「假設時區由他處決定」；`month` 由 1 起算；無法解析的字串拋出 `RangeError`，與 `Date` 不同；`add({ months: 1 })` 超過月底時預設調整為該月最後一日，不報錯 |
  | 延遲求值 | 迭代器輔助方法、`function*` | 未取用時回呼不執行；再次取用已用盡的迭代器得到空結果，不報錯 |
  | 序列化 | `JSON.stringify` | 物件中的 `undefined` 與函式屬性被捨去，`Date` 轉為字串，`bigint` 拋出 `TypeError` |
  | 交錯執行 | `await` 前讀取、`await` 後依舊值寫入 | 等待期間其他呼叫可能已改變狀態；列為「假設期間無其他修改」 |

+ 範例 : 含待揭露的缺陷，包含就地排序與時區不一致。

  ```ts
  export function medianDayOfMonth(isoDates: string[]): number {
    isoDates.sort();
    const middle = isoDates[Math.trunc(isoDates.length / 2)];
    return new Date(middle ?? "").getDate();
  }
  ```

  摘要 :
  - 目的 : 取得日期清單排序後居中的日期，回傳其為當月第幾日。
  - 資料形態 : 日期字串 `string[]` → 排序並取居中者 → 轉為 `Date` → 當月日數 `number`。
  - 〔副作用〕就地排序傳入的日期陣列。
  - 失敗反應 : 降級處理：清單為空時以無效日期計算，回傳 `NaN`；重試或補償：無；向上拋出：無顯式拋出。
  - 隱含假設 : 所有字串採相同的 ISO 8601 格式與時區標示，使字串順序等於時間順序（依據：`sort()` 未傳比較函式）。
  - 邊界行為 :
    - 數量為偶數時取居中兩者中較晚的一個，不取平均（依據：`Math.trunc(isoDates.length / 2)`）。
    - 字串無法解析時回傳 `NaN`，不報錯（依據：未檢查 `Date` 是否有效）。
    - 僅含日期的字串以 UTC 解析，`getDate()` 則取本地時區，於 UTC 以西的時區會得到前一日（依據：`new Date(...)` 與 `getDate()`）。

## 模式與慣用法

### SM-4.1 設計模式反向識別（Reverse Design Pattern Mapping）

+ 強度 : 應
+ 要求 :
  - 識別出設計模式時，應以模式名稱摘要結構，並列中文名稱與英文原名，其後接該結構在此處承擔的用途。
  - 模式的識別應依據程式碼呈現的結構；僅憑類別、檔案或函式命名的推定，依 SM-5.1 處理。
  - 不應逐一展開每個實作的呼叫細節；各實作的副作用與失敗反應仍必須依 SM-2.3 與 SM-3.3 標註。
  - 未識別出設計模式時，不應附會模式名稱。
+ 辨識與表述 : 模式名稱採用設計模式應用原理知識的術語。

  | 結構 | 模式名稱 |
  | --- | --- |
  | 子類別覆寫回傳產品介面的方法，由父類別的操作呼叫該方法 | 工廠方法模式（Factory Method Pattern） |
  | 一個介面宣告多個建立方法，各實作產生同一家族的產品 | 抽象工廠模式（Abstract Factory Pattern） |
  | 回傳 `this` 的設定方法鏈，最後以 `build()` 產生物件 | 建造者模式（Builder Pattern） |
  | `private constructor` 加上 `static` 欄位與存取方法 | 單例模式（Singleton Pattern） |
  | 類別實作目標介面，內部持有介面不同的物件並轉譯呼叫 | 轉接器模式（Adapter Pattern） |
  | 類別或高階函式接收與回傳相同介面，轉送前後增添行為 | 裝飾者模式（Decorator Pattern） |
  | 一個類別或函式協調多個子系統物件，提供單一入口 | 外觀模式（Facade Pattern） |
  | 相同介面的替身控制存取，或以 `new Proxy(target, handler)` 攔截存取 | 代理模式（Proxy Pattern） |
  | 以介面、函式型別或 `Record<K, 函式>` 表示可互換的演算法，執行期選用 | 策略模式（Strategy Pattern） |
  | 物件持有狀態物件並委派行為，依轉移規則於內部替換 | 狀態模式（State Pattern） |
  | 以 `Set` 或陣列保存回呼，狀態改變時逐一呼叫；`EventTarget` 的註冊與派送 | 觀察者模式（Observer Pattern） |
  | 將請求封裝為含 `execute` 的物件或閉包，供排隊、記錄或撤銷 | 命令模式（Command Pattern） |
  | `abstract class` 的具體方法依固定順序呼叫 `abstract` 方法 | 模板方法模式（Template Method Pattern） |

  - `@decorator` 語法是在類別定義時套用的函式，不等同裝飾者模式；取代方法並轉送原方法、增添行為時，才以裝飾者模式稱之，否則描述其實際作用。
  - `new Proxy` 只是手段；處理器僅增添行為而不控制存取時，依實際目的描述。
  - `switch` 或 `if` 直接計算各分支結果時不是策略模式，依 SM-5.3 以決策表呈現。
  - 以單一函式依參數分支建立產品，或以靜態方法取代建構子時，不稱為工廠方法模式，分別以「簡單工廠」「靜態工廠方法（Static Factory Method）」稱之。
  - 模組層級的 `export const` 物件不具私有建構子與存取點，描述為「模組共用的單一執行個體」。
+ 範例 :

  ```ts
  interface Carrier {
    fee(weightKg: number): number;
  }

  const carriers = {
    standard: { fee: (w) => 60 + w * 5 },
    express: { fee: (w) => 120 + w * 12 },
  } satisfies Record<string, Carrier>;

  export function shippingFee(method: keyof typeof carriers, weightKg: number): number {
    return carriers[method].fee(weightKg);
  }
  ```

  摘要 :
  - 目的 : 採用策略模式（Strategy Pattern）依配送方式選擇運費計算方式，可用的方式為 `standard` 與 `express`；兩者皆為固定基本費加上按重量（公斤）計費。
  - 副作用 : 無（純粹運算）。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上拋出：執行期傳入未定義的配送方式時拋出 `TypeError`。
  - 隱含假設 : 重量不為負（依據：未檢查 `weightKg`）。
  - 〔未確認〕基本費與每公斤費率為程式碼中的固定數字，其幣別與來源無法從此處確認。

### SM-4.2 語言慣用法與並發原語抽象（Language Idioms & Concurrency Primitives）

+ 強度 : 應
+ 要求 :
  - 同步與資源管理語法應解讀為所達成的工程目的，指出受保障的對象與所保障的性質，不應僅複述操作步驟。
  - 應保留原語名稱作為手段；所防止的後果能從程式碼判斷時，應一併寫出。
  - 上下文無法支撐的目的不應寫入。
+ 辨識與表述 : TypeScript 沒有內建的 `Mutex` 型別、`Channel` 型別與 `try-with-resources` 陳述式，由下列機制達成相同目的。

  | 目的 | 語法結構或標準函式庫用法 | 摘要表述 |
  | --- | --- | --- |
  | 互斥 | `Promise` 鏈（`tail = tail.then(...)`）、`navigator.locks.request` | 「以……使……依序執行，防止……交錯」 |
  | 原子操作 | `Atomics.compareExchange`、`Atomics.add` 搭配 `SharedArrayBuffer` | 「以原子操作確保多個執行緒更新……的一致性」 |
  | 等待與喚醒 | `Atomics.wait` / `Atomics.notify` | 「使執行緒等待……成立」；`Atomics.waitAsync` 以 `Promise` 等待，不阻塞執行緒 |
  | 等待外部事件 | `Promise.withResolvers()` | 「等待……發生後才繼續」，寫出完成與拒絕各由何處觸發 |
  | 通道傳遞 | `MessageChannel`、`Worker` 的 `postMessage`、`ReadableStream`、`async function*` | 「以……將……由……傳遞至……」；使用轉移清單時寫明所有權移轉 |
  | 資源釋放 | `using` / `await using`、`Symbol.dispose` / `Symbol.asyncDispose`、`DisposableStack`、`try...finally` | 「確保離開範圍時釋放……，不論成功或失敗」；多個 `using` 依宣告的相反順序釋放 |
  | 合併重複請求 | 將進行中的 `Promise` 存入 `Map` | 「合併同時發生的相同請求，避免重複……」 |
  | 限制並行數 | 固定數量的非同步工作迴圈、分批 `Promise.all` | 「將同時執行的……限制為 N 個」 |
  | 取消 | `AbortController` / `AbortSignal` | 「使……可由呼叫端取消」 |

  - 同一執行緒內，兩個 `await` 之間的同步程式碼不會被其他工作交錯；`Promise` 鏈保障的是跨越 `await` 的區段，不應描述為多執行緒互斥。
  - `Promise.all` 表示同時等待，不表示平行運算。
+ 範例 1 : 互斥。

  ```ts
  let tail: Promise<void> = Promise.resolve();
  let quota = 10;

  export function consume(units: number, approve: () => Promise<void>): Promise<boolean> {
    const run = tail.then(async () => {
      if (quota < units) return false;
      await approve();
      quota -= units;
      return true;
    });
    tail = run.then(
      () => undefined,
      () => undefined,
    );
    return run;
  }
  ```

  摘要 :
  - 目的 : 經核准後扣用配額；透過 `Promise` 鏈使每次「檢查、核准、扣用」依呼叫順序完整執行，防止等待核准期間其他呼叫依舊的配額通過檢查而超用。
  - 拒絕執行的條件 : 剩餘配額不足時回傳 `false`，不要求核准。
  - 主流程 : 1. 等待先前的呼叫結束。2. 要求核准。3. 扣用配額並回傳 `true`。
  - 外部狀態變更 :
    - 〔副作用〕扣減模組層級的配額 `quota`。
    - 〔副作用〕更新模組層級的等待鏈 `tail`。
    - 〔副作用：未確認〕`approve` 由呼叫端提供，是否變更外部狀態無法從此處確認。
  - 失敗反應 :
    - 降級處理 : 等待鏈靜默忽略前一次呼叫的失敗，使後續呼叫照常執行。
    - 重試或補償 : 無；核准失敗時尚未扣用，無須還原。
    - 向上拋出 : `approve` 的失敗傳給該次呼叫的呼叫端。
  - 隱含假設 :
    - `approve` 必定會完成；未完成時，後續呼叫皆持續等待（依據：未設定逾時）。
    - 扣用量不為負；為負時配額增加（依據：未檢查 `units`）。

+ 範例 2 : 資源釋放。

  ```ts
  class Heartbeat implements Disposable {
    readonly #timer: ReturnType<typeof setInterval>;

    constructor(beat: () => void) {
      this.#timer = setInterval(beat, 1000);
    }

    [Symbol.dispose](): void {
      clearInterval(this.#timer);
    }
  }

  export async function withHeartbeat<T>(beat: () => void, work: () => Promise<T>): Promise<T> {
    using _heartbeat = new Heartbeat(beat);
    return await work();
  }
  ```

  摘要 :
  - 目的 : 於工作執行期間每秒觸發一次心跳；以 `using` 確保工作結束時停止計時器，不論成功或失敗，防止計時器殘留。
  - 主流程 : 1. 啟動每秒一次的心跳。2. 執行工作並等待完成。3. 停止心跳，交付工作的結果。
  - 外部狀態變更 :
    - 〔副作用〕排定每 1000 毫秒執行的計時器，離開函式時清除。
    - 〔副作用：未確認〕`beat` 與 `work` 由呼叫端提供，是否變更外部狀態無法從此處確認。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上拋出：`work` 的失敗於計時器清除後傳給呼叫端；`beat` 於計時器回呼中執行，其錯誤不經由本函式傳回。

### SM-4.3 橫切關注點過濾（Cross-Cutting Concerns Filtering）

+ 強度 : 應
+ 要求 :
  - 日誌、指標與追蹤等非業務性基礎設施程式碼，應與核心業務規則分開陳述，不應穿插於主流程。
  - 摘要對象本身即為基礎設施時，這些程式碼即是主線，不套用本條目。
  - 同步與資源管理語法不屬於本條目區隔的對象，應依 SM-4.2 解讀（SM-4.2、SM-4.3）。
  - 經由網路或檔案送出者，分開陳述時仍必須依 SM-2.3 標註。
+ 辨識與表述 :

  | 語法結構 | 摘要表述 |
  | --- | --- |
  | `console.*`、注入的 logger 呼叫 | 需要提及時列於「基礎設施」，寫出記錄的事件 |
  | `performance.now()`、`performance.mark` / `measure`、`navigator.sendBeacon` | 列於「基礎設施」，寫出量測的對象 |
  | `@decorator` 或高階函式包裝的日誌、計時 | 列於「基礎設施」，寫明套用於哪些方法；裝飾器改變回傳值、重試或拒絕執行時屬於行為，列入主流程或失敗反應 |
  | `catch (e) { log(e); throw e; }` | 日誌列於「基礎設施」；錯誤列為向上拋出 |
  | `catch (e) { log(e); }` | 日誌列於「基礎設施」；錯誤列為記錄後忽略 |

+ 範例 :

  ```ts
  interface Booking {
    readonly id: string;
    readonly status: "reserved" | "used" | "cancelled";
  }

  export async function cancelBooking(
    booking: Booking,
    save: (booking: Booking) => Promise<void>,
  ): Promise<Booking> {
    const startedAt = performance.now();
    console.info("cancel start", booking.id);
    if (booking.status === "used") throw new Error("booking already used");
    const cancelled: Booking = { ...booking, status: "cancelled" };
    await save(cancelled);
    navigator.sendBeacon("/metrics", String(performance.now() - startedAt));
    return cancelled;
  }
  ```

  摘要 :
  - 目的 : 取消預約並儲存。
  - 拒絕執行的條件 : 預約已使用時拋出 `Error`（`booking already used`）。
  - 主流程 : 1. 建立狀態為已取消的預約複本。2. 交由 `save` 儲存。3. 回傳該複本；傳入的預約未被修改。
  - 狀態轉移 :

    | 起始狀態 | 觸發條件 | 目標狀態 |
    | --- | --- | --- |
    | `reserved` | 取消且儲存成功 | `cancelled` |
    | `cancelled` | 再次取消 | `cancelled`（維持），仍會再次儲存 |
    | `used` | 取消 | `used`（維持），拋出錯誤 |

  - 〔副作用：未確認〕`save` 由呼叫端提供，依名稱推測為寫入儲存體；寫入對象與交易邊界無法從此處確認。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上拋出：預約已使用的 `Error`，以及 `save` 的失敗。
  - 基礎設施（與業務規則無關） :
    - 開始時於主控台記錄預約編號。
    - 〔副作用〕儲存成功後，將執行耗時送至 `/metrics`；拒絕執行或儲存失敗時不送出，送出結果未檢查。

## 忠實度與表達

### SM-5.1 嚴格忠於實作（Code Grounding / No Hallucination）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 摘要必須 100% 基於程式碼的實際行為。
  - 不得僅憑函式名稱、註解或檔案命名推測功能，也不得據以認定設計模式（SM-4.1、SM-5.1）；名稱與註解只能作為理解意圖的線索。
  - 名稱、註解或型別標註與實際行為不符時，必須描述實際行為，並以 `〔名實不符〕` 明確指出矛盾的雙方。
  - 可由程式碼確認的行為不得以推測標註取代。
+ 辨識與表述 :

  | 對照來源 | 須核對的實作 |
  | --- | --- |
  | `get*`、`is*`、`check*`、`find*` 等查詢命名，以及 `get` 存取子 | 是否賦值、寫入或呼叫外部 API |
  | JSDoc 的說明、`@returns`、`@throws`、`@deprecated` | 本體的回傳值與 `throw`；`@throws` 不受編譯器檢查 |
  | 型別述詞 `x is T`、`asserts x is T` | 本體實際檢查的欄位；編譯器不驗證檢查是否足以支持 `T` |
  | 回傳型別標註 | 經 `as`、`any` 或 `!` 得到的值是否確實符合該型別 |
  | `readonly`、`private` | 只在編譯期限制；`#field` 於執行期同樣私有 |
  | `async` 或 `*Async` 命名 | 是否於回傳前 `await` 所有作業 |
  | `.d.ts` 或 `declare` 宣告 | 只有型別、沒有實作，不能作為行為的依據；依 SM-5.4 標註 |

+ 範例 : 含待揭露的缺陷，名稱與註解皆未反映狀態修改。

  ```ts
  interface Session {
    readonly userId: string;
    expiresAt: number;
  }

  /** 檢查工作階段是否有效，不修改任何狀態。 */
  export function isSessionValid(session: Session, now: number = Date.now()): boolean {
    const valid = session.expiresAt > now;
    if (valid) session.expiresAt = now + 30 * 60 * 1000;
    return valid;
  }
  ```

  摘要 :
  - 目的 : 判斷工作階段是否尚未到期，尚未到期時將期限延長為目前時間起 30 分鐘。
  - 流程 : 1. 比較到期時間與目前時間。2. 尚未到期時延長期限。3. 回傳延長前的判斷結果。
  - 〔副作用〕尚未到期時，就地修改傳入工作階段的到期時間（`expiresAt`）。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上拋出：無顯式拋出。
  - 邊界行為 : 到期時間等於目前時間時視為已到期（依據：以 `>` 比較）。
  - 〔名實不符〕註解稱不修改任何狀態，函式名稱僅反映檢查；實作會延長到期時間。

### SM-5.2 通用語言對齊（Ubiquitous Language Alignment）

+ 強度 : 應
+ 要求 :
  - 摘要應將變數、型別、欄位與資料表名稱映射為領域通用的業務術語，優先使用業務術語敘述。
  - 業務術語應與 SA-3.3「通用語言」的領域術語一致；不一致時以 SA-3.3 為準。
  - 避免堆砌未經解釋的縮寫或欄位代碼；為可追溯而於術語後附註原始識別名稱，不視為堆砌。
  - 無法確認對應術語時，應保留原名稱並依 SM-5.4 標註，不應自行杜撰。
+ 辨識與表述 :

  | 語法結構 | 映射依據與表述 |
  | --- | --- |
  | `interface` / `type` 的名稱與 JSDoc | 術語的主要線索；JSDoc 與用法矛盾時依 SM-5.1 |
  | 字串字面值聯合、`enum` 成員 | 譯為業務狀態，如 `"paid"` 寫「已付款」；狀態轉移表可保留原值 |
  | `snake_case` 或縮寫欄位（外部資料的對應型別） | 寫「業務術語（`原名稱`）」，首次出現時附註 |
  | 轉換函式中 `{ creditLimit: row.cr_lmt }` 的對應 | 以目的端名稱作為縮寫的解釋依據 |
  | 標記型別（Branded Type），如 `string & { readonly __brand: "OrderId" }` | 以標記名稱稱呼，如「訂單編號」 |
  | 泛型參數 `T`、`K`、`V` | 寫其角色，如「項目」「鍵」，不直接以字母敘述 |

+ 範例 :

  ```ts
  /** 客戶信用資料；cr_lmt 為信用額度，os_bal 為未償餘額。 */
  interface CustRow {
    readonly cust_id: string;
    readonly cr_lmt: number;
    readonly os_bal: number;
  }

  export const availCr = (r: CustRow): number => Math.max(0, r.cr_lmt - r.os_bal);
  ```

  摘要 :
  - 目的 : 計算客戶的可用信用額度（`availCr`），為信用額度（`cr_lmt`）減去未償餘額（`os_bal`），最低為 0。
  - 副作用 : 無（純粹運算）。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上拋出：無顯式拋出。
  - 邊界行為 : 未償餘額超過信用額度時回傳 0，超出的金額不會呈現（依據：`Math.max(0, ...)`）。

+ 反例 : 「以 `cr_lmt` 減 `os_bal` 後與 0 取大值。」——堆砌未經解釋的欄位代碼。

### SM-5.3 多模態邏輯呈現（Structured Representation）

+ 強度 : 應
+ 要求 :
  - 摘要應依邏輯特性選擇表達形式，避免將多分支、多狀態或跨元件的邏輯擠成一段純文字。
  - 線性流程的編號步驟見 SM-1.3，生命週期的狀態轉移表見 SM-2.2。
  - 多條件組合規則應使用決策表；跨元件互動應使用循序描述。
  - 同一段邏輯具備多種特性時，應依各部分分別選用；僅含單一行為且無分支時，以敘述句表達。
+ 辨識與表述 :

  | 語法結構 | 表達形式 |
  | --- | --- |
  | 巢狀三元運算子、`if...else` 組合、`switch (true)` | 決策表，每列一種條件組合；依程式碼的判斷順序解讀，寫出互斥後的條件 |
  | `Record<K, V>` 或 `as const` 物件的查表 | 決策表，每列一個鍵；寫出查無鍵時的結果 |
  | `switch` 有意貫穿的 `case` | 合併為同一列 |
  | `await` 依序呼叫多個注入的元件 | 循序描述：「1. 甲 → 乙：……」，寫出參與元件與傳遞的內容 |
  | `Promise.all` 中的跨元件呼叫 | 循序描述中列為同一步，註明同時進行 |
  | 事件監聽器與 `postMessage` 往返 | 循序描述，寫明觸發事件而非程式碼位置 |

+ 範例 1 : 決策表。

  ```ts
  export function discountRate(
    tier: "basic" | "gold",
    amount: number,
    firstOrder: boolean,
  ): number {
    if (tier === "gold") return amount >= 1000 ? 0.2 : 0.1;
    return firstOrder ? 0.05 : 0;
  }
  ```

  摘要 :
  - 目的 : 依會員等級、訂單金額與是否首購決定折扣率。

    | 會員等級 | 訂單金額 | 首購 | 折扣率 |
    | --- | --- | --- | --- |
    | `gold` | 大於等於 1000 | 不影響 | 20% |
    | `gold` | 其他 | 不影響 | 10% |
    | `basic` | 不影響 | 是 | 5% |
    | `basic` | 不影響 | 否 | 0% |

  - 副作用 : 無（純粹運算）。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上拋出：無顯式拋出。
  - 邊界行為 : 金額為 `NaN` 時，`gold` 採用 10%（依據：與 `NaN` 比較的結果為假）。

+ 範例 2 : 循序描述。

  ```ts
  interface Inventory {
    hold(sku: string): Promise<string>;
    release(holdId: string): Promise<void>;
  }
  interface Payment {
    charge(amount: number): Promise<void>;
  }

  export async function purchase(
    inventory: Inventory,
    payment: Payment,
    sku: string,
    amount: number,
  ): Promise<string> {
    const holdId = await inventory.hold(sku);
    try {
      await payment.charge(amount);
    } catch (e) {
      await inventory.release(holdId);
      throw e;
    }
    return holdId;
  }
  ```

  摘要 :
  - 目的 : 先保留庫存再收款，收款失敗時釋放保留。
  - 互動順序 :
    1. 購買流程 → 庫存：以商品編號（`sku`）要求保留，取得保留編號。
    2. 購買流程 → 付款：要求收取金額。
    3. 收款成功 : 購買流程 → 呼叫端：回傳保留編號。
    4. 收款失敗 : 購買流程 → 庫存：以保留編號要求釋放，再將收款錯誤傳給呼叫端。
  - 〔副作用：未確認〕`hold`、`release` 與 `charge` 只有介面宣告，依名稱推測會變更庫存與付款狀態；實際變更與交易邊界無法從此處確認。
  - 失敗反應 :
    - 降級處理 : 無。
    - 重試或補償 : 重試：無；任何收款錯誤皆觸發補償，範圍為本次的庫存保留。
    - 向上拋出 : 保留失敗時直接向上拋出，不收款；收款失敗時於釋放完成後拋出原錯誤；釋放也失敗時改為拋出釋放的錯誤，原收款錯誤不保留。

### SM-5.4 不確定性顯性標註（Explicit Ambiguity Flagging）

+ 強度 : 應
+ 要求 :
  - 行為無法從當前上下文完全確認時，摘要應以 `〔未確認〕` 標註推測邊界，區分已確認與推測的行為，並指出無法確認的原因。
  - 避免對無法驗證的外部行為給予武斷的保證。
  - 魔術數字、旗標或常數的意義無法確認時，應如實寫出數值或原名稱並註明意義未明，不應臆測業務名稱（SM-3.2、SM-5.4）。
  - 涉及副作用者改以 SM-2.3 的 `〔副作用：未確認〕` 標示。
+ 辨識與表述 :

  | 語法結構 | 摘要表述 |
  | --- | --- |
  | 只有 `declare`、`.d.ts` 或 `import type` 的對象 | 寫出傳入的參數與對回傳值的處理，標註「無實作可確認」 |
  | 第三方套件的呼叫 | 同上；型別宣告只代表宣稱的形態 |
  | 計算鍵 `obj[name]()`、`Reflect.get` / `apply`、`new Proxy` | 寫出鍵的來源；可能的對象有限時列出，否則標註「呼叫對象於執行期決定」 |
  | 動態 `import(path)`、`eval`、`new Function` | 標註「執行的程式碼於執行期決定」 |
  | `any` 與 `as unknown as T` | 標註「實際型別未確認」 |
  | 未命名的數字或字串字面值 | 寫出原值並標註意義未明；可由運算式確認者（如 `30 * 60 * 1000` 用於毫秒時間）直接寫出意義 |
  | 全域擴充（`declare global`）、環境變數 | 標註「值由執行環境提供」 |

+ 範例 :

  ```ts
  declare const sdk: {
    charge(token: string, amount: number): Promise<{ code: number }>;
  };

  export async function pay(token: string, amount: number): Promise<boolean> {
    const { code } = await sdk.charge(token, amount);
    return code === 7;
  }
  ```

  摘要 :
  - 目的 : 以付款權杖與金額呼叫 SDK 的 `charge`，並回傳結果代碼是否為 7。
  - 流程 : 1. 將權杖與金額傳入 `charge` 並等待回應。2. 結果代碼為 7 時回傳 `true`，其他代碼回傳 `false`。
  - 〔副作用：未確認〕依名稱推測 `charge` 會向外部服務收款；`sdk` 只有型別宣告，無實作可確認。
  - 失敗反應 : 降級處理：代碼不是 7 時回傳 `false`，代碼本身不保留；重試或補償：無；向上拋出：`charge` 的失敗未被攔截，直接傳給呼叫端，異常類型未確認。
  - 〔未確認〕代碼 7 的意義未明；依函式名稱 `pay` 推測代表付款成功，程式碼中沒有可供確認的定義。

+ 反例 : 「透過 SDK 完成收款，成功時回傳 `true`。」——將推測陳述為已確認的行為，且未揭露數值 7。

## 強度標示

| 強度 | 標示方式 | 要求的情態用語 |
| --- | --- | --- |
| 必須 | 條目標題加註（NON-NEGOTIABLE） | 必須、須、只能、不得、嚴禁、絕不 |
| 應 | 條目標題未標示 | 應、不應、優先、避免 |

+ 必須的條目為 SM-2.3、SM-3.3、SM-5.1；其餘條目為應。
+ 強度為應的條目中出現「必須」「不得」者，為引用必須條目的要求，強度依所列編號中較高者。
+ 要求牴觸時以強度較高者為準。

## 治理

+ 效力 : 本指南為上列憲章於 TypeScript 6 的展開；規約另有規範時以規約為準，本指南未規範的事項依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目，規約只能維持或加嚴，不得放寬或覆寫。
+ 修訂程序 : 憲章或設計模式應用原理知識修訂時，重新生成本指南；條目須對應至憲章的條目編號，不於本指南自行新增原則。TypeScript 版本變更時，檢視各條目的辨識對象與範例。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 條目發生不可兼容或重新定義的變更。
  - 次要版本 : 新增條目或章節，或大幅擴展具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 審查摘要時，逐條核對適用的條目；至少確認外部狀態變更皆已標註（SM-2.3）、失敗反應的三項皆已回答（SM-3.3），以及名實不符皆已揭露（SM-5.1）。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄 SM-1.1～SM-5.4 共 17 個條目。
  - 1.1.0 : 方向由 TypeScript 5.2 改為 TypeScript 6，條目與強度不變。新增範例的編譯前提；增列迭代器輔助方法、`Set` 集合運算、分組、`getOrInsert`、`import defer`、`Promise.try`、`Promise.withResolvers`、`Temporal` 與 `SuppressedError` 的辨識對象；補充 `strict` 預設啟用對前置條件與 `catch` 的影響、具執行期程式碼的 TypeScript 語法、推斷的型別述詞，以及簡單工廠與靜態工廠方法的稱呼；SM-2.1 新增延遲求值的範例，SM-1.3 與 SM-4.2 的範例摘要補列邊界行為與隱含假設。

**Version**: 1.1.0 | **Ratified**: 2026-12-22 | **Last Amended**: 2026-12-23
