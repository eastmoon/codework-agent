# C# 語言範式指南（嚴謹）

+ 依據 : 模組、元件與物件導向設計原理憲章, 函式、控制流與局部結構原理憲章, 整潔程式碼與可讀性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 設計模式應用原理憲章, 軟體設計原則與程式設計範式知識, 設計模式應用原理知識

## 適用等級

### 等級與選用

+ 等級 : 嚴謹。
+ 用途 : 用於長期維護、多人協作的系統，要求結構可擴充且變更影響可控。
+ 不採用的條目 : 無。
+ 選用 : 同一次產出只指定一個等級，不同時指定其他等級的 C# 語言範式指南；專案可存放多個等級。

### 語言基準與標示

+ 語言版本 : C# 14；範例使用 .NET 10 標準函式庫，不依賴第三方套件。
+ 條目編號 : 要求前方括號內為憲章條目編號；同一要求只寫於一處，其他條目只列編號。
+ 強度 : 標示 `NON-NEGOTIABLE` 者為必須，標示「可選手法」者為建議，其餘為應。
+ 加嚴 : 標示「加嚴」者，為本等級在憲章條目之下對 C# 寫法增加的限制，強度沿用所屬條目。
+ 數值 : 憲章交由下層界定的數值由規約決定，本指南不訂定；範例中的數值只作示意。
+ 範例 : 省略 `using` 指示詞與命名空間；標示「反例」的程式碼不得採用。

## 範式

### 命令式（Imperative）

以陳述序列逐步改變狀態完成計算。C# 的對應寫法如下：

| 機制 | C# 寫法 |
| --- | --- |
| 可變狀態 | 區域變數預設可重新指派；`const`、`readonly`、`init` 限制改寫 |
| 控制流程 | `if`、`switch` 陳述式與 `switch` 運算式、`for`、`foreach`、`while` |
| 程序抽象 | 方法、靜態方法與區域函式（`static` 區域函式不捕捉外部變數） |
| 執行模型 | 陳述循序執行；`await` 之後的陳述在等待的工作完成後接續執行 |

**函式**

+ [CW-2.1] 每個方法應只完成一件事；串接流程的方法應只呼叫各步驟，不實作步驟細節。
+ [CW-2.1 參數數量]（可選手法）參數盡量控制在 0～3 個以內；`CancellationToken` 計入，並置於最後。
+ [CW-2.1 參數物件] 參數過多時，應封裝為參數物件；「過多」的門檻由規約決定。
  - 參數物件應以 `sealed record` 搭配 `required` 與 `init` 屬性宣告，使呼叫端以名稱指定各值。
  - 選填值應宣告為可為 null 的 `init` 屬性，或給定預設值，不以多個建構子多載表達。
+ [CW-2.1 布林旗標參數] 避免以 `bool` 參數切換執行路徑，應拆分為兩個語意明確的方法。以具名引數（如 `isPrint: true`）呼叫只改善呼叫端的可讀性，不構成保留旗標的理由。

**變數與狀態**

+ [CW-2.3] 應預設使用不可變宣告，僅在確實需要變更時才使用可變變數。
  - 欄位應宣告為 `readonly`；編譯期常數應宣告為 `const`；屬性應為唯讀（`get`）或 `init`。
  - C# 的區域變數沒有 `readonly` 宣告（`ref readonly` 與 `using` 變數除外），替代寫法為宣告時即完成初始化且之後不重新指派；條件值以條件運算子或 `switch` 運算式一次求得。
  - 加嚴 : 類別的主要建構子參數可被重新指派；需要於成員中使用時，應先指派給 `private readonly` 欄位，成員不直接使用該參數。
+ [CW-2.3] 變數應宣告在最接近首次使用的位置；`out` 變數應於呼叫處以 `out var` 宣告。
+ [CW-2.3] 迴圈的累計變數等可變變數，其作用域應限縮至需要變更的方法或區塊。

**常數**

+ [CW-2.4] 具業務含義的常數、狀態碼或閾值，應定義為具名的 `const`、`static readonly` 或 `enum`，多處使用時引用同一定義。
  - 狀態碼應以 `enum` 表達，不以字串或整數字面值比較。
  - `public const` 的值會於編譯時寫入引用端的組件；值可能變動且跨組件公開時，應改用 `static readonly` 欄位或唯讀屬性。

**副作用的位置**

+ [CW-2.2] 資料庫讀寫、網路請求、系統時間讀取與檔案 I/O 應集中推移至程式邊界；核心計算所需的資料由邊界取得後以參數傳入。
  - 系統時間應由邊界經 `TimeProvider` 取得，核心計算接收 `DateTimeOffset` 或 `DateOnly`，不讀取 `DateTime.Now`、`DateTime.UtcNow`。
  - 亂數、環境變數與 `Guid.NewGuid()` 同樣會使結果不由輸入決定，應比照由邊界取得後傳入。

```csharp
public enum OrderStatus { Pending, Paid, Shipped }

public sealed record OrderLine(string Sku, decimal UnitPrice, int Quantity);

public sealed record Order
{
    public required string Id { get; init; }
    public required OrderStatus Status { get; init; }
    public required DateOnly PlacedOn { get; init; }
    public required ImmutableArray<OrderLine> Lines { get; init; }
}

// 核心：只計算，不讀取外部狀態
public static class LateFeeCalculator
{
    private const int GracePeriodDays = 14;
    private const decimal LateFeeRate = 0.05m;

    public static decimal CalculateLateFee(Order order, DateOnly today)
    {
        var elapsedDays = today.DayNumber - order.PlacedOn.DayNumber;
        var isOverdue = order.Status == OrderStatus.Pending && elapsedDays > GracePeriodDays;

        return isOverdue ? CalculateSubtotal(order.Lines) * LateFeeRate : 0m;
    }

    private static decimal CalculateSubtotal(ImmutableArray<OrderLine> lines)
    {
        var subtotal = 0m; // 可變變數只存在於本方法
        foreach (var line in lines)
        {
            subtotal += line.UnitPrice * line.Quantity;
        }

        return subtotal;
    }
}

// 邊界：取得資料與時間，只串接流程
public sealed class LateFeeHandler(OrderStore store, TimeProvider clock)
{
    private readonly OrderStore _store = store;
    private readonly TimeProvider _clock = clock;

    public async Task ApplyLateFeeAsync(string orderId, CancellationToken cancellationToken)
    {
        var order = await _store.LoadAsync(orderId, cancellationToken);
        var today = DateOnly.FromDateTime(_clock.GetUtcNow().UtcDateTime);
        var lateFee = LateFeeCalculator.CalculateLateFee(order, today);

        await _store.SaveLateFeeAsync(order.Id, lateFee, cancellationToken);
    }
}
```

```csharp
// 反例：旗標切換路徑、核心計算讀取系統時間、閾值與費率未具名
public decimal CalculateFee(Order order, bool isLate)
{
    if (isLate && DateTime.Now.DayOfYear - order.PlacedOn.DayOfYear > 14)
    {
        return order.Lines.Sum(line => line.UnitPrice * line.Quantity) * 0.05m;
    }

    return 0m;
}
```

依據 :
+ 軟體設計原則與程式設計範式知識「SE-1.1 命令式」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」「CW-2.2 副作用隔離與純函式優先」「CW-2.3 最小化狀態與變數生命週期」「CW-2.4 消除魔術數字與字串」

### 物件導向（Object-Oriented Programming, OOP）

以結合狀態與行為的物件及其協作組織程式。C# 的對應寫法如下：

| 機制 | C# 寫法 |
| --- | --- |
| 封裝 | `private`、`internal`、`protected`、`file` 存取範圍；屬性存取子可使用 `field` 關鍵字存取編譯器產生的支援欄位 |
| 繼承 | 類別單一繼承、介面多重實作；`abstract`、`virtual`、`override`、`sealed` 控制覆寫 |
| 子型別多型 | 介面與 `virtual` 成員的動態分派 |
| 參數多型與特設多型 | 泛型與 `where` 條件約束；多載、運算子多載與 `extension` 區塊 |
| 類別與原型 | C# 以類別為範本；由既有物件複製產生新物件時，以 `record` 的 `with` 運算式替代 |

**模組與職責**

+ [SD-2.1] 相關邏輯應集中於同一型別或命名空間，型別間的依賴應降至最低。
  - 型別與成員應使用足以運作的最小存取範圍；僅供組件內部使用者為 `internal`，僅供單一檔案使用的輔助型別為 `file`。
  - 屬於型別自身不變條件的行為應寫為該型別的成員；`extension` 區塊只用於不需存取私有狀態的輔助操作。
+ [SD-2.2] 一個類別應只有一個引起它變化的原因；避免將業務計算、資料持久化與格式序列化混寫於同一類別。`partial` 只分割檔案，不分割職責，不應用以容納多項職責。

**擴充與抽象**

+ [SD-2.3] 型別應對擴充開放、對修改關閉；新增行為應以新增介面實作或傳入委派達成，避免持續修改既有的 `if/else` 或 `switch`。
+ [SD-2.6] 高階模組不應依賴低階模組，兩者皆應依賴抽象；抽象不應依賴細節。
  - 具體實作應經建構子注入，於程式進入點組裝。
  - 加嚴 : 相依物件應全數列於建構子，不以靜態存取點、屬性注入，或於成員中向 `IServiceProvider` 索取的方式取得。
+ [SD-2.3、SD-2.6] 引入擴充點與抽象的時機，見「設計模式」章節 CW-3.1 的引入時機。
+ [SD-2.5] 介面應依使用端的角色拆分，使用端不應被迫依賴不需要的成員；同一類別可實作多個專用介面，參數型別應宣告為使用端實際需要的介面。預設介面方法不應用以掩蓋過大的介面。

**繼承與替換**

+ [SD-2.4]（NON-NEGOTIABLE）子型別必須能完全替換其父型別或介面，不得加嚴前置條件、放寬後置條件，或拋出契約未涵蓋的異常。
  - C# 沒有受檢例外，替代寫法為於介面與基底成員的 XML 文件註解以 `<exception>` 列出契約涵蓋的異常；實作只能拋出其中所列型別或其子型別。
  - 不得以 `NotSupportedException` 或 `NotImplementedException` 實作契約承諾的成員；無法履行時，依 SD-2.5 拆分介面。
  - 不得以 `new` 修飾詞隱藏基底成員，因為經由父型別參照呼叫時會執行不同的行為。
  - 覆寫成員不得將參數由可為 null 改為不可為 null，亦不得將回傳值由不可為 null 改為可為 null。
+ [SD-2.10] 功能複用應優先以持有參照並委派行為的組合方式達成。
  - 加嚴 : 類別與 `record` 應預設宣告為 `sealed`；開放繼承時，只將刻意開放的成員宣告為 `virtual` 或 `abstract`。

**協作**

+ [SD-2.11] 每個型別應僅與直接持有、接收或建立的物件互動，不以鏈式呼叫取得中間物件的內部結構。
  - 以 `?.` 或 `!` 串接同樣暴露內部結構，不因避免 null 錯誤而符合本要求。
  - LINQ 與流暢介面的方法鏈，每一步回傳相同抽象的結果而未暴露內部結構，不屬於此限制。
  - 標準函式庫型別以公開成員提供的組成部分（如 `Channel<T>.Writer`、`Lazy<T>.Value`）屬於其公開契約而非內部結構，由直接持有者取用時不屬於此限制。

亦適用 : CW-2.1、CW-2.2、CW-2.3、CW-2.4。

```csharp
public readonly record struct DocumentId(Guid Value);

// 檔案、資料庫、封存區三種來源皆已存在，且每次新增皆修改同一段讀寫程式碼，故引入抽象
public interface IDocumentReader
{
    /// <summary>讀取文件內容；查無文件時回傳 null。</summary>
    /// <exception cref="IOException">儲存媒體讀取失敗。</exception>
    /// <exception cref="UnauthorizedAccessException">沒有儲存媒體的讀取權限。</exception>
    Task<string?> ReadAsync(DocumentId id, CancellationToken cancellationToken);
}

public interface IDocumentWriter
{
    /// <summary>寫入文件內容；文件已存在時取代原內容。</summary>
    /// <exception cref="IOException">儲存媒體寫入失敗。</exception>
    /// <exception cref="UnauthorizedAccessException">沒有儲存媒體的寫入權限。</exception>
    Task WriteAsync(DocumentId id, string content, CancellationToken cancellationToken);
}

public sealed class FileDocumentStore(string rootPath) : IDocumentReader, IDocumentWriter
{
    private readonly string _rootPath = rootPath;

    public async Task<string?> ReadAsync(DocumentId id, CancellationToken cancellationToken)
    {
        var path = GetDocumentPath(id);
        return File.Exists(path) ? await File.ReadAllTextAsync(path, cancellationToken) : null;
    }

    public Task WriteAsync(DocumentId id, string content, CancellationToken cancellationToken) =>
        File.WriteAllTextAsync(GetDocumentPath(id), content, cancellationToken);

    private string GetDocumentPath(DocumentId id) => Path.Combine(_rootPath, $"{id.Value:N}.txt");
}

public enum CopyOutcome { Copied, SourceMissing }

// 組合：持有兩個專用介面並委派，不繼承任何儲存類別
public sealed class DocumentCopier(IDocumentReader source, IDocumentWriter destination)
{
    private readonly IDocumentReader _source = source;
    private readonly IDocumentWriter _destination = destination;

    public async Task<CopyOutcome> CopyAsync(DocumentId id, CancellationToken cancellationToken)
    {
        var content = await _source.ReadAsync(id, cancellationToken);
        if (content is null)
        {
            return CopyOutcome.SourceMissing;
        }

        await _destination.WriteAsync(id, content, cancellationToken);
        return CopyOutcome.Copied;
    }
}
```

```csharp
// 反例：實作無法履行契約（SD-2.4）；應只實作 IDocumentReader
public sealed class ArchiveDocumentStore : IDocumentWriter
{
    public Task WriteAsync(DocumentId id, string content, CancellationToken cancellationToken) =>
        throw new NotSupportedException();
}

// 反例：暴露中間物件的內部結構（SD-2.11）；應由 invoice 提供 FindBillingCity()
var city = invoice.Customer?.BillingProfile?.Address?.City;
```

依據 :
+ 軟體設計原則與程式設計範式知識「SE-1.1 物件導向」 × 模組、元件與物件導向設計原理憲章「SD-2.1 高內聚、低耦合」「SD-2.2 SRP」「SD-2.3 OCP」「SD-2.4 LSP」「SD-2.5 ISP」「SD-2.6 DIP」「SD-2.10 組合優於繼承」「SD-2.11 最小知識原則」
+ 軟體設計原則與程式設計範式知識「SE-1.1 物件導向」 × 函式、控制流與局部結構原理憲章「CW-2.1」「CW-2.2」「CW-2.3」「CW-2.4」

### 函數式（Functional Programming, FP）

以函數的求值與組合描述計算。C# 的對應寫法如下：

| 機制 | C# 寫法 |
| --- | --- |
| 純函數 | 語言不檢查純粹性；`static` 方法與 `static` lambda 排除對實例與區域變數的捕捉，但仍可存取靜態狀態 |
| 不可變性 | `record`、`readonly record struct`、`init`、`with`、`System.Collections.Immutable`、`System.Collections.Frozen` |
| 高階函數 | `Func<>`、`Action<>`、lambda、方法群組；LINQ 的 `Select`、`Where`、`Aggregate` 對應 map、filter、reduce |
| 函數組合與柯里化 | 沒有內建運算子；以方法鏈、`extension` 區塊，或回傳 `Func<>` 的 lambda 替代 |
| 惰性求值 | `IEnumerable<T>` 的延遲執行、`yield return`、`Lazy<T>` |
| 單子 | 沒有內建的 `Option` 或 `Result`；空值以可為 null 型別表達，多種結果以封閉的 `record` 階層表達（見 CW-5.3） |
| 遞迴 | 編譯器不保證尾端呼叫最佳化；深度隨資料量增長的計算以迴圈或 LINQ 替代 |

**純函式**

+ [CW-2.2] 核心業務計算應寫成純函式：相同輸入永遠產生相同輸出，且不修改外部狀態。
  - 純函式應宣告為 `static` 方法，或只讀取自身不可變狀態的 `record` 成員；不讀寫可變的靜態成員。
  - 傳入 LINQ 的 lambda 不應修改外部變數；需要累計時使用 `Sum`、`Aggregate`、`CountBy`、`AggregateBy`，或改用方法內的迴圈。
  - 不需捕捉外部變數的 lambda 應加上 `static`，由編譯器檢查。
  - `IEnumerable<T>` 延遲執行，每次列舉都會重新求值；來源含 I/O 或可變狀態時，應於邊界以 `ToImmutableArray()` 等方法具現化後再傳入核心計算。

**修改以新值表達**

+ [CW-2.3] 修改資料結構或值物件時，應回傳新實例，不直接修改既有實例。
  - 值物件應以 `sealed record` 或 `readonly record struct` 宣告，並以 `with` 或回傳新值的方法表達變更；`record struct` 未加 `readonly` 時，其位置屬性可被改寫。
  - `with` 為淺層複製，成員的集合應使用 `ImmutableArray<T>`、`ImmutableDictionary<TKey, TValue>` 等不可變型別。`IReadOnlyList<T>` 只是唯讀檢視，底層集合仍可能被持有者修改。
  - `with` 不執行建構子內的驗證；單一屬性的檢查應寫於 `init` 存取子，跨屬性的不變條件應以唯讀屬性搭配回傳新實例的方法維持。
  - 加嚴 : 公開成員不應回傳或保存呼叫端可修改的集合參照（如 `List<T>`、陣列）。

亦適用 : CW-2.1、CW-2.4、SD-2.1、SD-2.3。

```csharp
public sealed record CartItem
{
    public required string Sku { get; init; }

    public required decimal UnitPrice
    {
        get;
        init
        {
            ArgumentOutOfRangeException.ThrowIfNegative(value);
            field = value;
        }
    }

    public required int Quantity
    {
        get;
        init
        {
            ArgumentOutOfRangeException.ThrowIfNegativeOrZero(value);
            field = value;
        }
    }

    public decimal Subtotal => UnitPrice * Quantity;
}

public static class CartItemExtensions
{
    extension(IEnumerable<CartItem> items)
    {
        public decimal CalculateTotal() => items.Sum(static item => item.Subtotal);
    }
}

public static class CartPricing
{
    private const int BulkQuantity = 10;
    private const decimal BulkPriceRatio = 0.9m;

    public static ImmutableArray<CartItem> ApplyBulkPrice(ImmutableArray<CartItem> items) =>
        [.. items.Select(ReduceUnitPrice)];

    private static CartItem ReduceUnitPrice(CartItem item) =>
        item.Quantity >= BulkQuantity
            ? item with { UnitPrice = item.UnitPrice * BulkPriceRatio }
            : item;
}

// 使用端
var total = CartPricing.ApplyBulkPrice(items).CalculateTotal();
```

```csharp
// 反例：lambda 修改外部變數，總額在列舉之前仍為 0
var total = 0m;
var skus = items.Select(item => { total += item.Subtotal; return item.Sku; });
```

依據 :
+ 軟體設計原則與程式設計範式知識「SE-1.1 函數式」 × 函式、控制流與局部結構原理憲章「CW-2.1」「CW-2.2 副作用隔離與純函式優先」「CW-2.3 最小化狀態與變數生命週期」「CW-2.4」
+ 軟體設計原則與程式設計範式知識「SE-1.1 函數式」 × 模組、元件與物件導向設計原理憲章「SD-2.1」「SD-2.3」

### 響應式（Reactive）

以資料流與變化傳播描述計算。C# 的對應寫法如下：

| 機制 | C# 寫法 |
| --- | --- |
| 資料流 | `IAsyncEnumerable<T>`（拉取）、`Channel<T>`（生產者與消費者之間的佇列）、`IObservable<T>`（推送） |
| 訂閱與推送 | 標準函式庫只定義 `IObservable<T>` 與 `IObserver<T>` 介面，不含主題與運算子的實作；一般通知以 `event` 表達，連續資料流以 `await foreach` 消費 |
| 運算子組合 | .NET 10 的 `System.Linq.AsyncEnumerable` 對 `IAsyncEnumerable<T>` 提供 `Where`、`Select` 等運算子；合併多個來源以多個生產者寫入同一個 `Channel<T>` 替代 |
| 非同步事件傳播 | `async`/`await` 於元素可用時接續處理；排程由 `TaskScheduler` 與 `SynchronizationContext` 決定 |
| 背壓 | 有界的 `Channel<T>` 搭配 `BoundedChannelFullMode.Wait`，緩衝區已滿時 `WriteAsync` 等待；`IAsyncEnumerable<T>` 由消費端逐項拉取 |

**要求**

+ 適用下列已於前述範式寫明的要求 : CW-2.1、CW-2.2、CW-2.3、CW-2.4、SD-2.1、SD-2.4、SD-2.6、SD-2.10。
+ 訂閱的釋放、例外處理與共享狀態見「通用寫法」的 CW-5.2、CW-5.4、CW-5.5；`event` 的寫法見「設計模式」的 Observer。

**實踐**（以下描述 C# 的行為與常見寫法，不構成要求）

+ 以 `async` 迭代器實作的 `IAsyncEnumerable<T>`，每次列舉重新執行，行為接近冷流；`Channel<T>` 的每個元素只交給一個讀取者，不會廣播。
+ `async` 迭代器以標註 `[EnumeratorCancellation]` 的參數，接收 `WithCancellation` 傳入的取消權杖。
+ 生產端呼叫 `Writer.Complete()` 後，`ReadAllAsync` 於讀完剩餘元素時結束；以 `Complete(exception)` 傳入的異常會於讀取端拋出。
+ 轉換與過濾的判斷寫為純函式，再交由運算子組合；寫入資料庫或傳送訊息等動作置於 `await foreach` 的主體。

```csharp
public sealed record SensorReading(string SensorId, double Celsius);

public static class OverheatRule
{
    private const double OverheatThresholdCelsius = 80.0;

    public static bool IsOverheated(SensorReading reading) =>
        reading.Celsius >= OverheatThresholdCelsius;
}

public sealed class SensorFeed
{
    private const int BufferCapacity = 256;

    private readonly Channel<SensorReading> _channel = Channel.CreateBounded<SensorReading>(
        new BoundedChannelOptions(BufferCapacity) { FullMode = BoundedChannelFullMode.Wait });

    // 緩衝區已滿時等待，使生產速度受消費速度節制
    public ValueTask PublishAsync(SensorReading reading, CancellationToken cancellationToken) =>
        _channel.Writer.WriteAsync(reading, cancellationToken);

    public void Complete() => _channel.Writer.Complete();

    public IAsyncEnumerable<SensorReading> ReadOverheatedAsync(CancellationToken cancellationToken) =>
        _channel.Reader.ReadAllAsync(cancellationToken).Where(OverheatRule.IsOverheated);
}

// 邊界：副作用集中於消費端
public sealed class OverheatReporter(SensorFeed feed, TextWriter output)
{
    private readonly SensorFeed _feed = feed;
    private readonly TextWriter _output = output;

    public async Task ReportAsync(CancellationToken cancellationToken)
    {
        await foreach (var reading in _feed.ReadOverheatedAsync(cancellationToken))
        {
            await _output.WriteLineAsync($"{reading.SensorId}: {reading.Celsius}");
        }
    }
}
```

依據 :
+ 軟體設計原則與程式設計範式知識「SE-1.1 響應式」 × 函式、控制流與局部結構原理憲章「CW-2.1」「CW-2.2」「CW-2.3」「CW-2.4」
+ 軟體設計原則與程式設計範式知識「SE-1.1 響應式」 × 模組、元件與物件導向設計原理憲章「SD-2.1」「SD-2.4」「SD-2.6」「SD-2.10」
+ 實踐部分 : 軟體設計原則與程式設計範式知識「SE-1.1 響應式」

## 通用寫法

### CW-1.1 意圖導向命名

+ 名稱應直接說明「它代表什麼」與「它做什麼」，不應依賴註解解釋；避免 `data`、`info`、`temp`、`flag` 等空泛字眼。
+ 類別、`record`、`struct` 與 `enum` 應使用名詞（如 `OrderProcessor`）；介面以 `I` 開頭後接名詞或形容詞（如 `IDocumentReader`）。
+ 方法應使用動詞或動詞片語（如 `CalculateTotalTax`）；回傳 `Task`、`ValueTask` 或 `IAsyncEnumerable<T>` 的方法以 `Async` 結尾；以回傳值表示成敗並以 `out` 輸出結果的方法以 `Try` 開頭。
+ 布林變數、欄位、屬性與判斷方法應以 `is`、`has`、`can` 開頭，並依識別字的大小寫慣例撰寫（如區域變數 `isEligible`、屬性 `IsEligible`、欄位 `_isEligible`）。
+ 事件應以動詞的時態表達發生的時間點（如 `StockLevelChanged`）。
+ 大小寫應採 .NET 慣例 : 型別、方法、屬性、事件與常數為 PascalCase；參數與區域變數為 camelCase；私有實例欄位為 `_camelCase`；型別參數以 `T` 開頭。
+ 極短迴圈索引可使用單字母變數（如 `i`、`j`）；lambda 參數應使用具意義的名稱（如 `order => order.Total`）。

```csharp
// 反例
var data = store.Get();
var flag = data.Count > 0;

// 符合
var overdueInvoices = invoiceStore.FindOverdueInvoices();
var hasOverdueInvoices = overdueInvoices.Count > 0;
```

### CW-1.3 早返回／衛語句

+ 方法應在開頭先檢查無效條件並直接 `return` 或拋出異常，避免以層層巢狀的條件分支包覆主要流程。
+ 參數前置條件應使用標準函式庫的檢查方法，如 `ArgumentNullException.ThrowIfNull`、`ArgumentException.ThrowIfNullOrWhiteSpace`、`ArgumentOutOfRangeException.ThrowIfNegativeOrZero`；物件狀態不符時拋出 `InvalidOperationException`。
+ `return` 與異常的選擇依 CW-5.3 判定 : 可預期的業務分支以回傳值表達，違反契約才拋出異常。
+ `async` 方法與迭代器的檢查分別於等待回傳的工作、首次列舉時才對呼叫端顯現；需要立即拋出時，應由非 `async`、非迭代器的公開方法檢查後，再呼叫私有實作。
+ 迴圈內應以 `continue` 略過不處理的項目，不以巢狀條件包覆迴圈主體。

```csharp
public static IEnumerable<string> ReadNonEmptyLines(TextReader reader)
{
    ArgumentNullException.ThrowIfNull(reader); // 呼叫時立即檢查

    return EnumerateNonEmptyLines(reader);
}

private static IEnumerable<string> EnumerateNonEmptyLines(TextReader reader)
{
    while (reader.ReadLine() is { } line)
    {
        if (string.IsNullOrWhiteSpace(line))
        {
            continue;
        }

        yield return line;
    }
}
```

### CW-1.4 單一抽象層級原則（SLAP）

+ 同一方法內的所有敘述應處於相同的業務或技術抽象層級；低階的字串、位元、`Span<T>` 或 SQL 操作應抽為具名的 `private` 方法或獨立型別。
+ 只供單一方法使用的步驟可寫為 `static` 區域函式；多個方法共用時應改為 `private` 方法。
+ 串接業務流程的方法中，不應夾帶需逐項解讀的 LINQ 查詢，應抽為以業務語意命名的方法。

```csharp
public sealed class ShipmentLabeler(ShipmentStore store)
{
    private readonly ShipmentStore _store = store;

    // 每一行皆為業務步驟
    public async Task LabelAsync(Shipment shipment, CancellationToken cancellationToken)
    {
        var trackingCode = CreateTrackingCode(shipment.Id);
        await _store.SaveTrackingCodeAsync(shipment.Id, trackingCode, cancellationToken);
    }

    // 編碼細節集中於此
    private static string CreateTrackingCode(Guid shipmentId) =>
        Convert.ToHexString(SHA256.HashData(shipmentId.ToByteArray()));
}
```

### CW-1.5 解釋性變數

+ 複雜的布林條件或數學運算式應拆解為具明確語意的區域變數。
+ 判斷後段依賴前段成立時（如先確認不為 null），拆為區域變數會失去短路求值；應改以衛語句先排除，或以模式比對（如 `customer is { IsActive: true }`）合併判斷。
+ 巢狀的條件運算子應改為 `switch` 運算式或具名的區域變數。

```csharp
var isSenior = customer.Age >= SeniorAge;
var isLoyalMember = customer.MemberYears > LoyalMemberYears;
var isEligibleForDiscount = isSenior && isLoyalMember;

var taxableAmount = subtotal - discount;
var amountWithTax = taxableAmount * (1 + taxRate);
var total = amountWithTax + shippingFee;
```

### CW-1.6 自我文件化與有效註解

+ 註解應解釋 Why : 業務規則、演算法取捨、規避外部 Bug 的原因；不應重複描述程式碼正在做的事。
+ 公開成員的 XML 文件註解應描述簽章無法表達的契約，如異常、null 的意義、單位與執行緒安全性；不應只重述成員名稱。
+ 以 `#pragma warning disable` 或 `[SuppressMessage]` 抑制警告，以及使用 `!` 運算子時，應說明成立的理由；`[SuppressMessage]` 的理由寫於 `Justification`。
+ 不應以註解保留停用的程式碼。

```csharp
// 反例：重複描述 What
// 將重試次數加 1
retryCount++;

// 符合：解釋 Why
// 外部金流服務收到金額為 0 的請求時會回傳錯誤，故 0 元訂單不送出付款請求
if (order.Total == 0m)
{
    return;
}
```

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 所有來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式，四項缺一不可。
+ 輸入違反前置條件時，必須立即中止執行並回報明確錯誤，指出欄位名稱與違反的條件；未通過驗證的輸入不得進入內部狀態。
+ 邊界必須將傳輸用型別轉換為已驗證的內部型別，內部方法只接收內部型別。可為 null 的參考型別只作編譯期分析，不能取代執行期驗證。
+ 已知欄位違反型別、範圍或格式時，一律快速失敗，不得做猜測式修正（AR-1）。
  - 文字轉換須使用 `TryParseExact`，或指定 `NumberStyles` 與 `CultureInfo.InvariantCulture` 的 `TryParse`，不得依執行環境的文化特性解析。
  - `Enum.TryParse` 會接受未定義的數值，轉換後須以 `Enum.IsDefined` 檢查；`[Flags]` 列舉須改以允許位元的遮罩檢查。
  - 浮點數須以 `double.IsFinite` 排除 NaN 與無限大。
+ 寬容僅限可安全忽略的未知擴充欄位（AR-1）；`System.Text.Json` 預設即忽略未對應的欄位。
+ 使用 `System.Text.Json` 讀取外部資料時 :
  - 必填欄位須以 `required` 成員，或以建構子參數搭配 `RespectRequiredConstructorParameters` 表達，並啟用 `RespectNullableAnnotations`。
  - 不得使用 `JsonSerializerDefaults.Web` 而未改回 `NumberHandling = JsonNumberHandling.Strict`，因其預設接受以字串表示的數字。
  - 加嚴 : 須設定 `AllowDuplicateProperties = false`，拒絕重複的已知欄位。

```csharp
public sealed class InvalidInputException : Exception
{
    public InvalidInputException(string message) : base(message) { }
    public InvalidInputException(string message, Exception innerException) : base(message, innerException) { }
}

public sealed record Reservation(string GuestName, int GuestCount, DateOnly CheckInDate);

public static class ReservationParser
{
    private const int MaxGuestNameLength = 100;
    private const int MaxGuestCount = 8;
    private const string DateFormat = "yyyy-MM-dd";

    private static readonly JsonSerializerOptions StrictOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        RespectNullableAnnotations = true,
        RespectRequiredConstructorParameters = true,
        AllowDuplicateProperties = false,
    };

    public static Reservation Parse(string json)
    {
        ArgumentNullException.ThrowIfNull(json);

        var payload = Deserialize(json);
        return new Reservation(
            ParseGuestName(payload.GuestName),
            ParseGuestCount(payload.GuestCount),
            ParseCheckInDate(payload.CheckInDate));
    }

    private static ReservationPayload Deserialize(string json)
    {
        try
        {
            return JsonSerializer.Deserialize<ReservationPayload>(json, StrictOptions)
                ?? throw new InvalidInputException("預約內容不得為 null。");
        }
        catch (JsonException exception)
        {
            throw new InvalidInputException("預約內容的格式、必填欄位或型別不符。", exception);
        }
    }

    private static string ParseGuestName(string guestName)
    {
        var isValidLength = !string.IsNullOrWhiteSpace(guestName) && guestName.Length <= MaxGuestNameLength;
        return isValidLength
            ? guestName
            : throw new InvalidInputException($"guestName 長度須為 1～{MaxGuestNameLength}，且不得全為空白。");
    }

    private static int ParseGuestCount(int guestCount) =>
        guestCount is >= 1 and <= MaxGuestCount
            ? guestCount
            : throw new InvalidInputException($"guestCount 須介於 1～{MaxGuestCount}，實際值為 {guestCount}。");

    private static DateOnly ParseCheckInDate(string checkInDate) =>
        DateOnly.TryParseExact(
            checkInDate, DateFormat, CultureInfo.InvariantCulture, DateTimeStyles.None, out var date)
            ? date
            : throw new InvalidInputException($"checkInDate 須符合 {DateFormat} 格式。");

    // 傳輸用型別，不離開邊界
    private sealed record ReservationPayload(string GuestName, int GuestCount, string CheckInDate);
}
```

```csharp
// 反例：猜測式修正後繼續處理
var guestCount = Math.Max(payload.GuestCount, 1);
```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 絕不撰寫空的 `catch` 區塊，包含 `catch { }` 與 `catch (Exception) { }`。
+ 捕捉異常後，至少須記錄完整上下文日誌，或轉換為具備業務語意的領域異常向上傳遞；不得只回傳 `null`、`default` 或 `false`。
  - 轉換時必須將原異常傳入 `innerException`；原樣重新拋出時必須使用 `throw;`，不得使用 `throw exception;`，以保留堆疊追蹤。
  - 日誌必須包含異常物件的完整內容（型別、訊息、堆疊），以及操作名稱與相關識別碼。
  - 只能捕捉能處理的具體型別，或以 `when` 篩選；捕捉 `Exception` 只能用於程式或工作的最外層邊界。
+ 捕捉廣泛型別時，不得將呼叫端要求取消所產生的 `OperationCanceledException` 當作錯誤處理，必須以 `throw;` 重新拋出，或以 `when` 排除。
+ 非同步工作的異常同樣不得被吞沒 :
  - 加嚴 : 不得捨棄未等待的 `Task`（包含 `_ = RunAsync()`）；必須 `await`，或保存後於結束前等待。
  - 加嚴 : 不得使用 `async void`；事件處理常式因簽章限制而必須使用時，須於處理常式內捕捉並記錄所有異常。
  - `await Task.WhenAll(...)` 只拋出其中一個異常；需要全部錯誤時，必須由所保存的 `Task.Exception` 取得並記錄。
+ `finally` 區塊與 `Dispose` 不得拋出會覆蓋原異常的新異常。

```csharp
public sealed class ReportSaveException(string reportId, Exception innerException)
    : Exception($"報表 {reportId} 儲存失敗。", innerException);

public sealed class ReportStore(string rootPath)
{
    private readonly string _rootPath = rootPath;

    public async Task SaveAsync(Guid reportId, string content, CancellationToken cancellationToken)
    {
        var path = Path.Combine(_rootPath, $"{reportId:N}.txt");
        try
        {
            await File.WriteAllTextAsync(path, content, cancellationToken);
        }
        catch (Exception exception) when (exception is IOException or UnauthorizedAccessException)
        {
            throw new ReportSaveException(reportId.ToString("N"), exception);
        }
    }
}
```

```csharp
// 反例：既無日誌也未向上傳遞
catch (IOException)
{
    return null;
}
```

### CW-5.3 不使用異常控制正常流程

+ 異常應僅用於非預期的錯誤狀況；可預期的業務分支（如查無資料、餘額不足）應透過明確的回傳型別表達，不以拋出與捕捉異常實作。
+ C# 14 沒有內建的 `Option`、`Result` 與可區分聯集型別，替代寫法如下 :
  - 只有「有或無」時，回傳可為 null 的型別；同步方法亦可使用 `Try` 形式搭配 `[NotNullWhen(true)] out` 參數。
  - 有多種結果且各自攜帶資料時，以具私有建構子的 `abstract record` 搭配巢狀 `sealed record` 表達。
  - 結果不攜帶資料時，使用 `enum`。
+ 加嚴 : 專案應啟用可為 null 的參考型別（`<Nullable>enable</Nullable>`），使 null 的可能性顯示於簽章。
+ 編譯器不檢查此類階層的 `switch` 運算式是否已列舉所有子型別；呼叫端應以 `_ => throw new UnreachableException()` 結尾，使遺漏的分支顯現為錯誤。
+ 標準函式庫同時提供兩種形式時，應使用不拋出異常者，如以 `int.TryParse` 取代捕捉 `FormatException`、以 `TryGetValue` 取代捕捉 `KeyNotFoundException`。

```csharp
public abstract record WithdrawalResult
{
    private WithdrawalResult() { }

    public sealed record Completed(decimal Balance) : WithdrawalResult;
    public sealed record InsufficientBalance(decimal Shortfall) : WithdrawalResult;
}

public static class Withdrawal
{
    public static WithdrawalResult Withdraw(decimal balance, decimal amount)
    {
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(amount); // 違反契約：異常

        return amount > balance
            ? new WithdrawalResult.InsufficientBalance(amount - balance) // 可預期分支：回傳值
            : new WithdrawalResult.Completed(balance - amount);
    }

    public static string Describe(WithdrawalResult result) => result switch
    {
        WithdrawalResult.Completed completed => $"扣款完成，餘額 {completed.Balance}",
        WithdrawalResult.InsufficientBalance insufficient => $"餘額不足，尚缺 {insufficient.Shortfall}",
        _ => throw new UnreachableException(),
    };
}
```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 檔案控制代碼、資料庫連線、網路 Socket 與互斥鎖等非記憶體資源，必須透過語言提供的自動釋放機制管理，且發生異常時仍須保證釋放。
  - `IDisposable` 必須以 `using` 宣告或 `using` 陳述式取得；`IAsyncDisposable` 必須以 `await using` 取得。不得只在正常路徑手動呼叫 `Dispose()` 或 `Close()`。
  - `using` 宣告於所在區塊結束時才釋放；需要提早釋放時，必須以 `using` 陳述式限縮範圍。
  - 執行緒互斥必須使用 `lock` 陳述式，不得手動配對 `Monitor.Enter` 與 `Monitor.Exit`。
  - 加嚴 : 作為互斥鎖使用的 `SemaphoreSlim` 沒有對應的語言陳述式，必須包裝為取得時回傳 `IDisposable` 的型別，再以 `using` 使用。
+ 以欄位持有自行建立的可釋放物件時，所屬型別必須實作 `IDisposable` 或 `IAsyncDisposable` 並轉為釋放；由外部注入的物件由其建立者釋放。
+ 釋放不得依賴完成項（Finalizer），因其執行時間不確定。直接持有非受控控制代碼時，必須使用 `SafeHandle` 衍生型別。
+ 事件與 `IObservable<T>` 的訂閱同樣須有明確的釋放點；`Subscribe` 回傳的 `IDisposable` 不得捨棄。

```csharp
// 非同步互斥：以 using 保證釋放
public sealed class AsyncMutex : IDisposable
{
    private readonly SemaphoreSlim _semaphore = new(initialCount: 1, maxCount: 1);

    public async Task<IDisposable> AcquireAsync(CancellationToken cancellationToken)
    {
        await _semaphore.WaitAsync(cancellationToken);
        return new Releaser(_semaphore);
    }

    public void Dispose() => _semaphore.Dispose();

    private sealed class Releaser(SemaphoreSlim semaphore) : IDisposable
    {
        private SemaphoreSlim? _semaphore = semaphore;

        // 以 Interlocked 避免重複呼叫 Dispose 時多次釋放
        public void Dispose() => Interlocked.Exchange(ref _semaphore, null)?.Release();
    }
}

public sealed class AuditFile(string path) : IDisposable
{
    private readonly string _path = path;
    private readonly AsyncMutex _mutex = new();

    public async Task AppendAsync(string entry, CancellationToken cancellationToken)
    {
        using var ownership = await _mutex.AcquireAsync(cancellationToken);
        await using var writer = new StreamWriter(_path, append: true);
        await writer.WriteLineAsync(entry.AsMemory(), cancellationToken);
    }

    public void Dispose() => _mutex.Dispose();
}
```

```csharp
// 反例：ReadToEnd 拋出異常時不會釋放
var reader = new StreamReader(path);
var content = reader.ReadToEnd();
reader.Close();
```

### CW-5.5 併發安全與執行緒紀律

+ 避免多執行緒共享可變狀態；各工作應處理各自的資料，完成後再彙整結果。
  - 平行計算應由各工作回傳結果，再以 `await Task.WhenAll(...)` 彙整；不由多個工作修改同一個 `List<T>` 或 `Dictionary<TKey, TValue>`。
  - 執行緒之間的資料傳遞應優先使用不可變物件或 `Channel<T>`。
  - 必須共享時，應優先使用 `ConcurrentDictionary<TKey, TValue>`、`Interlocked` 等執行緒安全型別；`ConcurrentDictionary` 的「先檢查再寫入」應使用 `GetOrAdd`、`AddOrUpdate` 等單一操作，其委派可能執行多次，不應含副作用。
+ 加嚴 : 鎖定對象應為 `private readonly System.Threading.Lock` 欄位，不應鎖定 `this`、`Type`、字串或公開物件，亦不應將 `Lock` 轉型為 `object`。
+ 不應以 `.Result`、`.Wait()` 阻塞等待尚未完成的工作，避免執行緒互相等待。

#### 鎖的取得順序

+ 必須取得多把鎖時，應於所有路徑依相同順序取得；鎖屬於同類物件時，應以穩定且唯一的識別碼決定順序。

#### 臨界區範圍

+ `lock` 區塊應只包含讀寫共享狀態的敘述，與共享狀態無關的計算應移至區塊外。
+ 不應於 `lock` 區塊內引發事件或呼叫外部傳入的委派，因其執行時間與所取得的鎖無法掌握。

#### 持有鎖期間的 I/O（NON-NEGOTIABLE）

+ 絕不在持有鎖的期間執行耗時的外部網路 I/O；必須在鎖外完成呼叫，取得結果後才進入臨界區更新共享狀態。
+ 編譯器禁止在 `lock` 區塊內使用 `await`，但不檢查同步的網路呼叫，也不檢查持有 `SemaphoreSlim` 期間的 `await`；兩者皆受本細則約束。

```csharp
public sealed class Account(long id, decimal openingBalance)
{
    private readonly Lock _gate = new();
    private readonly long _id = id;
    private decimal _balance = openingBalance;

    public static bool TryTransfer(Account source, Account target, decimal amount)
    {
        ArgumentOutOfRangeException.ThrowIfNegativeOrZero(amount);
        if (source._id == target._id)
        {
            throw new ArgumentException("轉出與轉入帳戶不得相同。", nameof(target));
        }

        // 一律先鎖定識別碼較小的帳戶，避免雙向轉帳互相等待
        var isSourceFirst = source._id < target._id;
        var (first, second) = isSourceFirst ? (source, target) : (target, source);

        lock (first._gate)
        {
            lock (second._gate)
            {
                if (source._balance < amount)
                {
                    return false;
                }

                source._balance -= amount;
                target._balance += amount;
                return true;
            }
        }
    }
}

public sealed class RateBoard(HttpClient client)
{
    private readonly HttpClient _client = client;
    private readonly Lock _gate = new();
    private string _latestRates = string.Empty;

    public async Task RefreshAsync(Uri source, CancellationToken cancellationToken)
    {
        var rates = await _client.GetStringAsync(source, cancellationToken); // 鎖外完成網路 I/O

        lock (_gate)
        {
            _latestRates = rates;
        }
    }

    public string GetLatestRates()
    {
        lock (_gate)
        {
            return _latestRates;
        }
    }
}
```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 進行任何結構重構前，必須先確保目標程式碼具備自動化單元測試保護網；缺少時須先補齊測試。
+ 重構必須以小步提交進行，每次提交前須通過建置並執行測試（如 `dotnet test`）。
+ 重構不得改變外部可觀察行為。下列 C# 變更看似只調整結構，實際會改變行為或公開契約，不得視為重構直接進行 :
  - `class` 改為 `record` : 相等性由參照比較改為值比較，`ToString()` 的輸出亦改變。
  - `class` 改為 `struct` : 指派與傳遞改為複製值。
  - 回傳已具現化的集合改為延遲執行的 `IEnumerable<T>` : 求值時機與次數改變。
  - 更改公開方法的參數名稱、選用參數的預設值，或 `public const` 的值 : 影響具名引數與已編譯的引用端。
  - 同步方法改為 `async` : 異常改為經由 `Task` 傳遞。

```csharp
// 步驟一：先為既有行為補齊測試並通過，提交
// 步驟二：抽出 CalculateTaxableAmount，執行測試，提交
// 步驟三：將稅率改為具名常數，執行測試，提交
public static class TaxCalculator
{
    private const decimal TaxRate = 0.05m;

    public static decimal CalculateTax(decimal subtotal, decimal discount) =>
        CalculateTaxableAmount(subtotal, discount) * TaxRate;

    private static decimal CalculateTaxableAmount(decimal subtotal, decimal discount) =>
        subtotal - discount;
}
```

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

+ 撰寫程式時必須落實安全編碼，包含輸出編碼與注入防禦；通過 CW-5.1 驗證的資料用於查詢、指令或輸出時，仍受本條約束。本條只規範語言與標準函式庫的寫法。
+ 輸出編碼 : 資料輸出至其他直譯情境前，須依該情境編碼。
  - HTML 內容使用 `HtmlEncoder`，JavaScript 字串使用 `JavaScriptEncoder`，URL 元件使用 `Uri.EscapeDataString` 或 `UrlEncoder`；不得以同一種編碼套用至所有情境。
  - JSON 與 XML 必須由 `JsonSerializer`、`Utf8JsonWriter`、`XmlWriter` 或 `XElement` 產生，不得以字串拼接。
+ 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
  - SQL 必須使用 `DbParameter` 傳入外部資料；不得以字串拼接、`string.Format` 或一般插補字串組成 `CommandText`。無法參數化的識別字（如排序欄位），必須由程式內的允許清單對應。
  - 啟動外部程序時，必須設定 `UseShellExecute = false`，並以 `ProcessStartInfo.ArgumentList` 逐項傳入引數，不得將外部資料拼接至 `Arguments` 或交由命令殼層執行。
  - 外部資料作為正規表示式中的文字時，必須以 `Regex.Escape` 處理。
  - 加嚴 : 不得以外部資料決定要載入或反序列化的型別；多型反序列化必須以 `[JsonDerivedType]` 列出允許的型別。

```csharp
public enum CustomerSort { Name, CreatedAt }

public sealed class CustomerDirectory(DbDataSource dataSource)
{
    private readonly DbDataSource _dataSource = dataSource;

    public async Task<string?> FindFirstNameAsync(
        string city, CustomerSort sort, CancellationToken cancellationToken)
    {
        await using var connection = await _dataSource.OpenConnectionAsync(cancellationToken);
        await using var command = connection.CreateCommand();

        // 插補的內容只來自 GetSortColumn 的允許清單，外部資料以參數傳入
        command.CommandText = $"SELECT name FROM customers WHERE city = @city ORDER BY {GetSortColumn(sort)}";
        AddTextParameter(command, "@city", city);

        return await command.ExecuteScalarAsync(cancellationToken) as string;
    }

    private static string GetSortColumn(CustomerSort sort) => sort switch
    {
        CustomerSort.Name => "name",
        CustomerSort.CreatedAt => "created_at",
        _ => throw new ArgumentOutOfRangeException(nameof(sort), sort, "未支援的排序欄位。"),
    };

    private static void AddTextParameter(DbCommand command, string name, string value)
    {
        var parameter = command.CreateParameter();
        parameter.ParameterName = name;
        parameter.DbType = DbType.String;
        parameter.Value = value;
        command.Parameters.Add(parameter);
    }
}

public static class CommentRenderer
{
    public static string RenderHtml(string comment) =>
        $"<p>{HtmlEncoder.Default.Encode(comment)}</p>";
}
```

```csharp
// 反例：外部資料成為 SQL 的一部分
command.CommandText = $"SELECT name FROM customers WHERE city = '{city}'";
```

## 設計模式

### CW-3.1 創建型模式（Creational）

將物件的建立與組裝集中於工廠、建造者或組裝處，使用端不需知道具體類別。

**引入時機**（適用於本章所有模式；其他條目只列編號，並寫明該模式對應的變化點）

+ [CW-3.4、SD-2.3、SD-2.6、AR-3] 應先寫出直接清晰的實作，不應為尚未出現的變化預先引入設計模式、介面或其他擴充點。
+ [CW-3.4、SD-2.3、AR-3] 「業務規則確實出現第二或第三種變體」與「導致既有程式碼頻繁修改」同時成立時，應重構引入對應的模式。
  - 預期、假設或「未來可能」出現的變體不計入。
  - 僅變體數量達到而既有程式碼未頻繁修改時，優先維持直接實作。
  - 「頻繁」的量化判準由規約決定。
+ [CW-3.4、SD-2.6、AR-3] 觸發條件成立前，高階模組可直接依賴 `sealed` 的具體類別，不應僅為滿足 SD-2.6 而為單一實作建立介面；成立後，應依 SD-2.6 引入抽象。
+ [CW-3.4] 所選模式應封裝已識別的變化點，並以重構既有實作的方式引入（重構程序見 CW-5.6）；變化點尚未明確時，優先維持直接實作。
+ C# 的語言構件（委派、`record`、`required` 成員、`event`、`Lazy<T>`）足以封裝變化點時，優先使用語言構件，不另建類別階層。

依據 :
+ 設計模式應用原理知識「CW-3.1 創建型模式」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」「AR-3 預留擴充 ⇄ 不預先抽象」
+ 設計模式應用原理知識「CW-3.1 創建型模式」 × 模組、元件與物件導向設計原理憲章「SD-2.3 OCP」「SD-2.6 DIP」「AR-3 預留擴充 ⇄ 不預先抽象」

#### Factory Method / Abstract Factory（工廠方法／抽象工廠）

+ 引入時機 [CW-3.4] :
  - Factory Method : 建立的產品種類已出現第二或第三種，且每次新增皆修改使用端的建立程式碼時引入。
  - Abstract Factory : 須一起使用的一組產品已出現第二或第三個家族，且每次新增家族皆修改多處建立程式碼時引入。
  - 成立前，直接以 `new` 或靜態工廠方法建立。
+ 寫法 :
  - 只需延遲建立單一產品時，以 `Func<TProduct>` 委派注入即可，不必為此建立創建者的繼承階層，亦符合 SD-2.10。
  - Abstract Factory 以介面宣告各產品的建立方法，每個家族由一個 `sealed` 類別實作，於組裝處選定。

```csharp
// 電子郵件、簡訊、推播三個家族已存在，且每次新增皆同時修改格式與長度檢查兩處建立程式碼
public interface IMessageFormatter { string Format(string recipientName, string body); }
public interface IMessageLimiter { bool IsWithinLimit(string message); }

public interface INotificationKit
{
    IMessageFormatter CreateFormatter();
    IMessageLimiter CreateLimiter();
}

public sealed class SmsNotificationKit : INotificationKit
{
    public IMessageFormatter CreateFormatter() => new SmsFormatter();
    public IMessageLimiter CreateLimiter() => new SmsLimiter();

    private sealed class SmsFormatter : IMessageFormatter
    {
        public string Format(string recipientName, string body) => $"{recipientName}: {body}";
    }

    private sealed class SmsLimiter : IMessageLimiter
    {
        private const int MaxLength = 70;

        public bool IsWithinLimit(string message) => message.Length <= MaxLength;
    }
}

// 使用端只依賴抽象，同一工廠建立的產品同屬一個家族
public sealed class NotificationComposer(INotificationKit kit)
{
    private readonly IMessageFormatter _formatter = kit.CreateFormatter();
    private readonly IMessageLimiter _limiter = kit.CreateLimiter();

    // 超過長度限制時回傳 null
    public string? Compose(string recipientName, string body)
    {
        var message = _formatter.Format(recipientName, body);
        return _limiter.IsWithinLimit(message) ? message : null;
    }
}
```

依據 : 設計模式應用原理知識「CW-3.1 Factory Method / Abstract Factory」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Builder（建造者）

+ 引入時機 [CW-3.4] : 同一物件的組裝步驟或選填組合已出現第二或第三種，且每次新增皆修改多處組裝程式碼，而物件初始設定式無法表達分步收集與最終檢查時引入。成立前，以 `required` 與 `init` 屬性搭配物件初始設定式建立。
+ 寫法 :
  - 只有選填參數眾多時，`required` 與 `init` 屬性已提供具名與可省略的指定方式，不需要 Builder。
  - Builder 的可變狀態為 `private`；設定方法回傳 `this`；`Build()` 檢查跨欄位的不變條件後，一次產生不可變物件。
  - 目標型別的建構子不公開時，以巢狀的 Builder 存取。

```csharp
// 日報、月報與稽核報表三種組裝方式已存在，條件由多個步驟逐一加入
public sealed record ReportQuery
{
    private ReportQuery() { }

    public required DateOnly From { get; init; }
    public required DateOnly To { get; init; }
    public required ImmutableArray<string> Columns { get; init; }

    public sealed class Builder
    {
        private readonly ImmutableArray<string>.Builder _columns = ImmutableArray.CreateBuilder<string>();
        private DateOnly? _from;
        private DateOnly? _to;

        public Builder SetPeriod(DateOnly from, DateOnly to)
        {
            _from = from;
            _to = to;
            return this;
        }

        public Builder AddColumn(string column)
        {
            ArgumentException.ThrowIfNullOrWhiteSpace(column);
            _columns.Add(column);
            return this;
        }

        public ReportQuery Build()
        {
            if (_from is not { } from || _to is not { } to)
            {
                throw new InvalidOperationException("尚未設定查詢期間。");
            }

            if (from > to)
            {
                throw new InvalidOperationException("查詢期間的起日不得晚於迄日。");
            }

            if (_columns.Count == 0)
            {
                throw new InvalidOperationException("至少須指定一個欄位。");
            }

            return new ReportQuery { From = from, To = to, Columns = _columns.ToImmutable() };
        }
    }
}
```

依據 : 設計模式應用原理知識「CW-3.1 Builder」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Singleton（單例）

+ 引入時機 [CW-3.4] : 同一共享資源已於第二或第三處重複建立，且建立或設定方式的變更須逐處修改時，將其收斂為單一實例。成立前，由使用端直接建立。
+ 寫法 :
  - 唯一性由組裝處維持 : 於程式進入點建立一個實例，經建構子傳入各使用端（SD-2.6）；類別本身不提供靜態的 `Instance` 存取點。
  - 單一實例為不可變物件，或自身符合 CW-5.5；內容不可變時，多執行緒可直接共享。
  - 需要延遲建立時，以 `Lazy<T>` 持有，其預設模式保證只建立一次；不自行撰寫雙重檢查鎖定。
  - 實例為 `IDisposable` 時，由建立它的組裝處釋放（CW-5.4）。

```csharp
public sealed class CurrencyCatalog(IEnumerable<KeyValuePair<string, int>> decimalPlacesByCode)
{
    private readonly FrozenDictionary<string, int> _decimalPlacesByCode =
        decimalPlacesByCode.ToFrozenDictionary(StringComparer.Ordinal);

    // 查無幣別時回傳 null
    public int? FindDecimalPlaces(string currencyCode) =>
        _decimalPlacesByCode.TryGetValue(currencyCode, out var decimalPlaces) ? decimalPlaces : null;
}

// 組裝處：建立一次，傳入各使用端
var catalog = new CurrencyCatalog([new("TWD", 0), new("USD", 2)]);
var invoiceFormatter = new InvoiceFormatter(catalog);
var refundFormatter = new RefundFormatter(catalog);
```

依據 : 設計模式應用原理知識「CW-3.1 Singleton」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

### CW-3.2 結構型模式（Structural）

以包裝物件持有並轉送請求，在不修改既有類別的前提下轉換介面、增添職責或控制存取。

+ 引入時機 : 適用 CW-3.4、SD-2.3、SD-2.6、AR-3，見 CW-3.1；各模式對應的變化點如下列條目所述。
+ 包裝物件應以組合方式持有被包裝物件，並遵守 SD-2.4、SD-2.10。

依據 :
+ 設計模式應用原理知識「CW-3.2 結構型模式」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」
+ 設計模式應用原理知識「CW-3.2 結構型模式」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP」「SD-2.10 組合優於繼承」

#### Adapter（轉接器）

+ 引入時機 [CW-3.4] : 相同用途但介面不同的外部類別已出現第二或第三個，且每次新增皆修改使用端的轉換程式碼時引入。成立前，於邊界以一個私有方法直接轉換。
+ 寫法 :
  - 採物件轉接器，以 `private readonly` 欄位持有被轉接物件；C# 不支援類別多重繼承，類別轉接器只能以繼承一個類別並實作介面的方式表達。
  - 目標介面以內部領域用語定義，不暴露外部型別；外部異常於轉接器內轉換為介面契約所列的異常（SD-2.4、CW-5.2）。

```csharp
// 三家物流商的用戶端介面各不相同，且每次新增皆修改運費查詢的轉換程式碼
public sealed class FreightUnavailableException(string carrier, Exception innerException)
    : Exception($"物流商 {carrier} 無法提供運費。", innerException);

public interface IFreightQuoter
{
    /// <summary>查詢運費，單位為新台幣元。</summary>
    /// <exception cref="FreightUnavailableException">物流商無法回應。</exception>
    Task<decimal> QuoteAsync(decimal weightInKilograms, CancellationToken cancellationToken);
}

// SwiftClient 為第三方類別：以公克計重，回傳以分為單位的金額，失敗時拋出 HttpRequestException
public sealed class SwiftFreightAdapter(SwiftClient client) : IFreightQuoter
{
    private const string CarrierName = "Swift";
    private const int GramsPerKilogram = 1000;
    private const decimal CentsPerDollar = 100m;

    private readonly SwiftClient _client = client;

    public async Task<decimal> QuoteAsync(decimal weightInKilograms, CancellationToken cancellationToken)
    {
        var weightInGrams = (int)decimal.Ceiling(weightInKilograms * GramsPerKilogram);
        try
        {
            var feeInCents = await _client.GetFeeInCentsAsync(weightInGrams, cancellationToken);
            return feeInCents / CentsPerDollar;
        }
        catch (HttpRequestException exception)
        {
            throw new FreightUnavailableException(CarrierName, exception);
        }
    }
}
```

依據 : 設計模式應用原理知識「CW-3.2 Adapter」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Decorator（裝飾者）

+ 引入時機 [CW-3.4] : 同一介面的附加職責（如快取、計時、重試）已出現第二或第三種組合，且每次增減皆修改既有類別時引入。成立前，直接寫於該類別或呼叫處。
+ 寫法 :
  - 裝飾者實作與被裝飾物件相同的介面，並以建構子接收該介面；每個裝飾者只附加一項職責（SD-2.2）。
  - 疊加順序會影響行為，於組裝處集中決定。
  - C# 沒有語言層級的自動委派，介面的每個成員都需明確轉送；成員過多時先依 SD-2.5 拆分介面。

```csharp
// 計時、快取、兩者並用三種組合已存在，且每次增減皆修改匯率查詢類別
public interface IExchangeRateSource
{
    /// <exception cref="HttpRequestException">匯率服務無法存取。</exception>
    Task<decimal> GetRateAsync(string currencyCode, CancellationToken cancellationToken);
}

public sealed class CachedExchangeRateSource(IExchangeRateSource inner) : IExchangeRateSource
{
    private readonly IExchangeRateSource _inner = inner;
    private readonly ConcurrentDictionary<string, decimal> _rateByCode = new(StringComparer.Ordinal);

    public async Task<decimal> GetRateAsync(string currencyCode, CancellationToken cancellationToken)
    {
        if (_rateByCode.TryGetValue(currencyCode, out var cachedRate))
        {
            return cachedRate;
        }

        var rate = await _inner.GetRateAsync(currencyCode, cancellationToken);

        // 同時查詢時可能重複取得匯率，但只保留先寫入的值，使所有呼叫端得到相同結果
        return _rateByCode.GetOrAdd(currencyCode, rate);
    }
}

public sealed class TimedExchangeRateSource(IExchangeRateSource inner, TimeProvider clock) : IExchangeRateSource
{
    private readonly IExchangeRateSource _inner = inner;
    private readonly TimeProvider _clock = clock;

    public async Task<decimal> GetRateAsync(string currencyCode, CancellationToken cancellationToken)
    {
        var startedAt = _clock.GetTimestamp();
        var rate = await _inner.GetRateAsync(currencyCode, cancellationToken);
        Trace.TraceInformation($"GetRate {currencyCode}: {_clock.GetElapsedTime(startedAt)}");

        return rate;
    }
}

// 組裝處：只計時實際對外的查詢
var rateSource = new CachedExchangeRateSource(
    new TimedExchangeRateSource(new HttpExchangeRateSource(httpClient), TimeProvider.System));
```

依據 : 設計模式應用原理知識「CW-3.2 Decorator」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Facade（外觀）

+ 引入時機 [CW-3.4] : 對同一組子系統類別的協調步驟已出現第二或第三個使用端，且步驟變更須逐一修改各使用端時引入。成立前，由唯一的使用端直接協調。
+ 寫法 :
  - Facade 為 `public sealed` 類別，子系統類別為 `internal`，使組件外部只能經由 Facade 使用子系統。
  - 公開類別的主要建構子為公開，不能接收 `internal` 型別的參數；改以 `internal` 建構子接收。
  - Facade 只串接流程（CW-2.1），不收納子系統的業務規則；只有單一實作時不建立對應介面。

```csharp
// 網站結帳、門市結帳與訂閱續約三個使用端已重複相同的協調步驟
public sealed record CheckoutRequest(string Sku, int Quantity, decimal Amount);

public enum CheckoutOutcome { Accepted, OutOfStock }

public sealed class CheckoutFacade
{
    private readonly InventoryLedger _inventory;
    private readonly PaymentRecorder _payments;

    internal CheckoutFacade(InventoryLedger inventory, PaymentRecorder payments)
    {
        _inventory = inventory;
        _payments = payments;
    }

    public async Task<CheckoutOutcome> CheckOutAsync(
        CheckoutRequest request, CancellationToken cancellationToken)
    {
        var isReserved = await _inventory.TryReserveAsync(request.Sku, request.Quantity, cancellationToken);
        if (!isReserved)
        {
            return CheckoutOutcome.OutOfStock;
        }

        await _payments.RecordAsync(request.Amount, cancellationToken);
        return CheckoutOutcome.Accepted;
    }
}
```

依據 : 設計模式應用原理知識「CW-3.2 Facade」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Proxy（代理）

+ 引入時機 [CW-3.4] : 對同一物件的存取控制（如延遲建立、權限檢查、遠端存取）已於第二或第三處重複，且控制規則變更須逐處修改時引入。成立前，於呼叫處直接控制。
+ 寫法 :
  - 代理與真實物件實作相同介面；代理可能拋出的異常（如拒絕存取）須列於介面契約（SD-2.4）。
  - 虛擬代理以 `Lazy<T>` 延遲建立。以委派建立的 `Lazy<T>` 預設會保存建立時的異常並於之後重複拋出；需要重試時改用 `LazyThreadSafetyMode.PublicationOnly`，此模式可能重複執行建立委派。
  - 介面成員眾多且控制邏輯一致時，標準函式庫的 `DispatchProxy` 可產生動態代理，但錯誤由編譯期延後至執行期。

```csharp
public sealed record Product(string Sku, string Name);

// 本機、遠端與封存三種目錄皆已存在，且三處使用端重複相同的延遲載入程式碼
public interface IProductCatalog
{
    /// <summary>查詢商品；查無商品時回傳 null。</summary>
    /// <exception cref="IOException">目錄來源無法讀取。</exception>
    Product? FindProduct(string sku);
}

public sealed class LazyProductCatalog(Func<IProductCatalog> loadCatalog) : IProductCatalog
{
    private readonly Lazy<IProductCatalog> _catalog = new(loadCatalog);

    public Product? FindProduct(string sku) => _catalog.Value.FindProduct(sku);
}
```

依據 : 設計模式應用原理知識「CW-3.2 Proxy」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

### CW-3.3 行為型模式（Behavioral）

將條件分支所選擇的行為、狀態轉移、通知或請求封裝為獨立的物件或委派。

+ 引入時機 : 適用 CW-3.4、SD-2.3、SD-2.6、AR-3，見 CW-3.1；各模式對應的變化點如下列條目所述。
+ 種類固定且未頻繁修改的分支，優先維持 `switch` 運算式，不改寫為類別階層。

依據 :
+ 設計模式應用原理知識「CW-3.3 行為型模式」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Strategy（策略）

+ 引入時機 [CW-3.4] : 同一演算法已出現第二或第三種變體，且每次新增皆修改同一段條件分支時引入。成立前，以單一方法或 `switch` 運算式直接實作。
+ 寫法 :
  - 策略只有單一操作且不需自身狀態時，以 `Func<>` 或具名委派表示；含多個操作、需要相依物件或需要記錄名稱時，以介面與 `sealed` 類別表示。
  - 依鍵值選擇策略時，以 `FrozenDictionary<TKey, TValue>` 對應，並由組裝處傳入。

```csharp
public enum CustomerTier { Standard, Silver, Gold }

// 三種計價規則已存在，且每次新增皆修改同一段計價分支
public delegate decimal PricingRule(decimal subtotal);

public static class PricingRules
{
    private const decimal SilverRatio = 0.95m;
    private const decimal GoldRatio = 0.9m;

    public static decimal ApplyStandard(decimal subtotal) => subtotal;
    public static decimal ApplySilver(decimal subtotal) => subtotal * SilverRatio;
    public static decimal ApplyGold(decimal subtotal) => subtotal * GoldRatio;
}

public sealed class PriceCalculator(IReadOnlyDictionary<CustomerTier, PricingRule> ruleByTier)
{
    private readonly FrozenDictionary<CustomerTier, PricingRule> _ruleByTier = ruleByTier.ToFrozenDictionary();

    public decimal CalculatePrice(CustomerTier tier, decimal subtotal)
    {
        if (!_ruleByTier.TryGetValue(tier, out var applyRule))
        {
            throw new ArgumentOutOfRangeException(nameof(tier), tier, "未設定此等級的計價規則。");
        }

        return applyRule(subtotal);
    }
}

// 組裝處：新增規則時只增加對應項目
var calculator = new PriceCalculator(new Dictionary<CustomerTier, PricingRule>
{
    [CustomerTier.Standard] = PricingRules.ApplyStandard,
    [CustomerTier.Silver] = PricingRules.ApplySilver,
    [CustomerTier.Gold] = PricingRules.ApplyGold,
});
```

依據 : 設計模式應用原理知識「CW-3.3 Strategy」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### State（狀態）

+ 引入時機 [CW-3.4] : 依狀態值分支的行為已出現第二或第三種狀態，且每次新增狀態皆修改多個操作中的相同分支時引入。成立前，以 `enum` 搭配 `switch` 運算式表達。
+ 寫法 :
  - 狀態以介面與 `sealed` 類別或 `sealed record` 表示，轉移方法回傳下一個狀態，由持有者替換目前狀態。
  - 不含資料的狀態以 `static readonly` 實例共享；其內容不可變，不形成共享可變狀態。
  - 對目前狀態不適用的操作，其行為寫於介面契約（SD-2.4），不以異常表達可預期的分支（CW-5.3）。

```csharp
// 草稿、審查中、已發布三種狀態已存在，且每次新增皆同時修改送出與退回的分支
public interface IArticleState
{
    /// <summary>送往下一階段；沒有下一階段時回傳目前狀態。</summary>
    IArticleState Submit();

    /// <summary>退回草稿；不可退回時回傳目前狀態。</summary>
    IArticleState Reject();
}

public sealed class DraftState : IArticleState
{
    public static readonly DraftState Shared = new();
    private DraftState() { }

    public IArticleState Submit() => InReviewState.Shared;
    public IArticleState Reject() => this;
}

public sealed class InReviewState : IArticleState
{
    public static readonly InReviewState Shared = new();
    private InReviewState() { }

    public IArticleState Submit() => PublishedState.Shared;
    public IArticleState Reject() => DraftState.Shared;
}

public sealed class PublishedState : IArticleState
{
    public static readonly PublishedState Shared = new();
    private PublishedState() { }

    public IArticleState Submit() => this;
    public IArticleState Reject() => this;
}

public sealed class Article
{
    private IArticleState _state = DraftState.Shared;

    public void Submit() => _state = _state.Submit();
    public void Reject() => _state = _state.Reject();
}
```

依據 : 設計模式應用原理知識「CW-3.3 State」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Observer（觀察者）

+ 引入時機 [CW-3.4] : 對同一變化作出反應的對象已出現第二或第三個，且每次新增皆修改變化來源的程式碼時引入。成立前，由變化來源或其呼叫端直接呼叫。
+ 寫法 :
  - 同一程序內的同步通知以 `event EventHandler<TEventArgs>` 表達，事件資料為不可變型別；連續資料流改用「響應式」條目的寫法。
  - 以 `?.Invoke` 引發事件；引發時不持有鎖（CW-5.5）。
  - 觀察者會被來源持續參照；訂閱者實作 `IDisposable`，並於 `Dispose` 以 `-=` 取消訂閱（CW-5.4）。以 lambda 訂閱時無法以另一個 lambda 取消，因此使用具名方法。
  - 任一處理常式拋出異常時，其後的處理常式不會執行，異常傳回引發端；處理常式依 CW-5.2 處理自身的異常。

```csharp
public sealed record StockLevelChange(string Sku, int Quantity);

// 補貨、報表與看板三個接收者已存在，且每次新增皆修改庫存類別
public sealed class StockLevel(string sku)
{
    private readonly string _sku = sku;
    private int _quantity;

    public event EventHandler<StockLevelChange>? StockLevelChanged;

    public void SetQuantity(int quantity)
    {
        ArgumentOutOfRangeException.ThrowIfNegative(quantity);
        if (quantity == _quantity)
        {
            return;
        }

        _quantity = quantity;
        StockLevelChanged?.Invoke(this, new StockLevelChange(_sku, quantity));
    }
}

public sealed class RestockPlanner : IDisposable
{
    private const int RestockThreshold = 10;

    private readonly StockLevel _stockLevel;
    private readonly Queue<string> _skusToRestock = new();

    public RestockPlanner(StockLevel stockLevel)
    {
        _stockLevel = stockLevel;
        _stockLevel.StockLevelChanged += HandleStockLevelChanged;
    }

    public void Dispose() => _stockLevel.StockLevelChanged -= HandleStockLevelChanged;

    private void HandleStockLevelChanged(object? sender, StockLevelChange change)
    {
        if (change.Quantity < RestockThreshold)
        {
            _skusToRestock.Enqueue(change.Sku);
        }
    }
}
```

依據 : 設計模式應用原理知識「CW-3.3 Observer」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Command（命令）

+ 引入時機 [CW-3.4] : 需要排隊、記錄或撤銷的請求已出現第二或第三種，且每次新增皆修改發出端的分支時引入。成立前，直接呼叫執行者的方法。
+ 寫法 :
  - 不需撤銷的命令以 `Action` 或 `Func<CancellationToken, Task>` 委派表示。
  - 需要撤銷時，以介面宣告執行與撤銷，由命令保存撤銷所需的狀態。
  - 命令需要保存或跨程序傳送時，以不可變的 `record` 表示請求資料，執行邏輯置於處理者。

```csharp
// 插入、刪除與取代三種可撤銷的編輯已存在，且每次新增皆修改編輯器的分支
public interface IEditCommand
{
    void Execute();

    /// <summary>還原 Execute 的結果；只在 Execute 之後呼叫一次。</summary>
    void Undo();
}

public sealed record Insertion(int Position, string Text);

public sealed class InsertTextCommand(StringBuilder buffer, Insertion insertion) : IEditCommand
{
    private readonly StringBuilder _buffer = buffer;
    private readonly Insertion _insertion = insertion;

    public void Execute() => _buffer.Insert(_insertion.Position, _insertion.Text);
    public void Undo() => _buffer.Remove(_insertion.Position, _insertion.Text.Length);
}

public sealed class EditHistory
{
    private readonly Stack<IEditCommand> _executedCommands = new();

    public void Execute(IEditCommand command)
    {
        command.Execute();
        _executedCommands.Push(command);
    }

    // 沒有可撤銷的命令時回傳 false
    public bool TryUndo()
    {
        if (!_executedCommands.TryPop(out var command))
        {
            return false;
        }

        command.Undo();
        return true;
    }
}
```

依據 : 設計模式應用原理知識「CW-3.3 Command」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Template Method（模板方法）

+ 引入時機 [CW-3.4] : 步驟順序相同、個別步驟不同的流程已出現第二或第三種，且共同步驟的變更須逐一修改各流程時引入。成立前，各流程直接實作。
+ 寫法 :
  - 依 SD-2.10，應優先以組合表達 : 骨架為 `sealed` 類別，可變步驟由介面或委派傳入。
  - 步驟須與骨架共用受保護的狀態而不宜以參數傳遞時，才採繼承形式 : 基底為 `abstract` 類別，骨架方法不加 `virtual`，步驟為 `protected abstract`，掛鉤為 `protected virtual`，子類別為 `sealed` 且遵守 SD-2.4。
  - 基底建構子不呼叫 `virtual` 或 `abstract` 成員，因為此時子類別的建構子主體尚未執行。

```csharp
// CSV、定寬與鍵值三種匯入流程已存在，讀取與略過空行的步驟相同，只有單行解析不同
public sealed record ImportedRow(string Key, string Value);

public interface ILineParser
{
    /// <summary>解析單行；格式不符時回傳 null。</summary>
    ImportedRow? Parse(string line);
}

public sealed class KeyValueLineParser : ILineParser
{
    private const char Separator = '=';

    public ImportedRow? Parse(string line)
    {
        var separatorIndex = line.IndexOf(Separator);
        return separatorIndex > 0
            ? new ImportedRow(line[..separatorIndex], line[(separatorIndex + 1)..])
            : null;
    }
}

// 骨架：固定步驟順序，可變步驟由組合傳入
public sealed class RowImporter(ILineParser parser)
{
    private readonly ILineParser _parser = parser;

    public ImmutableArray<ImportedRow> Import(TextReader reader)
    {
        ArgumentNullException.ThrowIfNull(reader);

        var rows = ImmutableArray.CreateBuilder<ImportedRow>();
        while (reader.ReadLine() is { } line)
        {
            if (string.IsNullOrWhiteSpace(line))
            {
                continue;
            }

            rows.Add(ParseRequired(line));
        }

        return rows.ToImmutable();
    }

    private ImportedRow ParseRequired(string line) =>
        _parser.Parse(line) ?? throw new InvalidInputException($"無法解析的資料列，長度為 {line.Length}。");
}
```

依據 :
+ 設計模式應用原理知識「CW-3.3 Template Method」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」
+ 設計模式應用原理知識「CW-3.3 Template Method」 × 模組、元件與物件導向設計原理憲章「SD-2.10 組合優於繼承」

## 治理

+ 效力 : 本指南依所列憲章展開；同一事項另有規約規範時，以規約為準；本指南未規範的事項，依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目與細則，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離本指南強度為應的要求時，須說明衝突與理由，並於規約中制定規範；標示為可選手法者可自行取捨，無須說明。
+ 修訂 : 修訂須經開發人員確認，並記錄變更內容。所依據的憲章或知識文件修訂時，須重新生成本指南，並重跑依本指南展開的規約與其後的程式撰寫。
+ 版本控制 : 版本號依語意版本控制遞增 :
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更，包含更換語言版本而使既有要求不再成立。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其展開未經說明不偏離本指南；撰寫程式與審查變更時，逐條核對適用的要求，並優先核對標示 `NON-NEGOTIABLE` 者。
+ 版本紀錄 :
  - 1.0.0 : 初版。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。

**Version**: 1.0.1 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
