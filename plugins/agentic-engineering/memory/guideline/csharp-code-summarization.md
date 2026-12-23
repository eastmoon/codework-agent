# C# 程式摘要指南

+ 依據 : 抽象層級提升原理憲章, 資料流、狀態變遷與副作用追蹤原理憲章, 控制流簡化與邊界條件捕捉原理憲章, 設計模式與程式慣用法還原原理憲章, 結構化表達與事實忠實度原理憲章, 設計模式應用原理知識

## 抽象層級

### SM-1.1 從「How（語法操作）」轉向「What & Why（業務意圖）」

+ 強度 : 應
+ 要求 :
  - 摘要應以業務意圖陳述程式碼所做的事，避免描述宣告、遍歷、條件判斷與寫入容器等機械動作。
  - 意圖應由實際行為推導；名稱與註解的使用限制見 SM-5.1。
+ C# 辨識與表述 :

| 語法或標準函式庫 | 摘要的表述 |
| --- | --- |
| `foreach` 搭配 `if` 與 `Add`；LINQ 的 `Where`、`Select` | 篩選出符合某業務條件的項目、轉換為某種資料，不寫「遍歷」「加入清單」 |
| `Dictionary<,>`、`ToDictionary`、`ToLookup`、`HashSet<>` | 建立依某鍵的查詢索引、排除重複；寫出鍵的業務意義 |
| `GroupBy`、`Aggregate`、`Sum`、`CountBy` | 依某維度彙總出某數值 |
| `switch` 運算式、屬性模式、列舉比較 | 寫出列舉成員所代表的領域狀態，不寫比較動作 |
| 擴充成員（`extension` 區塊）、運算子多載 | 依其實作內容陳述意圖，不因呼叫外觀像屬性或算術而略過 |

+ 理由 : 逐行翻譯語法不提供程式碼本身之外的理解。
+ 適用邊界 : 不禁止提及具體型別；型別的選用屬於設計決策時，依 SM-1.2 的演算法與實作細節層說明選用目的。

**範例**

```csharp
enum OrderStatus { Pending, Paid }
record Order(int Id, OrderStatus Status);

static Dictionary<int, Order> IndexPaidOrders(IReadOnlyList<Order> orders)
{
    var index = new Dictionary<int, Order>();
    foreach (var order in orders)
    {
        if (order.Status == OrderStatus.Paid)
        {
            index[order.Id] = order;
        }
    }
    return index;
}
```

摘要：

+ 用途 : 從訂單清單（`IReadOnlyList<Order>`）篩選出「已付款」的訂單，並依訂單編號建立快速查詢索引（`Dictionary<int, Order>`）。純粹運算。
+ 邊界行為 : 訂單編號重複時，以較後出現的已付款訂單為準，不報錯（依據：以索引子寫入 `index[order.Id]`）。
+ 隱含假設 : 清單與其中的訂單皆不為 `null`（依據：未檢查即存取）。
+ 失敗反應 :
  - 攔截並降級 : 無。
  - 重試或補償 : 無。
  - 向上拋出 : 清單或其中的訂單為 `null` 時拋出 `NullReferenceException`。

反例：「宣告空的 `Dictionary`，以 `foreach` 走訪 `orders`，若 `Status` 等於 `Paid` 則寫入。」

### SM-1.2 分層金字塔摘要（Hierarchical Pyramidal Summarization）

+ 強度 : 應
+ 要求 :
  - 摘要應依閱讀者需求決定展開到哪一層，並由外而內逐層展開，避免略過外層直接陳述內層。
  - 各層應限於陳述該層的內容，避免將內層細節混入外層。
+ C# 辨識與表述 :

| 層次 | 辨識來源 | 摘要的表述 |
| --- | --- | --- |
| 系統／模組層 | 命名空間、型別的可見性（`public`、`internal`、`file`）、建構子或主要建構子（Primary Constructor）的參數 | 模組的角色、核心職責與外部相依 |
| 介面／公開契約層 | 公開成員的簽章、可空註記（`?`）、`required` 與 `init` 成員、泛型約束、回傳的 `Task<T>`／`IAsyncEnumerable<T>`、開頭的引數檢查 | 輸入、輸出、前置條件與後置條件 |
| 執行流程層 | 方法本體的階段、`switch` 分支、`await` 的先後 | 關鍵階段、決策分支與狀態轉換 |
| 演算法與實作細節層 | `Span<T>`、`stackalloc`、`ArrayPool<T>`、`FrozenDictionary<,>`、`ValueTask<T>`、`[MethodImpl]`、`unsafe` | 特殊結構或最佳化的選用目的，以及變通寫法 |

  - 可空註記只在編譯期產生警告，不在執行期檢查；契約層應寫為「標示為不可為 null」，不寫成「保證不為 null」。
  - `partial` 型別、成員、建構子或事件的另一部分未提供時，契約層應註明只依已提供的部分撰寫。
+ 理由 : 先掌握角色與對外承諾，才能判斷內層細節服務於何種目的。
+ 適用邊界 : 不要求每份摘要涵蓋四層；演算法與實作細節層不作為逐行描述的位置。

**範例**

```csharp
interface IPermissionChecker { Task<bool> CanChargeAsync(int operatorId, CancellationToken ct); }
interface IBillStore { Task SaveAsync(Bill bill, CancellationToken ct); }
interface IBillEvents { Task PublishBilledAsync(int orderId, CancellationToken ct); }

record OrderLine(decimal UnitPrice, int Quantity);
record Order(int Id, IReadOnlyList<OrderLine> Lines);
record Bill(int OrderId, decimal Subtotal, decimal Tax);

sealed class BillingService(IPermissionChecker permissions, IBillStore bills, IBillEvents events)
{
    private const decimal TaxRate = 0.05m;

    public async Task<Bill> ChargeAsync(Order order, int operatorId, CancellationToken ct)
    {
        ArgumentNullException.ThrowIfNull(order);
        if (order.Lines.Count == 0)
            throw new ArgumentException("訂單沒有品項。", nameof(order));
        if (!await permissions.CanChargeAsync(operatorId, ct))
            throw new UnauthorizedAccessException();

        var subtotal = order.Lines.Sum(line => line.UnitPrice * line.Quantity);
        var bill = new Bill(order.Id, subtotal, subtotal * TaxRate);

        await bills.SaveAsync(bill, ct);
        await events.PublishBilledAsync(bill.OrderId, ct);
        return bill;
    }
}
```

摘要：

+ 系統／模組層 : `BillingService` 負責將訂單轉為計費結果，相依於權限檢查、計費結果儲存與計費事件三個介面。
+ 介面／公開契約層 : 輸入訂單（`Order`）、操作者編號與取消權杖，非同步回傳計費結果（`Bill`，含小計與稅額）。
  - 拒絕執行的條件 : 訂單為 `null` 時拋出 `ArgumentNullException`；訂單無品項時拋出 `ArgumentException`；權限檢查未通過時拋出 `UnauthorizedAccessException`。
+ 執行流程層 :
  1. 加總各品項的單價乘以數量，得出小計，並以稅率 0.05 計算稅額（純粹運算）。
  2. 〔副作用未確認〕將計費結果交給 `IBillStore.SaveAsync`；介面的實作未提供。
  3. 〔副作用未確認〕將訂單編號交給 `IBillEvents.PublishBilledAsync`；介面的實作未提供。
  4. 回傳計費結果。
+ 未確認事項 : 〔副作用未確認〕`IPermissionChecker.CanChargeAsync` 的實作未提供；取消權杖只轉交給三個相依，取消是否生效取決於其實作。
+ 隱含假設 : 品項清單與各品項不為 `null`；單價與數量不為負（依據：皆未檢查）。
+ 失敗反應 :
  - 攔截並降級 : 無。
  - 重試或補償 : 無；步驟 3 失敗時，步驟 2 的呼叫已完成，本方法不撤回。
  - 向上拋出 : 上列三種拒絕執行的例外；品項清單或品項為 `null` 時的 `NullReferenceException`；金額超出 `decimal` 範圍時的 `OverflowException`；三個相依所拋出的例外。

反例：摘要開頭即說明「以 `Sum` 搭配 Lambda 計算小計」，未交代服務的角色與契約。

### SM-1.3 語意分塊（Semantic Chunking）

+ 強度 : 應
+ 要求 :
  - 摘要應依高內聚原則將連續的程式碼切分為具備獨立子目標的區塊，以區塊為單位歸納，避免逐行對應。
  - 區塊名稱應陳述該區塊的子目標。
+ C# 辨識與表述 :
  - LINQ 方法鏈依子目標歸為一個區塊，不逐一對應每個運算子；一條方法鏈含多個子目標時（如先合併再排名）才拆分。
  - 區域函式與 Lambda 併入使用它的區塊；單獨承擔子目標時自成一塊。
  - `#region`、空白行與註解只作為切分的線索，切分依據仍為子目標的內聚程度。
  - `using`、`try` 與 `lock` 的大括號範圍是語法邊界，不等同語意區塊的邊界。
+ 理由 : 逐行對應使摘要與程式碼行綁定，成為逐行語法翻譯。
+ 適用邊界 : 程式碼僅具單一子目標時，整段視為一個區塊。

**範例**

```csharp
record CartLine(string Sku, decimal UnitPrice, int Quantity);
record Cart(IReadOnlyList<CartLine> Lines);

static string BuildReceipt(Cart cart)
{
    ArgumentNullException.ThrowIfNull(cart);

    var merged = cart.Lines
        .GroupBy(line => line.Sku)
        .Select(g => new CartLine(g.Key, g.First().UnitPrice, g.Sum(line => line.Quantity)))
        .ToList();

    var subtotal = merged.Sum(line => line.UnitPrice * line.Quantity);
    var shipping = subtotal >= 1000m ? 0m : 80m;

    return $"{merged.Count} 項商品，小計 {subtotal}，運費 {shipping}";
}
```

摘要：

+ 用途 : 將購物車（`Cart`）轉為一行收據文字（`string`）。純粹運算。
+ 拒絕執行的條件 : 購物車為 `null` 時拋出 `ArgumentNullException`。
+ 主流程 :
  1. 合併同貨號品項 : 每個貨號合併為一項，數量加總。
  2. 計算金額 : 加總小計；小計達 1000 時運費為 0，否則為 80。
  3. 組成收據文字 : 列出合併後的項數、小計與運費。
+ 邊界行為 :
  - 同貨號的單價不同時，採用最先出現的單價（依據：`g.First().UnitPrice`）。
  - 購物車沒有品項時不拒絕，輸出 0 項、小計 0、運費 80（依據：未檢查品項數）。
  - 金額的文字格式隨執行環境的目前文化特性改變（依據：字串插值未指定文化特性）。
+ 失敗反應 :
  - 攔截並降級 : 無。
  - 重試或補償 : 無。
  - 向上拋出 : 上列 `ArgumentNullException`；品項清單為 `null` 時同樣由 `GroupBy` 拋出 `ArgumentNullException`；品項為 `null` 時拋出 `NullReferenceException`；數量或金額加總溢位時拋出 `OverflowException`。

反例：「第 1 行檢查 `null`；第 2 行呼叫 `GroupBy`；第 3 行呼叫 `Select`；第 4 行呼叫 `ToList`。」

## 資料流與副作用

### SM-2.1 輸入－轉換－輸出映射（IPO, Input-Process-Output Mapping）

+ 強度 : 應
+ 要求 :
  - 摘要應依序標示核心資料結構的輸入形態、轉換步驟與輸出形態，並以具體型別名稱指稱，避免以「資料」「結果」帶過。
  - 輸入應標示來源與結構；轉換步驟應依執行順序排列；輸出形態未改變時，應寫明形態不變並說明內容的變化。
  - 應優先追蹤核心資料結構，避免羅列計數器、迴圈索引等輔助變數。
+ C# 辨識與表述 :

| 語法或標準函式庫 | 摘要的表述 |
| --- | --- |
| `record` 的 `with` 運算式 | 產生新的複本並改變所列屬性，原物件不變；複本為淺層複製，參考型別的成員仍為共用 |
| `out` 參數、元組、`Deconstruct` | 皆列為輸出形態，不只寫回傳值 |
| `struct` 以值傳遞 | 函式取得複本，對複本的修改不影響呼叫端；`ref` 傳遞時依 SM-2.3 處理 |
| 回傳 `IEnumerable<T>`、`IQueryable<T>`、`IAsyncEnumerable<T>` 的查詢或 `yield return` | 輸出為延遲執行的序列，實際運算於列舉時發生，每次列舉重新執行 |
| `ToList`、`ToArray`、`ToDictionary`、集合運算式 `[.. source]` | 立即執行，輸出為當下內容的具體集合 |
| `JsonSerializer.Deserialize<T>`、`Parse`、明確轉換 | 寫出轉換前後的型別 |

+ 理由 : 標示形態演變，讀者才能判斷函式的職責與介面。
+ 適用邊界 : 適用於以資料轉換為職責的方法；僅委派而未改變形態時，簡述委派對象即可，其副作用仍依 SM-2.3 標註。

**範例**

```csharp
record InvoiceDto(string? Code, string? Amount);
record Invoice(string Code, decimal Net, decimal Tax);

static Invoice ToInvoice(InvoiceDto dto)
{
    var code = dto.Code?.Trim().ToUpperInvariant() ?? "";
    var net = decimal.Parse(dto.Amount ?? "0", CultureInfo.InvariantCulture);
    return new Invoice(code, net, Math.Round(net * 0.05m, 2));
}
```

摘要：

+ 用途 : 將文字形式的發票資料轉為具備數值金額的發票。純粹運算。
+ 輸入 : 參數傳入的 `InvoiceDto`，代碼與金額皆為可空字串。
+ 轉換 :
  1. 正規化代碼 : 去除前後空白並轉為大寫。
  2. 解析金額 : 以不隨地區改變的格式將文字轉為 `decimal` 淨額。
  3. 計算稅額 : 淨額乘以 0.05，取至小數 2 位。
+ 輸出 : 新的 `Invoice`，含代碼、淨額與稅額。
+ 邊界行為 :
  - 代碼為 `null` 時改用空字串，金額為 `null` 時改用 0，皆不報錯（依據：兩處 `??`）。
  - 稅額恰為中間值時捨入至偶數（依據：`Math.Round` 未指定捨入模式）。
+ 隱含假設 : `dto` 不為 `null`（依據：未檢查即存取）。
+ 失敗反應 :
  - 攔截並降級 : 不攔截例外；`null` 代碼與 `null` 金額依上列邊界行為採用預設值。
  - 重試或補償 : 無。
  - 向上拋出 : 金額文字格式不符時拋出 `FormatException`，超出範圍時拋出 `OverflowException`；`dto` 為 `null` 時拋出 `NullReferenceException`。

反例：「處理輸入資料並回傳結果。」

### SM-2.2 狀態變遷顯性化（Explicit State Transition Extraction）

+ 強度 : 應
+ 要求 :
  - 以多個布林旗標或欄位更新推進業務生命週期時，摘要應還原為狀態轉移描述，每則包含起始狀態、觸發條件與目標狀態，伴隨動作一併標示。
  - 條件成立時維持原狀態的情形應一併列出；達到上限、逾時等終止條件應標示目標狀態。
  - 避免逐行複述旗標與欄位的賦值。
  - 呈現形式見 SM-5.3；狀態沒有名稱時的處理見 SM-5.4；伴隨的外部狀態變更依 SM-2.3 標註。
+ C# 辨識與表述 :
  - `bool` 欄位的組合、`enum` 欄位、`private set` 屬性與計數欄位：以公開方法為觸發條件，讀取方法開頭的條件得出起始狀態，讀取賦值得出目標狀態。
  - 以元組模式撰寫的 `(state, trigger) switch`：每個分支即一則轉移；捨棄模式 `_` 的分支應寫明是維持原狀態或拋出例外。
  - `state = state with { ... }`：以新的不可變狀態取代舊狀態，視為轉移。
  - 可空欄位（如 `DateTime? ShippedAt`）以是否為 `null` 表示階段時，視為狀態的一部分。
  - `async` 方法由編譯器產生的狀態機不是業務生命週期，不列為狀態轉移。
+ 理由 : 分散的旗標更新使生命週期隱含於細節中；還原後才能檢視完整路徑與終止條件。
+ 適用邊界 : 單一旗標僅控制一次性分支時不適用。

**範例**

```csharp
sealed class Shipment
{
    private bool isPacked, isShipped, isReturned;
    private int failedDeliveries;

    public event EventHandler? Returned;

    public void MarkPacked()
    {
        if (!isShipped) isPacked = true;
    }

    public void Dispatch()
    {
        if (!isPacked || isShipped) throw new InvalidOperationException();
        isShipped = true;
    }

    public void ReportDeliveryFailure()
    {
        if (!isShipped || isReturned) return;
        if (++failedDeliveries < 3) return;
        isReturned = true;
        Returned?.Invoke(this, EventArgs.Empty);
    }
}
```

摘要：

+ 用途 : 管理一筆貨件從包裝、出貨到退回的生命週期。

| 起始狀態 | 觸發條件 | 目標狀態 | 伴隨動作 |
| --- | --- | --- | --- |
| 未包裝 | `MarkPacked` | 已包裝、未出貨 | 無 |
| 已包裝（不論是否已出貨） | `MarkPacked` | 維持原狀態 | 無 |
| 已包裝、未出貨 | `Dispatch` | 已出貨 | 無 |
| 未包裝，或已出貨 | `Dispatch` | 維持原狀態 | 拋出 `InvalidOperationException` |
| 已出貨、未退回 | 第 1、2 次回報配送失敗 | 維持原狀態 | 累計失敗次數 |
| 已出貨、未退回 | 第 3 次回報配送失敗 | 已退回 | 累計失敗次數，並引發 `Returned` 事件 |
| 未出貨，或已退回 | 回報配送失敗 | 維持原狀態 | 無，靜默忽略且不累計 |

+ 〔副作用〕就地修改貨件物件的狀態旗標與配送失敗次數。
+ 〔副作用未確認〕`Returned` 事件會執行所有訂閱者，訂閱者的行為無法從本段程式碼確認；沒有訂閱者時不執行任何動作。
+ 隱含假設 : 同一貨件不會被多個執行緒同時操作（依據：旗標與計數的更新沒有同步措施）。
+ 失敗反應 :
  - 攔截並降級 : 無。
  - 重試或補償 : 無。
  - 向上拋出 : 上表的 `InvalidOperationException`；訂閱者拋出的例外，此時貨件已處於已退回狀態。

反例：「將 `failedDeliveries` 加一，若不小於 3 則把 `isReturned` 設為 `true` 並引發事件。」

### SM-2.3 副作用與純粹性隔離（Side-Effect Isolation）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 摘要必須嚴格區分純粹的記憶體運算與副作用，並以下列標記顯著標註所有外部狀態變更，不得遺漏，不得混入一般步驟而不加區辨。
    - `〔副作用〕` : 可由程式碼確認的外部狀態變更，須寫出變更的對象。
    - `〔副作用未確認〕` : 無法確認被呼叫的程式碼是否產生副作用，須寫出原因；不得標示為純粹運算。
  - 未產生外部狀態變更的運算不得標註 `〔副作用〕`。
  - 資料庫的寫入、更新或刪除須標示交易邊界；沒有明確交易時須寫明。
  - 副作用經由被呼叫的方法間接發生時，同樣必須標註。
  - 〔SM-2.3、SM-5.1〕隱藏的狀態修改必須寫入摘要並標註，包含名稱或註解未提及者。
  - 〔SM-2.3、SM-5.4〕被呼叫方法的實作未提供時，須依 `〔副作用未確認〕` 標註，不得依方法名稱斷定。
+ C# 辨識與表述 :

| 類別 | 須辨識的語法或標準函式庫 |
| --- | --- |
| 資料庫 | `DbCommand.ExecuteNonQueryAsync` 等執行方法；交易邊界為 `BeginTransactionAsync` 至 `CommitAsync`／`RollbackAsync`，或 `TransactionScope` 至 `Complete` |
| 外部呼叫與 I/O | `HttpClient`、`Socket`、`File`、`Stream`、`Process.Start`、`Console` |
| 全域狀態與快取 | `static` 欄位與屬性的寫入、`AsyncLocal<T>`、`[ThreadStatic]`、`Environment.SetEnvironmentVariable`、存於靜態或共用欄位的 `Dictionary<,>`、`ConcurrentDictionary<,>` |
| 傳入物件的就地修改 | 傳入 `class` 執行個體的屬性寫入；`List<T>.Sort`、`Add`、`Array.Sort`、`Array.Reverse`；`ref` 與 `out` 參數；經由 `Span<T>` 寫入，包含陣列隱含轉換為 `Span<T>` 後的寫入 |
| 目前物件的狀態 | 對 `this` 欄位或屬性的寫入，視同傳入參考物件的就地修改 |
| 隱藏於語法之後的修改 | 屬性的 `get`／`set` 本體（含 `field` 關鍵字與 `field ??= ...`）、索引子、擴充成員、自訂的複合指派運算子（如 `operator +=`）、`Dispose` |
| 間接執行 | 引發事件、呼叫委派、呼叫介面或 `virtual` 成員、`Task.Run` 或未等待的 `Task` |

  - `order?.Total = Compute();`（Null 條件指派）：左側為 `null` 時不寫入，右側也不求值；兩者皆須寫明。
  - 延遲序列的 Lambda 或 `yield return` 本體含有副作用時，須寫明於列舉時發生，且重複列舉會重複發生。
  - `[Conditional]` 方法與 `#if` 區段只在對應的編譯符號定義時存在，須寫明條件。
+ 理由 : 遺漏標註時，讀者會將有副作用的方法誤判為可安全重複呼叫或任意調整順序。
+ 適用邊界 :
  - 方法內建立且未傳出的物件，其修改屬於純粹運算。
  - 不因副作用的規模或發生頻率而豁免。

**範例**（程式碼含待揭露的缺陷：名稱為 `GetTotalAsync`，實際會修改訂單、資料庫與快取）

```csharp
sealed class OrderLine { public decimal UnitPrice { get; set; } public int Quantity { get; set; } }
record Order(int Id, List<OrderLine> Lines);

static class OrderTotals
{
    private static readonly ConcurrentDictionary<int, decimal> TotalCache = new();

    public static async Task<decimal> GetTotalAsync(DbConnection connection, Order order)
    {
        foreach (var line in order.Lines)
            line.UnitPrice = Math.Round(line.UnitPrice, 2);

        var total = order.Lines.Sum(line => line.UnitPrice * line.Quantity);

        await using var transaction = await connection.BeginTransactionAsync();
        await using var command = connection.CreateCommand();
        command.Transaction = transaction;
        command.CommandText = "UPDATE orders SET total = @total WHERE id = @id";
        AddParameter(command, "@total", total);
        AddParameter(command, "@id", order.Id);
        await command.ExecuteNonQueryAsync();
        await transaction.CommitAsync();

        TotalCache[order.Id] = total;
        return total;
    }

    private static void AddParameter(DbCommand command, string name, object value)
    {
        var parameter = command.CreateParameter();
        parameter.ParameterName = name;
        parameter.Value = value;
        command.Parameters.Add(parameter);
    }
}
```

摘要：

+ 用途 : 將訂單各品項的單價取至小數 2 位，計算訂單總額，並將總額存入資料庫與快取後回傳。
+ 〔名實不符〕`GetTotalAsync` 的名稱僅反映取得總額，未反映下列三項修改。
+ 主流程 :
  1. 〔副作用〕就地修改傳入訂單中各品項的單價，取至小數 2 位。
  2. 加總單價乘以數量，得出總額（純粹運算）。
  3. 〔副作用〕於單一交易內更新 `orders` 資料表中該訂單的總額；交易自更新前開始，更新後提交。
  4. 〔副作用〕交易提交後，將總額寫入程序層級的靜態快取，以訂單編號為鍵。
  5. 回傳總額（`decimal`）。
+ 邊界行為 :
  - 單價恰為中間值時捨入至偶數（依據：`Math.Round` 未指定捨入模式）。
  - 資料表中沒有該訂單時不報錯，仍寫入快取（依據：未檢查受影響的資料列數）。
+ 隱含假設 : 連線已開啟；訂單、品項清單與各品項不為 `null`（依據：皆未檢查）。
+ 失敗反應 :
  - 攔截並降級 : 無。
  - 重試或補償 : 無重試；提交前失敗時不執行提交，交易物件隨 `await using` 釋放，未提交的變更是否回滾取決於資料庫提供者，無法從本段程式碼確認。步驟 1 對單價的修改不還原。
  - 向上拋出 : 資料庫操作拋出的例外；總額溢位時的 `OverflowException`；連線、訂單、品項清單或品項為 `null` 時的 `NullReferenceException`。

反例：「計算並取得訂單總額。」——遺漏三項副作用與交易邊界。

## 控制流與邊界條件

### SM-3.1 守衛條件與主路徑分離（Guard Clauses vs. Happy Path Separation）

+ 強度 : 應
+ 要求 :
  - 摘要應先將早返回與前置驗證歸納為「拒絕執行的條件」，每條寫出觸發條件與結果，再集中依執行順序描述主流程。
  - 以外層條件包覆主流程時，應將外層條件反轉為拒絕執行的條件。
  - 不應依巢狀層次逐層轉述，主流程不應再夾帶已歸納的驗證。
+ C# 辨識與表述 :
  - 引數檢查方法 : `ArgumentNullException.ThrowIfNull`、`ArgumentException.ThrowIfNullOrWhiteSpace`、`ArgumentOutOfRangeException.ThrowIfNegativeOrZero`、`ObjectDisposedException.ThrowIf`；應寫出觸發條件與拋出的例外類型。
  - `?? throw new ...`、`if (x is not { } value) return`、`TryParse` 失敗後的 `return`，以及 `switch` 開頭以 `throw` 或固定值結束的分支，皆為守衛條件。
  - `cancellationToken.ThrowIfCancellationRequested()` 位於開頭時列為拒絕執行的條件，結果為 `OperationCanceledException`。
  - 檢查的生效時機 : 含 `yield return` 的方法於首次列舉時才執行守衛條件；`async Task` 方法的守衛例外存於回傳的 `Task`，於等待時才拋出。兩者應寫明時機。
  - `Debug.Assert` 只在定義 `DEBUG` 時存在，不列為拒絕執行的條件，依 SM-3.4 列為假設。
+ 理由 : 使「何時不執行」與「執行時做什麼」可分別閱讀。
+ 適用邊界 : 依業務狀態分派的分支屬於主流程；沒有前置驗證時不另列拒絕執行的條件。

**範例**（程式碼含待揭露的缺陷：名稱為 `Refund`，實際只計算金額）

```csharp
record Payment(decimal Amount, decimal Refunded, bool IsSettled);

static decimal Refund(Payment? payment, decimal amount)
{
    if (payment is not null)
    {
        if (payment.IsSettled && amount > 0m)
        {
            var refundable = payment.Amount - payment.Refunded;
            return Math.Min(amount, refundable);
        }
        throw new InvalidOperationException("付款尚未結清或金額無效。");
    }
    return 0m;
}
```

摘要：

+ 用途 : 計算一筆付款本次可退的金額（`decimal`）。純粹運算。
+ 〔名實不符〕名稱 `Refund` 表示執行退款，實作只計算金額，不更新付款的已退金額。
+ 拒絕執行的條件 :
  - 付款為 `null` 時回傳 0。
  - 付款尚未結清，或要求的金額不大於 0 時，拋出 `InvalidOperationException`。
+ 主流程 : 以付款金額減去已退金額得出可退餘額，回傳要求金額與可退餘額中較小者。
+ 隱含假設 : 已退金額不超過付款金額；超過時回傳負數（依據：未檢查可退餘額）。
+ 失敗反應 :
  - 攔截並降級 : 不攔截例外；付款為 `null` 時以 0 代替，不報錯。
  - 重試或補償 : 無。
  - 向上拋出 : 上列 `InvalidOperationException`；金額相減超出 `decimal` 範圍時的 `OverflowException`。

反例：「若付款存在，再檢查是否結清且金額大於 0；若是，計算餘額並回傳較小者，否則拋出例外；若付款不存在則回傳 0。」

### SM-3.2 布林邏輯正規化與業務規則還原（Boolean Predicate De-Morgan & Simplification）

+ 強度 : 應
+ 要求 :
  - 摘要應先依運算子優先順序釐清結合關係，再以德摩根定律展開否定，最後轉寫為正面的業務規則；不應逐字轉述運算子。
  - 位元運算條件應還原為旗標所代表的業務狀態；意義無法確認時依 SM-5.4 處理。
  - 還原後的敘述應與原條件等價，不應省略或合併任何條件。
+ C# 辨識與表述 :

| 語法 | 還原時的等價要點 |
| --- | --- |
| `&&`、`\|\|` | `&&` 先於 `\|\|` 結合，兩者皆為短路求值；右側含副作用時，應寫明只在何種條件下執行 |
| 模式組合子 `not`、`and`、`or` | 優先順序為 `not`、`and`、`or`；`x is not A or B` 等於「不是 A，或是 B」，`x is not (A or B)` 才是「既非 A 也非 B」 |
| 可空數值的比較 | 任一側為 `null` 時，`<`、`<=`、`>`、`>=` 皆為 `false`；`!(x > 70)` 應還原為「未設定，或不大於 70」。`double.NaN` 同理 |
| `bool?` 的比較（`== true`、`!= true`、`?? false`） | 應寫明 `null` 歸入哪一側 |
| `(flags & mask) != 0` | 具備遮罩中任一旗標 |
| `(flags & mask) == mask`、`flags.HasFlag(mask)` | 具備遮罩中所有旗標 |
| 屬性模式 `x is { Count: > 0 }` | 含「`x` 不為 `null`」的條件，不可省略 |

+ 理由 : 逐字轉述保留閱讀障礙，也容易誤讀結合關係。
+ 適用邊界 : 適用於分支、守衛、過濾（如 `Where`、`catch ... when`）與迴圈終止條件；單一正面判斷依原意直述。

**範例**

```csharp
[Flags] enum Access { None = 0, Read = 1, Write = 2, Admin = 4 }
record Account(bool IsLocked, Access Access, int Level, int? Risk);

static bool CanEdit(Account account) =>
    !(account.IsLocked || (account.Access & (Access.Write | Access.Admin)) == 0)
    && account.Level is not (0 or 9)
    && !(account.Risk > 70);
```

摘要：

+ 用途 : 判斷帳號是否可編輯，回傳 `bool`。純粹運算。
+ 規則 : 同時符合下列條件的帳號可編輯：
  - 帳號未鎖定。
  - 具備寫入或管理權限中至少一項。
  - 等級既非 0 也非 9。
  - 風險值未設定，或不大於 70。
+ 〔推測邊界〕等級 0 與 9、風險值門檻 70 的業務意義無法從本段程式碼確認（原因：以數值直接撰寫，未定義名稱）。
+ 隱含假設 : 帳號不為 `null`（依據：未檢查即存取）。
+ 失敗反應 :
  - 攔截並降級 : 無。
  - 重試或補償 : 無。
  - 向上拋出 : 帳號為 `null` 時拋出 `NullReferenceException`。

反例：「風險值不大於 70 的帳號可編輯。」——省略風險值未設定亦成立的情形，與原條件不等價。

### SM-3.3 異常路徑與容錯語意解讀（Exception & Fallback Semantics）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 摘要不得僅說明正常路徑，必須以「失敗反應」逐一回答下列三個問題；不存在某類處理時須寫出「無」，不得省略。
    - 攔截並降級 : 攔截的例外類型與採用的預設值或替代行為；攔截後未處理即繼續者，須寫明為靜默忽略。
    - 重試或補償 : 觸發條件；程式碼有定義時，須一併寫出次數、間隔，以及補償或回滾的範圍。
    - 向上拋出 : 例外類型，包含未被攔截而向上傳遞的例外。
  - 須寫出具體行為，不得以「處理錯誤」「做例外處理」等字眼帶過。
+ C# 辨識與表述 :

| 語法或標準函式庫 | 須寫出的失敗語意 |
| --- | --- |
| `catch (T)` 與 `catch (T) when (...)` | 攔截的類型與篩選條件；篩選條件不成立時例外繼續向上傳遞 |
| 空的 `catch { }` | 靜默忽略，並寫出忽略的例外範圍 |
| `throw;`、`throw ex;`、`throw new X(..., ex)` | 重新拋出原例外；重新拋出但堆疊追蹤重設；轉換為 `X` 並保留或遺失內部例外 |
| `TryParse`、`TryGetValue`、回傳 `null` 或 `bool` | 以回傳值表示的失敗，以及呼叫端忽略回傳值時的結果 |
| `FirstOrDefault`、`GetValueOrDefault`、`??`、`as` | 查無或轉換失敗時採用的預設值 |
| `First`、`Single`、字典索引子 `d[key]`、明確轉換 `(T)x` | 向上拋出的 `InvalidOperationException`、`KeyNotFoundException`、`InvalidCastException` |
| 未涵蓋所有值的 `switch` 運算式 | 無相符分支時拋出 `SwitchExpressionException`；`switch` 陳述式無相符分支則不執行任何動作 |
| 迴圈搭配 `try`／`catch` 與 `Task.Delay` | 重試的觸發條件、總嘗試次數與間隔 |
| `RollbackAsync`、未呼叫 `Complete` 即釋放的 `TransactionScope` | 回滾的範圍 |
| `await` 與 `Task.Wait()`／`.Result` | 前者拋出原例外，後者拋出包裝後的 `AggregateException`；等待 `Task.WhenAll` 只拋出其中一個例外 |
| 未等待的 `Task`、`async void` | 前者的例外不會傳到目前流程；後者的例外呼叫端無法攔截 |
| `CancellationToken` | 取消時拋出 `OperationCanceledException` 或其衍生的 `TaskCanceledException`；`catch (Exception)` 會一併攔截取消 |

  - `finally`、`using` 與 `await using` 執行的清理不是攔截；須寫明例外仍向上傳遞。
+ 理由 : 只描述正常路徑會遺漏降級、重試與補償所改變的結果。
+ 適用邊界 :
  - 適用於所有含失敗處理的程式碼，包含例外機制與以回傳值表示失敗的寫法；可由程式碼看出會拋出例外的運算亦適用。
  - 以被摘要的範圍為準，範圍外的處理不得臆測。

**範例**

```csharp
static async Task<string> LoadProfileAsync(HttpClient client, string id, CancellationToken ct)
{
    for (var attempt = 1; ; attempt++)
    {
        try
        {
            return await client.GetStringAsync($"profiles/{id}", ct);
        }
        catch (HttpRequestException ex) when (ex.StatusCode == HttpStatusCode.NotFound)
        {
            return "{}";
        }
        catch (HttpRequestException) when (attempt < 3)
        {
            await Task.Delay(TimeSpan.FromSeconds(attempt), ct);
        }
    }
}
```

摘要：

+ 用途 : 依使用者編號（`string`）向外部服務取得個人檔案，回傳回應內容的原始文字（`string`）。
+ 〔副作用〕每次嘗試皆對外部 API 送出一次 HTTP GET 請求，路徑為 `profiles/{id}`。
+ 失敗反應 :
  - 攔截並降級 : `HttpRequestException` 且狀態碼為 404 時，回傳 `"{}"`，不重試。
  - 重試或補償 : 其他 `HttpRequestException` 觸發重試，連同首次最多嘗試 3 次，第 1、2 次失敗後分別等待 1 秒、2 秒；補償交易：無。
  - 向上拋出 : 第 3 次仍失敗的 `HttpRequestException`；取消或請求逾時的 `OperationCanceledException`（含 `TaskCanceledException`），逾時不重試；`client` 未設定基底位址時的 `InvalidOperationException`；其餘非 `HttpRequestException` 的例外。
+ 隱含假設 :
  - `client` 已設定基底位址（依據：請求使用相對路徑）。
  - 編號不含需要跳脫的字元（依據：直接插入路徑，未跳脫）。
+ 〔推測邊界〕外部服務對請求的處理無法從本段程式碼確認（原因：未提供服務端原始碼）。

反例：「取得個人檔案，並處理錯誤與重試。」

### SM-3.4 隱含假設與邊界行為識別（Implicit Assumptions & Edge Cases）

+ 強度 : 應
+ 要求 :
  - 摘要應列出程式碼未檢查但依賴的「隱含假設」，以及以不報錯的方式改變結果的「邊界行為」，每項註明所依據的程式碼細節。
  - 已由守衛條件拒絕的情形依 SM-3.1 歸納，不重複列出。
  - 找不到程式碼依據的推測不應列入。
+ C# 辨識與表述 :

| 面向 | 須辨識的語法或標準函式庫 | 應揭露的行為 |
| --- | --- | --- |
| 順序或結構 | `Array.BinarySearch`、`List<T>.BinarySearch` | 假設輸入已依相同比較規則排序 |
| 順序或結構 | `[0]`、`[^1]`、`First`、`Last` | 假設非空，以及首尾的意義 |
| 順序或結構 | `Array.Sort`、`List<T>.Sort` | 不保證相等項目的原順序；`OrderBy` 則保留 |
| 空值 | `?.`、`??`、`x?.P = v`、`OfType<T>` | 靜默略過或改用預設值 |
| 空值 | null 容許運算子 `!` | 執行期不檢查，屬於未檢查的假設 |
| 空值 | 可空數值序列的 `Sum`、`Average` | 忽略 `null`；`Average` 的分母不計 `null` |
| 數值 | 整數相除、`(int)` 轉換浮點數 | 向零捨去小數 |
| 數值 | `int`、`long` 運算 | 未啟用溢位檢查時溢位回繞；`checked` 內拋出 `OverflowException` |
| 數值 | `Math.Round`、`Convert.ToInt32` | 預設將中間值捨入至偶數 |
| 數值 | `double` 用於金額或相等比較 | 二進位浮點誤差 |
| 時間 | `DateTime.Now`、`DateTime.Today` | 依執行環境的時區 |
| 時間 | `ToUniversalTime`、`ToLocalTime` | `Kind` 為 `Unspecified` 時，前者視為本地時間，後者視為 UTC |
| 時間 | `DateTime` 的比較與相減 | 不考慮 `Kind`；`DateTimeOffset` 則以 UTC 時間點計算 |
| 文化特性 | 未指定 `IFormatProvider` 的 `Parse`、`ToString`，未指定比較方式的 `string.Compare` | 結果隨目前文化特性改變 |
| 列舉與預設值 | 由整數轉換的 `enum`、`default(TStruct)` | 可能為未定義的成員，或未經建構子初始化 |

+ 理由 : 未寫出的假設在輸入改變時成為不易察覺的錯誤來源。
+ 適用邊界 : 溢位檢查可由專案的編譯設定改變；設定未提供時，應寫明所依據的預設。

**範例**

```csharp
record Reading(DateTime At, int Units);

static int AveragePerHour(Reading?[] readings)
{
    var used = 0;
    foreach (var reading in readings)
        used += reading?.Units ?? 0;

    var hours = (int)(readings[^1]!.At - readings[0]!.At).TotalHours;
    return used / hours;
}
```

摘要：

+ 用途 : 由讀數陣列（`Reading?[]`）計算首尾讀數期間的每小時平均用量（`int`）。純粹運算。
+ 主流程 :
  1. 加總所有讀數的用量。
  2. 以最後一筆與第一筆讀數的時間差得出時數。
  3. 以總用量除以時數。
+ 邊界行為 :
  - `null` 讀數的用量以 0 計，不報錯（依據：`reading?.Units ?? 0`）。
  - 時數與平均值皆向零捨去小數（依據：`(int)` 轉換與整數相除）。
  - 用量加總溢位時回繞，不報錯（依據：未使用 `checked`；以專案未啟用溢位檢查為前提）。
+ 隱含假設 :
  - 讀數依時間由早到晚排列（依據：以首尾元素計算期間）。
  - 陣列非空，且首尾讀數不為 `null`（依據：未檢查，並使用 `!`）。
  - 首尾時間差至少 1 小時（依據：未檢查時數為 0）。
  - 首尾時間屬於同一時區（依據：`DateTime` 相減不考慮 `Kind`）。
+ 失敗反應 :
  - 攔截並降級 : 不攔截例外；`null` 讀數依上列邊界行為以 0 計。
  - 重試或補償 : 無。
  - 向上拋出 : 時數為 0 時的 `DivideByZeroException`；陣列為空時的 `IndexOutOfRangeException`；陣列、首筆或末筆讀數為 `null` 時的 `NullReferenceException`。

反例：「計算每小時平均用量。」

## 模式與慣用法

### SM-4.1 設計模式反向識別（Reverse Design Pattern Mapping）

+ 強度 : 應；模式識別的依據為必須
+ 要求 :
  - 識別出設計模式時，應以「中文名稱（英文原名）」摘要其結構，之後接該結構在此處的用途，不應逐一展開每個子類別的呼叫細節。
  - 〔SM-4.1、SM-5.1，NON-NEGOTIABLE〕模式必須依程式碼呈現的結構識別，不得僅憑 `XxxFactory`、`XxxStrategy` 等名稱或註解認定。
  - 未識別出模式時，不應附會模式名稱。
+ C# 辨識與表述 :

| 模式名稱 | C# 中的結構線索 |
| --- | --- |
| 工廠方法（Factory Method） | 基底類別宣告 `abstract` 或 `virtual` 的建立方法，由衍生類別 `override`；靜態建立方法稱為靜態工廠方法，兩者不混用 |
| 抽象工廠（Abstract Factory） | 一個介面宣告多個建立方法，各實作建立同一產品家族 |
| 建造者（Builder） | 逐項設定並回傳自身，最後以單一方法產生目標物件；`with` 運算式與物件初始設定式不屬此模式 |
| 單例（Singleton） | 私有建構子搭配 `static readonly` 欄位或 `Lazy<T>` 的唯一執行個體 |
| 轉接器（Adapter） | 實作目標介面，內部持有介面不同的物件並轉換呼叫 |
| 裝飾者（Decorator） | 實作某介面，同時持有同一介面的物件，轉送前後附加職責 |
| 外觀（Facade） | 一個類別協調多個子系統物件，對外提供較高層次的方法 |
| 代理（Proxy） | 實作與真實物件相同的介面並控制存取；含 `DispatchProxy` 產生的動態代理 |
| 策略（Strategy） | 以介面或 `Func<>` 參數注入可互換的演算法，由使用端選定 |
| 狀態（State） | 持有狀態物件並委派行為，由物件內部依規則替換 |
| 觀察者（Observer） | `event` 與 `EventHandler<T>`，或 `IObservable<T>`／`IObserver<T>` |
| 命令（Command） | 請求封裝為物件或 `Action`，可儲存、排入佇列或撤銷 |
| 模板方法（Template Method） | 基底類別的非 `virtual` 方法固定步驟順序，呼叫由衍生類別覆寫的步驟 |

  - 裝飾者與代理結構相近，應依目的區分：附加職責為裝飾者，控制存取為代理。策略與狀態應依替換的發起者區分。
+ 理由 : 模式名稱是概括結構的精煉術語，可取代冗長的流程描述。
+ 適用邊界 : 底層同步與資源管理語法依 SM-4.2，非業務性基礎設施程式碼依 SM-4.3。

**範例**

```csharp
interface IShippingFee { decimal Calculate(decimal weight); }
sealed class StandardFee : IShippingFee { public decimal Calculate(decimal weight) => 60m + weight * 10m; }
sealed class ExpressFee : IShippingFee { public decimal Calculate(decimal weight) => 150m + weight * 25m; }
sealed class PickupFee : IShippingFee { public decimal Calculate(decimal weight) => 0m; }

sealed class Checkout(IReadOnlyDictionary<string, IShippingFee> fees)
{
    public decimal Quote(string method, decimal weight) => fees[method].Calculate(weight);
}
```

摘要：

+ 用途 : 採用策略模式（Strategy Pattern），依配送方式動態選擇運費計算規則，輸入配送方式與重量，回傳運費（`decimal`）。
+ 識別依據 : 三個類別實作同一介面 `IShippingFee`，由 `Checkout` 於執行期依配送方式取用。
+ 副作用 : 所列三種運費規則皆為純粹運算。〔副作用未確認〕建構時傳入的對照表可包含其他實作，其行為無法從本段程式碼確認。
+ 隱含假設 : 對照表與其中的規則不為 `null`；重量不為負（依據：皆未檢查）。
+ 失敗反應 :
  - 攔截並降級 : 無。
  - 重試或補償 : 無。
  - 向上拋出 : 對照表沒有該配送方式時拋出 `KeyNotFoundException`；配送方式為 `null` 時拋出 `ArgumentNullException`；對照表或取得的規則為 `null` 時拋出 `NullReferenceException`；運費超出 `decimal` 範圍時拋出 `OverflowException`；其他實作拋出的例外。

反例：「配送方式為標準時呼叫 `StandardFee.Calculate`，為快遞時呼叫 `ExpressFee.Calculate`，為自取時呼叫 `PickupFee.Calculate`。」

### SM-4.2 語言慣用法與並發原語抽象（Language Idioms & Concurrency Primitives）

+ 強度 : 應
+ 要求 :
  - 底層同步與資源管理語法應解讀為工程目的，指出受保障的對象與性質，並保留原語名稱作為手段；不應僅複述操作步驟。
  - 所防止的後果能從程式碼判斷時應一併寫出；上下文無法支撐的目的不應寫入。
+ C# 辨識與表述 :

| 語法或標準函式庫 | 工程目的的表述 |
| --- | --- |
| `lock`、`System.Threading.Lock`、`Monitor` | 以互斥鎖確保某資料的讀改寫不被其他執行緒交錯 |
| `Mutex`、具名 `Semaphore` | 具名時可跨程序互斥 |
| `SemaphoreSlim` | 初始計數為 1 時為可搭配 `await` 的互斥；大於 1 時為限制同時執行的數量 |
| `Interlocked`、`CompareExchange` | 以原子操作或 CAS 無鎖地更新某數值 |
| `Volatile`、`volatile` | 保證讀寫的可見性與順序，不保證複合運算的原子性 |
| `ReaderWriterLockSlim` | 允許同時讀取，寫入時獨占 |
| `ConcurrentDictionary<,>` | 個別操作具執行緒安全；`GetOrAdd` 的工廠委派可能執行多次 |
| `Channel<T>` | 在生產者與消費者之間傳遞；有界通道應寫出容量，以及滿載時等待或捨棄的行為 |
| `Lazy<T>` | 延遲初始化；預設模式確保只初始化一次 |
| `Task.WhenAll`、`Parallel.ForEachAsync` | 同時進行多項工作並等待全部完成；後者應寫出已指定的平行度上限 |
| `using`、`await using`、`IDisposable` | 確保離開範圍時釋放某資源，發生例外時亦同 |

  - `using`／`IDisposable` 對應其他語言的 `try-with-resources` 與 RAII；完成項（Finalizer）的執行時機不確定，不寫成離開範圍時釋放。
+ 理由 : 操作步驟只呈現如何執行，工程目的才呈現語法在此處的作用。
+ 適用邊界 : 模式層級的結構依 SM-4.1；日誌、指標與追蹤依 SM-4.3。

**範例**

```csharp
sealed class QuotaPool(int capacity)
{
    private int remaining = capacity;

    public bool TryTake()
    {
        while (true)
        {
            var current = Volatile.Read(ref remaining);
            if (current <= 0) return false;
            if (Interlocked.CompareExchange(ref remaining, current - 1, current) == current)
                return true;
        }
    }
}
```

摘要：

+ 用途 : 從固定容量的配額池取用一個配額，回傳是否取得（`bool`）。
+ 並發保障 : 透過 CAS 原子操作（`Interlocked.CompareExchange`）無鎖地扣減剩餘配額，確保多執行緒同時取用時檢查與扣減的原子性，防止超額取用。
+ 拒絕執行的條件 : 剩餘配額不大於 0 時回傳 `false`。
+ 〔副作用〕取用成功時，將配額池物件的剩餘配額減 1。
+ 邊界行為 : 容量為 0 或負數時不報錯，所有取用皆回傳 `false`（依據：建構時未檢查容量）。
+ 失敗反應 :
  - 攔截並降級 : 不攔截例外；配額不足以回傳 `false` 表示。
  - 重試或補償 : 其他執行緒搶先更新剩餘配額時，立即重新讀取並重試，無次數上限與間隔；補償：無。
  - 向上拋出 : 無。

反例：「讀取 `remaining`，若大於 0 則呼叫 `CompareExchange`，相等則回傳 `true`，否則回到迴圈開頭。」

### SM-4.3 橫切關注點過濾（Cross-Cutting Concerns Filtering）

+ 強度 : 應；基礎設施副作用的標註為必須
+ 要求 :
  - 摘要應將日誌、指標、追蹤等非業務性基礎設施程式碼與核心業務規則區隔，主線敘述中不應穿插其呼叫步驟；需要提及時分開陳述。
  - 〔SM-4.3、SM-2.3，NON-NEGOTIABLE〕日誌、指標與追蹤對外部產生的輸出仍屬副作用，不得以區隔為由省略，須於主線之外標註。
+ C# 辨識與表述 :
  - 日誌 : `Trace`、`TraceSource`、`EventSource`，以及只用於診斷的 `Console.Error`。
  - 指標 : `System.Diagnostics.Metrics` 的 `Meter`、`Counter<T>`、`Histogram<T>`；用於計時的 `Stopwatch`。
  - 追蹤 : `ActivitySource.StartActivity`、`Activity.SetTag`；為此撰寫的 `using var activity = ...` 屬於追蹤，不列為 SM-4.2 的資源管理。
  - 彙整為一項「基礎設施」，合併說明記錄了哪些事項，不逐一列出呼叫。
  - 基礎設施呼叫的引數含有業務運算或狀態修改時（如 `Trace.WriteLine(counter++)`），該修改屬於主線，不隨之過濾。
+ 理由 : 避免干擾主線邏輯的閱讀。
+ 適用邊界 : 摘要對象本身即為日誌、指標或追蹤元件時，這些程式碼即是主線。

**範例**

```csharp
sealed class Stock { public int Available { get; set; } }

sealed class OrderDesk
{
    private static readonly ActivitySource Tracing = new("OrderDesk");
    private static readonly Meter Metrics = new("OrderDesk");
    private static readonly Counter<long> Rejected = Metrics.CreateCounter<long>("orders.rejected");

    public bool TryReserve(Stock stock, int quantity)
    {
        using var activity = Tracing.StartActivity("reserve");
        Trace.TraceInformation("reserve {0}", quantity);

        if (stock.Available < quantity)
        {
            Rejected.Add(1);
            return false;
        }

        stock.Available -= quantity;
        return true;
    }
}
```

摘要：

+ 用途 : 為訂單預留庫存，回傳是否成功（`bool`）。
+ 拒絕執行的條件 : 可用庫存少於要求數量時回傳 `false`，庫存不變。
+ 主流程 : 〔副作用〕就地修改傳入的庫存物件，將可用庫存扣減要求數量，並回傳 `true`。
+ 隱含假設 :
  - 要求數量為正數；為負數時可用庫存反而增加（依據：未檢查數量）。
  - 同一庫存物件不會被多個執行緒同時操作（依據：檢查與扣減之間沒有同步措施）。
+ 失敗反應 :
  - 攔截並降級 : 不攔截例外；庫存不足以回傳 `false` 表示。
  - 重試或補償 : 無。
  - 向上拋出 : 庫存物件為 `null` 時拋出 `NullReferenceException`。
+ 基礎設施 : 〔副作用〕輸出預留的追蹤區段與一筆記錄數量的日誌，並於拒絕時累計指標；實際送往何處取決於執行環境設定的接聽程式，無法從本段程式碼確認。

反例：「開啟追蹤區段，寫入日誌，檢查庫存，累計拒絕指標，扣減庫存，關閉追蹤區段。」

## 忠實度與表達

### SM-5.1 嚴格忠於實作（Code Grounding / No Hallucination）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 摘要必須 100% 基於程式碼實際行為，不得僅憑名稱或註解推測功能；名稱與註解只能作為理解意圖的線索。
  - 名稱或註解與實際邏輯不符時，必須如實寫出實際行為，並以 `〔名實不符〕` 指出兩者的矛盾。
  - 隱藏的狀態修改見 SM-2.3；設計模式的識別依據見 SM-4.1。
+ C# 辨識與表述 : 下列名稱、註解或宣告須與實作核對。
  - `Get`、`Find`、`Is`、`Has`、`Calculate` 等表示查詢的方法，以及屬性的 `get` 存取子：核對是否修改狀態或執行 I/O。
  - `Try` 開頭的方法：核對是否仍會拋出例外。
  - `Async` 結尾的方法：核對是否真正非同步，或以 `.Result`、`Thread.Sleep` 阻塞。
  - XML 文件註解的 `<summary>`、`<returns>`、`<exception>`：核對與實作是否一致。
  - `readonly` 欄位與 `IReadOnlyList<T>`：前者只限制欄位重新指派，後者只限制經由該介面的修改，不得寫成內容不可變。
  - `is`、`==` 與 `Equals`：型別多載相等運算子或為 `record` 時，須依其實際定義描述比較的內容。
  - 擴充成員與執行個體成員同名時，以執行個體成員優先繫結；須確認實際呼叫的成員後再描述。
+ 理由 : 名稱與註解可能與實作脫節，以其為依據會把不符實作的內容當成事實。
+ 適用邊界 : 行為無法從上下文確認時依 SM-5.4 標註，不得以已確認的行為陳述。

**範例**（程式碼含待揭露的缺陷：註解與實作不符）

```csharp
sealed class SettingsFile(string path)
{
    public int ReadCount { get; private set; }

    /// <summary>每次皆傳回檔案的最新內容，不會修改任何狀態。</summary>
    public string Content
    {
        get
        {
            ReadCount++;
            return field ??= File.ReadAllText(path);
        }
    }
}
```

摘要：

+ 用途 : 提供設定檔的文字內容（`string`），首次成功讀取後保留於物件中，之後回傳同一份內容。
+ 〔名實不符〕註解稱每次傳回最新內容且不修改狀態；實作只在首次讀取檔案，之後檔案的變更不會反映，且每次存取皆修改物件狀態。
+ 主流程 :
  1. 〔副作用〕將物件的讀取次數加 1，每次存取屬性皆發生。
  2. 〔副作用〕尚無內容時，讀取路徑所指的檔案（檔案 I/O），並將內容存入物件；已有內容時略過。
  3. 回傳內容。
+ 隱含假設 : 同一物件不會被多個執行緒同時存取（依據：次數與內容的更新沒有同步措施）。
+ 失敗反應 :
  - 攔截並降級 : 無。
  - 重試或補償 : 無；讀取失敗時不保留內容，下次存取會再次讀取，已增加的讀取次數不還原。
  - 向上拋出 : `File.ReadAllText` 拋出的例外，如檔案不存在時的 `FileNotFoundException`、沒有權限時的 `UnauthorizedAccessException`。

反例：「傳回檔案的最新內容，不修改任何狀態。」——以註解取代實作。

### SM-5.2 通用語言對齊（Ubiquitous Language Alignment）

+ 強度 : 應
+ 要求 :
  - 摘要應將變數、型別、屬性與資料表名稱映射回領域通用的業務術語，並優先使用業務術語敘述。
  - 所用術語應與 SA-3.3「通用語言」的領域術語（Glossary）一致；不一致時以 SA-3.3 為準。
  - 避免堆砌未經解釋的縮寫或欄位代碼；為可追溯而於術語後附註原始名稱不在此限。
  - 無法確認對應術語時依 SM-5.4 處理，不應自行杜撰。
+ C# 辨識與表述 :
  - 對應的線索 : XML 文件註解、`[Description]`、`[Display(Name = ...)]`、`[JsonPropertyName]`、`[Column]`、列舉成員名稱，以及 `using` 別名。線索仍依 SM-5.1 與實作核對。
  - `T`、`TKey` 等泛型參數與 Lambda 參數（如 `x => x.Id`）：以其代表的業務對象敘述，不沿用符號。
  - 命名慣例的附加部分（介面的 `I`、欄位的 `_`、`Async`、`Dto`）不寫入業務術語。
+ 理由 : 縮寫與技術代碼難以讓非工程角色直接理解。
+ 適用邊界 : SM-2.1 要求的具體型別名稱，以附註方式保留。

**範例**

```csharp
/// <param name="WhCd">倉庫代碼</param>
/// <param name="LotNo">批號</param>
/// <param name="QtyOh">現有庫存量</param>
record InvLot(string WhCd, string LotNo, int QtyOh, string StsCd);

static IEnumerable<InvLot> PickLots(IEnumerable<InvLot> lots, string whCd) =>
    lots.Where(l => l.WhCd == whCd && l.QtyOh > 0 && l.StsCd != "H");
```

摘要：

+ 用途 : 從庫存批次（`InvLot`）中，選出指定倉庫、現有庫存量大於 0，且 `StsCd` 不為 `"H"` 的批次。純粹運算。
+ 輸出 : 形態不變，為篩選後的庫存批次序列；篩選於列舉時才執行，每次列舉重新篩選。
+ 〔推測邊界〕`StsCd` 與其值 `"H"` 的業務意義無法從本段程式碼確認（原因：無註解，亦無具名常數）。
+ 邊界行為 : 倉庫代碼的比較區分大小寫（依據：字串以 `==` 比較）。
+ 隱含假設 : 序列中的批次不為 `null`（依據：未檢查即存取）。
+ 失敗反應 :
  - 攔截並降級 : 無。
  - 重試或補償 : 無。
  - 向上拋出 : 批次序列為 `null` 時，呼叫當下拋出 `ArgumentNullException`；序列中的批次為 `null` 時，列舉時拋出 `NullReferenceException`。

反例：「篩選 `WhCd` 等於 `whCd`、`QtyOh` 大於 0 且狀態非『凍結』的 `InvLot`。」——堆砌代碼，並杜撰 `"H"` 的意義。

### SM-5.3 多模態邏輯呈現（Structured Representation）

+ 強度 : 應
+ 要求 :
  - 摘要應依邏輯特性選擇表達形式，避免將多分支、多狀態或跨元件的邏輯擠成無結構的純文字。
  - 線性流程應使用編號步驟；多條件組合規則應使用決策表；跨元件互動應使用循序描述。
  - 〔SM-5.3、SM-2.2〕生命週期演變應使用狀態轉移表，欄位包含起始狀態、觸發條件、目標狀態與伴隨動作。
+ C# 辨識與表述 :

| 程式碼特徵 | 表達形式 |
| --- | --- |
| 依序執行的陳述式與依序 `await` 的呼叫 | 編號步驟 |
| 以元組、屬性模式或多層 `if` 組合多個條件的 `switch` | 決策表；分支由上而下比對，表格應維持原順序或改寫為互斥條件，並列出無相符分支的結果 |
| 旗標、列舉欄位或 `(state, trigger) switch` | 狀態轉移表 |
| 跨物件的方法呼叫、`event`、`Channel<T>`、委派回呼 | 循序描述，列出參與元件、傳遞的訊息與先後；`Task.WhenAll` 等同時進行者應註明無先後順序 |
| 單一運算式主體且無分支 | 敘述句 |

+ 理由 : 對應的形式使讀者可逐一核對條件、步驟與轉移。
+ 適用邊界 : 同一段邏輯具備多種特性時，各部分分別選用對應形式。

**範例**

```csharp
enum Tier { Silver, Gold }

static decimal DiscountRate(Tier tier, int quantity, bool isClearance) =>
    (tier, quantity, isClearance) switch
    {
        (_, _, true) => 0m,
        (Tier.Gold, >= 100, _) => 0.15m,
        (Tier.Gold, _, _) => 0.10m,
        (Tier.Silver, >= 100, _) => 0.05m,
        (Tier.Silver, _, _) => 0m,
    };
```

摘要：

+ 用途 : 依會員等級、購買數量與是否為出清品，決定折扣率（`decimal`）。純粹運算。

| 出清品 | 會員等級 | 數量 | 折扣率 |
| --- | --- | --- | --- |
| 是 | 不限 | 不限 | 0 |
| 否 | 金級 | 100 以上 | 0.15 |
| 否 | 金級 | 未滿 100 | 0.10 |
| 否 | 銀級 | 100 以上 | 0.05 |
| 否 | 銀級 | 未滿 100 | 0 |
| 否 | 未定義的等級值 | 不限 | 無，拋出例外 |

+ 邊界行為 : 數量為 0 或負數時不報錯，視為未滿 100（依據：未檢查數量）。
+ 失敗反應 :
  - 攔截並降級 : 無。
  - 重試或補償 : 無。
  - 向上拋出 : 非出清品且會員等級不是已定義的成員時，拋出 `SwitchExpressionException`。

反例：「出清品沒有折扣，金級會員買很多時折扣較高，否則折扣較低，銀級會員買很多時也有折扣。」

### SM-5.4 不確定性顯性標註（Explicit Ambiguity Flagging）

+ 強度 : 應
+ 要求 :
  - 部分行為無法從當前上下文完全確認時，摘要應以 `〔推測邊界〕` 標註，區分已確認與推測的行為，並指出無法確認的原因；副作用無法確認時依 SM-2.3 標註。
  - 避免對無法驗證的外部行為給予武斷的保證。
  - 〔SM-5.4、SM-2.2、SM-3.2、SM-5.2〕識別名稱、旗標、常數、代碼或狀態的業務意義無法確認時，應保留原名稱或原值並標註意義未明；狀態沒有名稱時，以旗標或欄位的組合描述。不應臆測或杜撰名稱。
+ C# 辨識與表述 :

| 語法或標準函式庫 | 無法確認的原因 |
| --- | --- |
| `Type.GetType`、`Activator.CreateInstance`、`MethodInfo.Invoke`、`[UnsafeAccessor]` | 目標由執行期決定，或為其他型別的非公開成員 |
| `dynamic` | 成員於執行期繫結 |
| 介面、`abstract`／`virtual` 成員、委派參數 | 實作由呼叫端或衍生類別決定 |
| `[DllImport]`、`[LibraryImport]` | 原生程式庫的原始碼未提供 |
| 只宣告的 `partial` 成員、來源產生器的輸出 | 實作位於未提供的檔案 |
| 未命名的數字或字串常值 | 業務意義未宣告 |

  - 標準函式庫中文件已明定的行為視為可確認；依文件而非原始碼得知的行為，不需標註推測。
  - 推測只寫有程式碼依據者；沒有依據的推測依 SM-3.4 與 SM-4.2 不寫入。
+ 理由 : 讓讀者分辨事實與推測，得知哪些內容需另行查證。
+ 適用邊界 : 不放寬 SM-5.1；可由程式碼確認的行為仍須依實際行為描述。

**範例**

```csharp
static object? Run(string typeName, object payload)
{
    var type = Type.GetType(typeName);
    if (type is null) return null;

    dynamic handler = Activator.CreateInstance(type)!;
    return handler.Handle(payload, 7);
}
```

摘要：

+ 用途 : 依型別名稱於執行期建立處理器，將資料交由其 `Handle` 方法處理，並原樣回傳處理結果（`object?`）。
+ 拒絕執行的條件 : 找不到該名稱的型別時回傳 `null`。
+ 主流程 :
  1. 以無參數建構子建立該型別的執行個體。
  2. 以資料與數值 7 呼叫其 `Handle` 方法。
  3. 回傳 `Handle` 的結果。
+ 〔副作用未確認〕處理器的建構子與 `Handle` 方法是否產生副作用無法確認（原因：型別由執行期傳入的名稱決定）。
+ 〔推測邊界〕數值 7 的業務意義無法從本段程式碼確認（原因：未命名的常值，且 `Handle` 的參數定義未提供）。
+ 邊界行為 : 回傳 `null` 可能表示找不到型別，也可能是處理器的結果，呼叫端無法區分（依據：兩者共用同一回傳值）。
+ 隱含假設 : 型別具有公開的無參數建構子，以及可接受這兩個引數且有回傳值的 `Handle` 方法（依據：未檢查即使用）。
+ 失敗反應 :
  - 攔截並降級 : 不攔截例外；找不到型別時以回傳 `null` 代替。
  - 重試或補償 : 無。
  - 向上拋出 : 型別名稱為 `null` 時的 `ArgumentNullException`；沒有公開的無參數建構子時的 `MissingMethodException`；建構子拋出例外時的 `TargetInvocationException`；`Handle` 不存在、引數不符或沒有回傳值時的 `RuntimeBinderException`；型別載入失敗的例外；`Handle` 拋出的例外。

反例：「建立處理器並以優先序 7 成功處理資料。」——臆測數值的意義，並對外部行為給予武斷的保證。

## Governance

+ **適用** :
  - 本指南規範如何將既有的 C# 14 程式碼解讀並還原為邏輯描述，不規範程式碼的撰寫方式。
  - 範例程式碼為解讀對象，不是建議寫法；範例省略 `using` 指示詞與外層型別，並以啟用可空參考型別、未啟用溢位檢查為前提。
+ **優先順序** : 本指南的要求來自依據所列的憲章；同一事項以較細的一層為準，規約未規範者依本指南，本指南未規範者依憲章。
+ **強制約束** : 標示 `NON-NEGOTIABLE` 的條目與要求，規約僅能加嚴，不得放寬或覆寫。
+ **強度用語** : 「必須、須、只能、不得」為必須；「應、不應、優先、避免」為應；「可、盡量」為建議。
  - 合併多份憲章條目的要求以〔條目編號〕標示，強度取其中較高者。
  - 「C# 辨識與表述」的內容沿用所屬條目的強度。
+ **偏離** : 規約偏離強度為應的條目時，須說明衝突與理由。
+ **知識文件** : 設計模式應用原理知識只提供設計模式的名稱，不作為要求的來源。
+ **修訂程序** :
  - 依據的憲章修訂，或方向的語言版本變更時，須重新生成本指南，並重跑以本指南為基礎的規約與後續步驟。
  - 修訂須記載變更內容與理由，並經開發人員確認後生效。
+ **版本控制** : 依語意版本控制遞增。
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展具體的指導方針。
  - 補丁版本 : 澄清、措詞、錯字修正等非語意改進。
+ **合規審查** : 審查摘要時，逐條核對本指南；`NON-NEGOTIABLE` 的項目（SM-2.3、SM-3.3、SM-5.1，以及 SM-4.1、SM-4.3 中標示的要求）未符合時須修正。
+ **版本紀錄** :
  - 1.0.0 : 初版，收錄 SM-1.1～SM-1.3、SM-2.1～SM-2.3、SM-3.1～SM-3.4、SM-4.1～SM-4.3、SM-5.1～SM-5.4。

**Version**: 1.0.0 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
