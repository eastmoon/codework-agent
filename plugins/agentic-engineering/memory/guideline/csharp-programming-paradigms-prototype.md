# C# 語言範式指南（原型）

+ 依據 : 模組、元件與物件導向設計原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 軟體設計原則與程式設計範式知識

## 適用等級

+ 等級 : 原型。
+ 用途 : 驗證想法與一次性腳本，以最直接的寫法完成功能。
+ 選用 : 同一次產出只指定一個等級，不同時指定其他等級的 C# 語言範式指南；專案可存放多個等級。
+ 語言版本 : C# 14；範例使用的標準函式庫以對應的 .NET 10 為準。
+ 不採用的條目 :
  - SD-2.1、SD-2.2、SD-2.3、SD-2.5、SD-2.6、SD-2.10、SD-2.11
  - CW-1.1、CW-1.2、CW-1.3、CW-1.4、CW-1.5、CW-1.6
  - CW-2.1、CW-2.2、CW-2.3、CW-2.4
  - CW-3.4
  - CW-5.3
  - CW-5.5 除細則「持有鎖期間的 I/O」以外的內容
+ 不採用的理由 : 程式生命週期短，結構與可讀性的投入難以回收。
+ 內容種類 :
  - 「實踐」描述 C# 的慣用寫法，不具約束力。
  - 「要求」來自憲章，標示 `NON-NEGOTIABLE` 者在原型等級同樣不得放寬。

## 範式

C# 是多範式語言，同一支程式可混用下列範式。原型以命令式為起點，其餘範式在能讓寫法更短時採用。

### 命令式（Imperative）

以陳述序列逐步改變狀態，是原型最直接的寫法。

實踐：

+ 程式進入點 : 以最上層陳述式（top-level statements）撰寫，不另建 `Program` 類別；結束代碼以 `return` 傳回。
+ 可變狀態 : 以區域變數與 `List<T>`、`Dictionary<TKey, TValue>` 累計結果；狀態留在區域範圍，少用 `static` 欄位。
+ 控制流程 : 走訪以 `foreach` 為主，需要索引時用 `for`；依值選擇結果時用 `switch` 運算式，依值執行步驟時用 `switch` 陳述式。
+ 程序抽象 : 重複的步驟抽成區域函式；不使用外部變數的區域函式標為 `static`，編譯器即會擋下意外的捕捉。
+ 簡潔語法 : 集合以集合運算式 `[...]` 建立；目標可能為 `null` 時，C# 14 可用 `target?.Property = value` 取代 `if` 判斷。

```csharp
(string Item, int Count)[] sales = [("apple", 3), ("pear", 5), ("apple", 4)];
Dictionary<string, int> totals = new();

foreach ((string item, int count) in sales)
{
    totals[item] = totals.GetValueOrDefault(item) + count;
}

foreach ((string item, int total) in totals)
{
    Console.WriteLine($"{item}: {total} ({Grade(total)})");
}

static string Grade(int total) => total switch
{
    >= 6 => "high",
    >= 3 => "medium",
    _ => "low",
};
```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 程式設計範式：命令式」

### 物件導向（Object-Oriented Programming, OOP）

以物件結合狀態與行為。原型中，當一組狀態需要隨行為一起維持不變條件，或同一呼叫端要面對多種實作時，採用此範式。

要求：

+ SD-2.4 LSP（里氏替換原則）（NON-NEGOTIABLE） : 子型別必須能完全替換其父型別，不得破壞程式原有的行為語意；類別繼承與介面實作皆適用。
  - 前置條件 : `override` 或介面實作不得拒絕父型別契約接受的引數；參數為 `string?` 時，不得改為 `string`（編譯器警告：覆寫為 CS8765，介面實作為 CS8767），也不得在內部對其拋出 `ArgumentNullException`。
  - 後置條件 : 回傳值不得超出父型別契約保證的範圍；回傳 `string` 時，不得改為 `string?`（編譯器警告：覆寫為 CS8764，介面實作為 CS8766），也不得以 `null!` 規避警告。
  - 異常 : 不得拋出父型別契約未涵蓋的異常；不得以 `NotImplementedException` 或 `NotSupportedException` 填補無法支援的成員，除非契約已載明該異常。
  - 成員隱藏 : 不得以 `new` 修飾詞隱藏父型別成員來改變行為；透過父型別參考呼叫時仍會執行父型別的版本，兩種參考的行為因此不一致。
  - 理由 : 呼叫端依父型別的契約撰寫；子型別違反契約時，呼叫端會在不知情的情況下取得錯誤的行為。

實踐：

+ 封裝 : 狀態放在 `private` 欄位，對外以屬性與方法存取。存取子需要檢查時，以 C# 14 的 `field` 關鍵字取用編譯器產生的支援欄位，不另外宣告欄位。
+ 建構 : 以主要建構函式（primary constructor）接收相依物件，省去欄位指派。
+ 繼承 : 不打算被繼承的類別標為 `sealed`；只有行為契約而沒有共用實作時，用 `interface`。
+ 多型 : 子型別多型用介面或 `virtual`/`override`，參數多型用泛型，特設多型用方法多載。
+ 擴充成員 : 以 C# 14 的 `extension` 區塊為無法修改的型別加上方法或屬性；擴充成員依編譯期型別繫結，不參與動態分派。
+ 原型式物件的替代寫法 : C# 以類別定義結構，沒有由既有物件複製產生新物件的原型機制；替代寫法是 `record` 的 `with` 運算式，由既有實例複製並改寫部分屬性。`with` 為淺層複製，參考型別的成員由新舊實例共用。

```csharp
IDiscount[] discounts = [new PercentOff(0.1m), new FixedOff(30m)];

foreach (IDiscount discount in discounts)
{
    Console.WriteLine(discount.Apply(20m));
}

interface IDiscount
{
    // 契約：amount 為 0 以上的任意值；回傳值介於 0 與 amount 之間；不拋出異常。
    decimal Apply(decimal amount);
}

sealed class PercentOff(decimal rate) : IDiscount
{
    private readonly decimal _rate = rate is >= 0m and <= 1m
        ? rate
        : throw new ArgumentOutOfRangeException(nameof(rate), rate, "折扣率的範圍為 0～1");

    public decimal Apply(decimal amount) => amount * (1 - _rate);
}

sealed class FixedOff(decimal value) : IDiscount
{
    private readonly decimal _value = value >= 0m
        ? value
        : throw new ArgumentOutOfRangeException(nameof(value), value, "折抵金額的範圍為 0 以上");

    // 折抵超過原價時回傳 0，維持契約的回傳範圍。
    public decimal Apply(decimal amount) => Math.Max(0m, amount - _value);
}
```

反例：

```csharp
sealed class MinimumSpendOff : IDiscount
{
    // 違反 SD-2.4：加嚴前置條件，並拋出契約未涵蓋的異常。
    public decimal Apply(decimal amount) =>
        amount >= 100m ? amount - 10m : throw new InvalidOperationException("未達低消");
}
```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 程式設計範式：物件導向」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

### 函數式（Functional Programming, FP）

以函數的求值與組合描述計算。原型中的資料篩選、轉換與彙總，以 LINQ 撰寫通常比迴圈短。

要求：

+ SD-2.4（NON-NEGOTIABLE），適用於 `record` 的繼承。

實踐：

+ 純函數 : 計算寫成只依賴參數的 `static` 方法或 `static` lambda；`static` 只禁止捕捉區域變數與 `this`，仍可存取靜態成員，純粹性由撰寫者維持。
+ 不可變性 : 資料以位置式 `record` 或 `readonly record struct` 表達，變更以 `with` 產生新值。`record` 的不可變性僅及於屬性本身；屬性為 `List<T>` 時內容仍可改變，需要不可變集合時用 `ImmutableArray<T>`。
+ 高階函數 : map、filter、reduce 對應 LINQ 的 `Select`、`Where`、`Aggregate`；加總、計數等常見彙總直接用 `Sum`、`Count`。
+ 惰性求值 : LINQ 查詢在列舉時才執行，每次列舉重新計算；結果要重複使用時，以 `ToList()` 或 `ToArray()` 固定。
+ 無副作用 : 讀檔、網路與輸出留在程式的最外層，中間的計算只接收與回傳資料；LINQ 的 lambda 內不修改外部變數。
+ 柯里化的替代寫法 : C# 沒有自動柯里化，以回傳 lambda 的 lambda 表達，例如 `Func<decimal, Func<decimal, decimal>>`。
+ 函數組合的替代寫法 : C# 沒有內建的組合運算子，以方法鏈或 `x => g(f(x))` 表達。
+ 單子的替代寫法 : C# 沒有通用的單子抽象，以個別型別的既有語法表達：可能缺值用 `T?` 搭配 `?.` 與 `??`，非同步用 `Task<T>` 搭配 `await`，序列用 `SelectMany`。
+ 遞迴 : C# 編譯器不保證尾端呼叫最佳化，深度隨資料量增加的遞迴改寫為迴圈。

```csharp
Order[] orders = [new("A", 3, 20m), new("B", 1, 50m), new("A", 2, 20m)];

Func<decimal, Func<decimal, decimal>> addTax = static rate => amount => amount * (1 + rate);
Func<decimal, decimal> withSalesTax = addTax(0.05m);

SkuTotal[] totals = Summarize(orders)
    .Select(total => total with { Amount = withSalesTax(total.Amount) })
    .ToArray();

foreach (SkuTotal total in totals)
{
    Console.WriteLine(total);
}

static IEnumerable<SkuTotal> Summarize(IEnumerable<Order> orders) =>
    orders
        .Where(static order => order.Quantity > 1)
        .GroupBy(static order => order.Sku)
        .Select(static group => new SkuTotal(group.Key, group.Sum(static order => order.Quantity * order.Price)));

sealed record Order(string Sku, int Quantity, decimal Price);

sealed record SkuTotal(string Sku, decimal Amount);
```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 程式設計範式：函數式」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

### 響應式（Reactive）

以資料流與變化傳播描述計算。原型中只有持續到達的事件或資料才用得上；一次取得的資料以命令式或函數式處理較直接。

要求：

+ SD-2.4（NON-NEGOTIABLE），適用於自行實作的 `IAsyncEnumerable<T>`、`IObservable<T>` 與 `IObserver<T>`。

實踐：

+ 資料流 : 以 `IAsyncEnumerable<T>` 表達非同步序列，由含 `yield return` 的 `async` 方法產生、以 `await foreach` 消費。這是拉取式的序列，元素於可用時才交給消費者，寫法與一般迴圈相同。
+ 訂閱與推送 : 簡單的通知用 `event`；來源與消費者速度不同時，用 `System.Threading.Channels` 的 `Channel<T>`，生產端寫入、消費端以 `ReadAllAsync()` 讀取。標準函式庫只提供 `IObservable<T>` 與 `IObserver<T>` 介面，不含運算子。
+ 運算子組合 : .NET 10 的標準函式庫為 `IAsyncEnumerable<T>` 提供 `Where`、`Select` 等 LINQ 運算子，可直接串接。
+ merge 的替代寫法 : 標準函式庫沒有對應運算子，由多個生產者寫入同一個 `Channel<T>`，全部完成後再呼叫 `Complete()`。
+ debounce 的替代寫法 : 標準函式庫沒有對應運算子，每次事件到達時以 `System.Threading.Timer` 的 `Change` 重設到期時間，到期時才處理最後一個值。
+ 排程器的替代寫法 : 以 `Task.Run` 將處理排入執行緒集區，取代響應式函式庫的 Scheduler。
+ 背壓 : `Channel.CreateBounded<T>` 搭配 `BoundedChannelFullMode.Wait`，緩衝區滿時 `WriteAsync` 會等待，生產端隨之放慢。
+ 熱流與冷流 : `async` 迭代器每次列舉都重新執行，屬冷流；`event` 不論有無訂閱者都會發生，屬熱流。`Channel<T>` 的每個元素只交給一個讀取者，不做廣播。
+ 提早結束 : 消費端可能中途停止時，以同一個 `CancellationToken` 通知生產端，避免生產端停在已滿的緩衝區。

```csharp
using System.Threading.Channels;

Channel<int> channel = Channel.CreateBounded<int>(
    new BoundedChannelOptions(8) { FullMode = BoundedChannelFullMode.Wait });

Task producer = ProduceAsync(channel.Writer);

IAsyncEnumerable<int> readings = channel.Reader.ReadAllAsync()
    .Where(static value => value % 2 == 0)
    .Select(static value => value * 10);

await foreach (int reading in readings)
{
    Console.WriteLine(reading);
}

await producer;

static async Task ProduceAsync(ChannelWriter<int> writer)
{
    try
    {
        for (int i = 0; i < 20; i++)
        {
            await writer.WriteAsync(i);
        }

        writer.Complete();
    }
    catch (Exception ex)
    {
        writer.Complete(ex); // 讓消費端收到同一個錯誤，而不是無限等待。
        throw;
    }
}
```

依據 : 軟體設計原則與程式設計範式知識「SE-1.1 程式設計範式：響應式」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

## 安全底線

本章條目來自防禦性編程、錯誤處理與資源安全原理憲章，全部為 `NON-NEGOTIABLE`，一次性腳本同樣適用。

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 驗證位置 : 所有外部輸入必須在進入程式的位置驗證，通過後才能指派給內部狀態。C# 程式的外部輸入包含 `args`、`Console.ReadLine()`、環境變數、檔案內容、HTTP 回應與佇列訊息。
+ 驗證項目 : 型別、長度、範圍與格式四項缺一不可；允許範圍與長度上限的數值由規約決定。
+ 快速失敗 : 輸入違反前置條件時，必須立即中止並回報明確錯誤，訊息指出欄位名稱與實際值；欄位為密碼或權杖時只指出欄位名稱。
+ 文字轉型 :
  - 數值與日期必須以 `TryParse` 或 `TryParseExact` 搭配 `CultureInfo.InvariantCulture` 轉換，並檢查回傳值；結果不得隨執行環境的地區設定改變。
  - `Enum.TryParse` 會接受未定義的數字，轉換後必須再以 `Enum.IsDefined` 檢查。
  - 縮小數值型別時必須以 `checked` 轉換；預設的 `unchecked` 會在溢位時截斷數值。
+ JSON 反序列化 :
  - 必要欄位必須標示 `required`；選項必須啟用 `RespectNullableAnnotations` 與 `RespectRequiredConstructorParameters`，否則缺少的建構函式參數與 `null` 會無聲通過。
  - 上述選項不檢查集合元素與最外層的 `null`，這兩處必須另行檢查。
  - 不得以 `JsonSerializerDefaults.Web` 讀取外部資料，除非將 `NumberHandling` 改為 `Strict`；該預設會將字串自動轉為數字。`ReadFromJsonAsync` 未傳入選項時即採用此預設。
+ 可為 Null 註記不是驗證 : `string` 與 `string?` 的區別只在編譯期檢查，不得以 `!` 運算子取代對外部輸入的檢查。
+ 不做猜測式修正 : 已知欄位不符時，不得以 `Math.Clamp`、`??` 預設值或改試其他格式的方式繼續執行。
+ 未知欄位 : 寬容僅限可安全忽略的未知擴充欄位；`System.Text.Json` 預設忽略未對應的欄位，維持預設即可。
+ 理由 : 避免髒資料污染內部狀態；型別不符的資料若在遠離入口處才出錯，原因難以追查。

下列範例的數值範圍僅為示意。

```csharp
using System.Text.Json;

JsonSerializerOptions options = new()
{
    RespectNullableAnnotations = true,
    RespectRequiredConstructorParameters = true,
};

AppConfig config = JsonSerializer.Deserialize<AppConfig>(File.ReadAllText("config.json"), options)
    ?? throw new JsonException("config.json 的內容為 null");

Console.WriteLine($"{config.Endpoint} ({config.TimeoutSeconds}s)");

sealed class AppConfig
{
    public required int TimeoutSeconds
    {
        get;
        init => field = (value is >= 1 and <= 300)
            ? value
            : throw new ArgumentOutOfRangeException(nameof(TimeoutSeconds), value, "範圍為 1～300");
    }

    public required string Endpoint
    {
        get;
        init => field = value.Length <= 200
            && Uri.TryCreate(value, UriKind.Absolute, out Uri? uri)
            && uri.Scheme == Uri.UriSchemeHttps
                ? value
                : throw new ArgumentException($"須為 200 字元以內的 https 網址，實際值：{value}", nameof(Endpoint));
    }
}
```

```csharp
using System.Globalization;

if (args is not [string raw]
    || !int.TryParse(raw, NumberStyles.None, CultureInfo.InvariantCulture, out int count)
    || count is < 1 or > 1000)
{
    Console.Error.WriteLine($"count 須為 1～1000 的整數，實際值：{string.Join(' ', args)}");
    return 2;
}

Console.WriteLine(count);
return 0;
```

反例：

```csharp
// 違反 CW-5.1：格式錯誤與超出範圍的值都被改成可用的數值後繼續執行。
int.TryParse(args[0], out int count);
count = Math.Clamp(count, 1, 1000);
```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 空的捕捉 : 絕不撰寫 `catch { }`、`catch (Exception) { }`，或只回傳 `null`、`default`、`false` 而沒有日誌的 `catch`。
+ 最低處理 : 捕捉異常後，至少須記錄完整上下文日誌，或轉換為具備業務語意的領域異常向上傳遞。
  - 日誌必須包含操作名稱、相關識別碼與完整的異常物件；只寫 `ex.Message` 會遺失型別、堆疊與內部異常。原型可直接將 `ex` 寫入 `Console.Error`。
  - 轉換為領域異常時，必須將原異常傳入 `innerException`。
+ 重新拋出 : 必須使用 `throw;`，不得使用 `throw ex;`；後者會重設堆疊追蹤，使日誌不完整。
+ 取消 : 捕捉 `OperationCanceledException` 同樣受本條約束，須記錄或向上傳遞。
+ 非同步 :
  - 不得以 `_ = DoAsync();` 捨棄 `Task`；未被等待的 `Task` 失敗時，異常不會出現在呼叫端。每個 `Task` 必須被 `await`，或在其方法內部自行捕捉並記錄。
  - 不得使用 `async void`，事件處理常式除外；事件處理常式須在內部捕捉並記錄異常。
  - `await Task.WhenAll(...)` 只會拋出其中一個異常；多個工作可能同時失敗時，須保留該 `Task` 並記錄其 `Exception` 屬性。
+ 觀察者 : 實作 `IObserver<T>.OnError` 時不得留空，須記錄或向上傳遞錯誤。
+ 理由 : 異常被吞沒後，錯誤狀況不再可見，程式在錯誤狀態下繼續執行。

```csharp
try
{
    Task<string>[] loads = [LoadReportAsync("east.txt"), LoadReportAsync("west.txt")];
    Task<string[]> all = Task.WhenAll(loads);

    try
    {
        string[] reports = await all;
        Console.WriteLine(string.Join(Environment.NewLine, reports));
    }
    catch (Exception ex)
    {
        Console.Error.WriteLine($"[載入報表] 檔案數={loads.Length}{Environment.NewLine}{all.Exception ?? ex}");
        throw;
    }

    return 0;
}
catch (Exception ex)
{
    Console.Error.WriteLine($"[報表腳本] 執行中止{Environment.NewLine}{ex}");
    return 1;
}

static async Task<string> LoadReportAsync(string path)
{
    try
    {
        return await File.ReadAllTextAsync(path);
    }
    catch (IOException ex)
    {
        throw new ReportLoadException($"報表載入失敗：{path}", ex);
    }
}

sealed class ReportLoadException(string message, Exception innerException)
    : Exception(message, innerException);
```

反例：

```csharp
// 違反 CW-5.2：呼叫端無法分辨檔案不存在、權限不足或磁碟錯誤。
static string? Load(string path)
{
    try { return File.ReadAllText(path); }
    catch { return null; }
}
```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 自動釋放 : 檔案、資料庫連線、Socket、`HttpResponseMessage`、`Process` 等實作 `IDisposable` 的非記憶體資源，必須以 `using` 宣告或 `using` 陳述式管理；實作 `IAsyncDisposable` 且位於 `async` 方法時，使用 `await using`。
+ 手動釋放 : 不得只在正常路徑上手動呼叫 `Dispose()` 或 `Close()`，也不得依賴完成項（finalizer）釋放資源。
+ 釋放時機 : `using var` 於所在範圍結束時釋放；同一範圍稍後要重新開啟同一個檔案時，改用帶大括號的 `using` 陳述式提早釋放。
+ 所有權 : 建立資源的一方負責釋放；方法回傳資源時，由接收者以 `using` 承接。整個程式共用的 `HttpClient` 於進入點建立一次並以 `using` 宣告，不逐次請求建立。
+ 鎖 :
  - 同步程式碼必須以 `lock` 陳述式取得鎖，鎖物件使用 `System.Threading.Lock` 型別；離開區塊時即釋放，包含發生異常時。
  - 不得將 `Lock` 轉為 `object` 後再 `lock`，此時會改用 `Monitor`，與原本的鎖不互斥（編譯器警告 CS9216）。
  - `SemaphoreSlim` 沒有內建的自動釋放寫法，須包裝為 `IDisposable` 後以 `using` 管理，如範例。
+ 程序結束 :
  - 持有資源時不得呼叫 `Environment.Exit()`，此方法不執行 `finally`，`using` 的釋放也隨之跳過；改由進入點以 `return` 傳回結束代碼。
  - 進入點必須捕捉並記錄未處理的異常後傳回非零代碼；異常無人捕捉時，執行階段不保證執行 `finally`，緩衝中的寫入可能遺失。
+ 理由 : 釋放動作只存在於正常執行路徑時，異常發生即被跳過，資源持續被佔用。

```csharp
Task all = Task.CompletedTask;

try
{
    using SemaphoreSlim gate = new(1, 1);
    all = Task.WhenAll(AppendAsync(gate, "first"), AppendAsync(gate, "second"));
    await all;
    return 0;
}
catch (Exception ex)
{
    Console.Error.WriteLine($"[附加紀錄] output.log{Environment.NewLine}{all.Exception ?? ex}");
    return 1;
}

static async Task AppendAsync(SemaphoreSlim gate, string line)
{
    using (await gate.AcquireAsync())
    {
        await using StreamWriter writer = new("output.log", append: true);
        await writer.WriteLineAsync(line);
    }
}

static class SemaphoreSlimExtensions
{
    extension(SemaphoreSlim semaphore)
    {
        public async Task<SemaphoreReleaser> AcquireAsync(CancellationToken cancellationToken = default)
        {
            await semaphore.WaitAsync(cancellationToken);
            return new SemaphoreReleaser(semaphore);
        }
    }
}

sealed class SemaphoreReleaser(SemaphoreSlim semaphore) : IDisposable
{
    public void Dispose() => semaphore.Release();
}
```

反例：

```csharp
// 違反 CW-5.4：WriteLine 拋出異常時跳過 Close()，檔案持續被佔用。
StreamWriter writer = new("output.log");
writer.WriteLine("first");
writer.Close();
```

### CW-5.5 持有鎖期間的 I/O（NON-NEGOTIABLE）

本條目僅收錄 CW-5.5「併發安全與執行緒紀律」的細則「持有鎖期間的 I/O」；CW-5.5 的其他內容不採用，見適用等級。

+ 禁止事項 : 絕不在持有鎖的期間執行耗時的外部網路 I/O，包含 HTTP 請求與遠端資料庫查詢。
+ 鎖的範圍 : `lock`、`Monitor`、`Mutex`、`ReaderWriterLockSlim`，以及作為互斥鎖使用的 `SemaphoreSlim(1, 1)` 皆適用。
+ 同步等待 : 編譯器禁止在 `lock` 區塊內使用 `await`（錯誤 CS1996）；不得改以 `.Result`、`.Wait()`、`.GetAwaiter().GetResult()` 或 `HttpClient.Send` 在鎖內等待網路回應。
+ 非同步鎖 : `SemaphoreSlim` 允許在持有期間 `await`，編譯器不會提示，須自行確認其範圍內沒有網路呼叫。
+ 隱含的鎖 : `Lazy<T>` 預設在持有內部鎖時執行工廠函式，不得在該函式內執行網路 I/O；先取得資料再建立物件。
+ 寫法 : 在鎖外完成網路呼叫與結果驗證，取得結果後才進入 `lock` 更新共享狀態。
+ 限制並行數 : 目的是限制同時請求數而非互斥時，使用 `Parallel.ForEachAsync` 的 `MaxDegreeOfParallelism`，不以鎖包住網路呼叫；並行數由規約決定。
+ 理由 : 避免其他等待同一把鎖的執行緒因外部回應時間而停滯。

```csharp
using System.Globalization;

sealed class RateCache(HttpClient client)
{
    private readonly Lock _gate = new();
    private readonly Dictionary<string, decimal> _rates = new();

    public async Task RefreshAsync(string currency, CancellationToken cancellationToken)
    {
        // 網路呼叫與驗證在鎖外完成。
        string text = await client.GetStringAsync(
            $"rates/{Uri.EscapeDataString(currency)}", cancellationToken);

        if (text.Length > 32
            || !decimal.TryParse(text, NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out decimal rate)
            || rate is <= 0m or > 1_000_000m)
        {
            throw new InvalidDataException($"匯率格式或範圍錯誤：{currency}，實際值：{text}");
        }

        lock (_gate)
        {
            _rates[currency] = rate;
        }
    }

    public bool TryGet(string currency, out decimal rate)
    {
        lock (_gate)
        {
            return _rates.TryGetValue(currency, out rate);
        }
    }
}
```

反例：

```csharp
// 違反 CW-5.5「持有鎖期間的 I/O」：所有等待 _gate 的執行緒都停到 HTTP 回應為止。
lock (_gate)
{
    _payload = client.GetStringAsync("rates/usd").GetAwaiter().GetResult();
}
```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 前置條件 : 進行任何結構重構前，必須先確保目標程式碼具備自動化單元測試保護網；缺少時先補齊測試並確認通過，否則維持原結構。原型的程式碼沒有測試時，此條件同樣成立。
+ 小步提交 : 重構必須以小步提交進行，每次提交後執行測試；單次提交的大小由規約決定。
+ 編譯通過不等於行為不變 : 下列變更在 C# 中可能通過編譯卻改變外部可觀察行為，不屬於重構；測試須涵蓋所依賴的行為。
  - `class` 改為 `record` : 相等比較由參考相等改為值相等。
  - `class` 改為 `struct` : 指派與傳遞由共用參考改為複製。
  - 回傳 `List<T>` 改為惰性的 `IEnumerable<T>` : 計算與異常延後到列舉時發生，且每次列舉重新執行。
  - 一般方法改為 `async` 方法 : 引數檢查的異常改由回傳的 `Task` 攜帶，不在呼叫當下拋出。
+ 可測試的單位 : 最上層陳述式中的區域函式無法由其他檔案呼叫；要重構的邏輯先原樣搬移為具名型別的 `static` 方法並補上測試，再改變其內部結構。
+ 理由 : 重構不得改變外部可觀察行為；自動化單元測試是驗證此前提的依據，小步提交使每一步的驗證範圍可控。

測試框架的選用與寫法由框架規約承接；下列範例只以標準函式庫示意重構 `Slug.From` 前的保護網，檢查失敗時以異常中止並產生非零結束代碼。

```csharp
(string Input, string Expected)[] cases =
[
    ("Hello World", "hello-world"),
    ("  Hello   World ", "hello-world"),
    ("", ""),
];

foreach ((string input, string expected) in cases)
{
    string actual = Slug.From(input);

    if (actual != expected)
    {
        throw new InvalidOperationException($"Slug.From(\"{input}\") 預期 \"{expected}\"，實際 \"{actual}\"");
    }
}

static class Slug
{
    public static string From(string text) =>
        string.Join('-', text.ToLowerInvariant().Split(' ', StringSplitOptions.RemoveEmptyEntries));
}
```

反例 : 在沒有測試的腳本上，將多個 `class` 一次改為 `record` 並重排方法，以單一提交完成。

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

本條目只收錄語言與標準函式庫層面的寫法；框架機制的寫法由框架規約承接。通過 CW-5.1 驗證的資料用於查詢、指令或輸出時，仍受本條約束。

+ 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
  - SQL : 必須以 `DbParameter` 傳入外部資料；不得以 `+`、`$"..."` 或 `string.Format` 將外部資料組入 `CommandText`。
  - SQL 識別字 : 資料表名稱、欄位名稱與排序方向無法參數化，須以 `switch` 對應到程式內的固定字串，未列出的值即中止。
  - 外部程序 : 必須以 `ProcessStartInfo.ArgumentList` 逐一傳入引數並設定 `UseShellExecute = false`；不得將外部資料組入 `Arguments` 字串，或交給 `cmd /c`、`sh -c` 與批次檔執行。
  - 選項注入 : 外部資料作為引數時，須避免以 `-` 開頭的值被解讀為選項；目標程式支援時，在其前加入 `--`。
  - 規則運算式 : 將外部文字作為比對內容時，必須先以 `Regex.Escape` 處理。
  - 動態型別 : 不得以外部資料作為 `Type.GetType` 的型別名稱建立並執行物件；以 `switch` 對應到允許的型別。
+ 輸出編碼 : 資料輸出至其他直譯情境前，必須依該情境編碼。
  - HTML 內容與帶引號的屬性值 : `WebUtility.HtmlEncode`。
  - URL 的路徑區段與查詢值 : `Uri.EscapeDataString`。
  - JSON : 以 `JsonSerializer` 產生，不以字串拼接；輸出會嵌入 HTML 時，不得使用 `JavaScriptEncoder.UnsafeRelaxedJsonEscaping`。
  - XML : 以 `XElement` 或 `XmlWriter` 產生，不以字串拼接。
+ 理由 : 未編碼的輸出與未隔離的外部資料會被當成程式碼或指令執行，造成注入與跨站腳本等漏洞。

```csharp
using System.Data.Common;
using System.Diagnostics;
using System.Globalization;
using System.Net;

static class SafeCalls
{
    public static async Task<long> CountOrdersAsync(
        DbConnection connection, string customerName, CancellationToken cancellationToken)
    {
        await using DbCommand command = connection.CreateCommand();
        command.CommandText = "SELECT COUNT(*) FROM orders WHERE customer_name = @customerName";

        DbParameter parameter = command.CreateParameter();
        parameter.ParameterName = "@customerName";
        parameter.Value = customerName;
        command.Parameters.Add(parameter);

        object? count = await command.ExecuteScalarAsync(cancellationToken);
        return Convert.ToInt64(count, CultureInfo.InvariantCulture);
    }

    public static async Task ShowHistoryAsync(string path, CancellationToken cancellationToken)
    {
        ProcessStartInfo startInfo = new("git")
        {
            UseShellExecute = false,
            ArgumentList = { "log", "--max-count=5", "--", path },
        };

        using Process process = Process.Start(startInfo)
            ?? throw new InvalidOperationException("git 未啟動");
        await process.WaitForExitAsync(cancellationToken);

        if (process.ExitCode != 0)
        {
            throw new InvalidOperationException($"git log 失敗：{path}，結束代碼：{process.ExitCode}");
        }
    }

    public static string RenderComment(string comment) => $"<p>{WebUtility.HtmlEncode(comment)}</p>";

    public static string ToOrderByClause(string sort) => sort switch
    {
        "newest" => "ORDER BY created_at DESC",
        "oldest" => "ORDER BY created_at ASC",
        _ => throw new ArgumentException($"不支援的排序方式：{sort}", nameof(sort)),
    };
}
```

反例：

```csharp
// 違反 CW-5.8：customerName 含引號時會改變 SQL 敘述的結構。
command.CommandText = $"SELECT COUNT(*) FROM orders WHERE customer_name = '{customerName}'";
```

## 治理

+ 效力 : 本指南依憲章展開；同一事項另有規約規範時，以規約為準；本指南未規範的事項依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目與細則不適用前項，規約僅能加嚴，不得放寬或覆寫。
+ 實踐的性質 : 標為「實踐」的內容不構成審查依據；要使其成為要求時，先補入憲章再重新生成本指南。
+ 修訂程序 : 修訂視同設計規則變更，由開發人員確認後生效，並重跑依本指南展開的規約與其後的程式撰寫；所依據的憲章或知識文件修訂時，重新生成本指南。
+ 等級變更 : 原型轉為長期維護的程式時，改用其他等級的指南，並重新檢視適用等級一章列出的不採用條目。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其內容未放寬安全底線一章與 SD-2.4；撰寫與審查程式時，逐條核對 SD-2.4、CW-5.1、CW-5.2、CW-5.4、CW-5.5「持有鎖期間的 I/O」、CW-5.6、CW-5.8。
+ 版本紀錄 :
  - 1.0.0 : 初版。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。

**Version**: 1.0.1 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
