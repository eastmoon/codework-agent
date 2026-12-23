# C# 語言範式指南（標準）

+ 依據 : 模組、元件與物件導向設計原理憲章, 函式、控制流與局部結構原理憲章, 整潔程式碼與可讀性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 軟體設計原則與程式設計範式知識

## 適用等級

### 等級與用途

+ 等級 : 標準。
+ 用途 : 一般工具與內部服務，要求行為穩定且易於局部理解與修改。
+ 同一次產出只指定一個等級，不同時指定其他等級的 C# 語言範式指南；專案可存放多個等級。
+ 語言基準 : C# 14 與其標準函式庫（.NET 10）。範例假設已啟用可為 Null 的參考型別（`<Nullable>enable</Nullable>`），並省略 `using` 指示詞。

### 不採用的條目

下列條目於本等級不作為要求，理由為規模與變動頻率尚不足以回收抽象與解耦的成本：

+ SD-2.1「高內聚、低耦合」
+ SD-2.2「SRP」
+ SD-2.3「OCP」
+ SD-2.5「ISP」
+ SD-2.6「DIP」
+ SD-2.10「組合優於繼承」
+ SD-2.11「最小知識原則 / 迪米特法則」
+ CW-3.4「模式選用準則」

### 條目的寫法

+ 附條目編號者為要求，強度沿用憲章：標示（NON-NEGOTIABLE）者為必須，標示（可選手法）者為建議，未標示者為應。
+ 標示「實踐」者描述 C# 的慣用寫法，不構成要求。

## 範式

### 命令式

#### 可變狀態

+ CW-2.3 最小化狀態與變數生命週期：
  - 應預設使用不可變宣告，僅在確實需要變更時才使用可變變數：
    + 欄位 : 預設為 `readonly`；編譯期常數使用 `const`。
    + 屬性 : 預設為 `{ get; }` 或 `{ get; init; }`，確實需要變更時才提供 `set`。
    + 資料型別 : 優先使用 `record` 或 `readonly record struct`；一般結構宣告為 `readonly struct`。
    + 主要建構函式參數 : `class` 與 `struct` 的主要建構函式參數可被重新指派，於成員中使用時應存入 `readonly` 欄位。
  - C# 沒有唯讀區域變數的宣告（區域 `const` 只接受編譯期常數）。替代寫法為宣告時即初始化，且不再重新指派；需要依條件決定初值時，優先使用條件運算式或 `switch` 運算式。
  - 變數應宣告在最接近首次使用的位置；確實需要變更的變數，其作用域應限縮至需要變更的區塊。`out` 變數以 `out int value` 就地宣告。
  - 修改資料時應以 `with` 運算式回傳新實例，不應直接修改既有實例。`with` 為淺層複製，因此 `record` 的集合成員應使用 `ImmutableArray<T>` 等不可變集合；`IReadOnlyList<T>` 只是唯讀檢視，不保證底層集合不變。
+ 理由 : 降低意外修改的風險。
+ 範例 :
  ```csharp
  public sealed record Reading(string SensorId, double Celsius, bool IsValid);

  public sealed record ReadingSummary(int Count, double AverageCelsius);

  public static class ReadingAnalyzer
  {
      public static ReadingSummary? SummarizeValid(IReadOnlyList<Reading> readings)
      {
          Reading[] validReadings = [.. readings.Where(reading => reading.IsValid)];
          if (validReadings.Length == 0) return null;

          double averageCelsius = validReadings.Average(reading => reading.Celsius);
          return new ReadingSummary(validReadings.Length, averageCelsius);
      }

      public static Reading Calibrate(Reading reading, double offsetCelsius) =>
          reading with { Celsius = reading.Celsius + offsetCelsius };
  }
  ```
+ 依據 : 軟體設計原則與程式設計範式知識「命令式：可變狀態」 × 函式、控制流與局部結構原理憲章「CW-2.3 最小化狀態與變數生命週期」

#### 控制流程

+ CW-2.4 消除魔術數字與字串：
  - 分支與迴圈條件使用的常數、狀態碼或閾值具備業務含義時，應定義為具名常數或列舉。
  - 一組互斥的狀態應使用 `enum`，不應以字串或整數字面值比對。
  - 型別不支援 `const` 的值（如 `TimeSpan`）應使用 `static readonly`。對其他組件公開且日後可能變動的值，亦應使用 `static readonly`，因為 `const` 的值會在編譯時嵌入使用端組件。
  - 同一業務值於多處使用時，應引用同一具名常數或列舉。
+ 理由 : 確保單一修改點與語意清晰。
+ 實踐 :
  - 依值或型別選擇結果時，以 `switch` 運算式搭配模式比對表達；`_` 分支拋出例外，使未處理的值立即顯露。
  - 走訪集合以 `foreach` 表達，只在需要索引時使用 `for`。
+ 範例 :
  ```csharp
  public enum JobStatus { Queued, Running, Failed, Completed }

  public static class RetryPolicy
  {
      private const int MaxRetryCount = 5;
      private static readonly TimeSpan BaseDelay = TimeSpan.FromSeconds(2);

      public static bool CanRetry(JobStatus status, int retryCount) =>
          status is JobStatus.Failed && retryCount < MaxRetryCount;

      public static TimeSpan CalculateDelay(int retryCount) => BaseDelay * (retryCount + 1);
  }
  ```
+ 依據 : 軟體設計原則與程式設計範式知識「命令式：控制流程」 × 函式、控制流與局部結構原理憲章「CW-2.4 消除魔術數字與字串」

#### 程序抽象

+ CW-2.1 短小且單一職責的函式：
  - 每個方法、區域函式與 Lambda 應只完成一件事。只串接步驟、不實作步驟細節的方法，視為完成一件事。
  - 不使用實例狀態的方法應宣告為 `static`；只供單一方法使用的步驟可寫為 `static` 區域函式，避免擷取外層變數。
+ CW-2.1 參數數量（可選手法）：參數數量盡量控制在 0～3 個以內。
+ CW-2.1 參數物件：
  - 參數過多時，應封裝為 `record` 參數物件，以單一參數傳入；「過多」的門檻由規約決定。
  - 參數物件應以 `required` 與 `init` 屬性宣告，使呼叫端以欄位名稱指定各值，並由編譯器檢查必要欄位；不應改以具名引數或選擇性參數維持過長的參數列。
+ CW-2.1 布林旗標參數：
  - 避免以 `bool` 參數切換方法的執行路徑，應拆分為兩個語意明確的方法。呼叫端寫成具名引數（如 `isCsv: true`）不能取代拆分。
+ 理由 : 方法只完成一件事時，檢視該方法本身即可掌握其行為。
+ 範例 :
  ```csharp
  public sealed record ArchiveRequest
  {
      public required string SourceDirectory { get; init; }
      public required string ArchivePath { get; init; }
      public required DateTimeOffset Cutoff { get; init; }
      public required CompressionLevel CompressionLevel { get; init; }
      public string SearchPattern { get; init; } = "*";
  }

  public static class LogArchiver
  {
      // 僅串接流程，各步驟由單一職責的方法完成
      public static async Task ArchiveAsync(ArchiveRequest request, CancellationToken cancellationToken)
      {
          ImmutableArray<string> expiredPaths = FindExpiredPaths(request);
          await CompressAsync(expiredPaths, request, cancellationToken);
          DeleteFiles(expiredPaths);
      }

      private static ImmutableArray<string> FindExpiredPaths(ArchiveRequest request) { /* 僅尋找 */ }
      private static async Task CompressAsync(
          ImmutableArray<string> paths, ArchiveRequest request, CancellationToken cancellationToken) { /* 僅壓縮 */ }
      private static void DeleteFiles(ImmutableArray<string> paths) { /* 僅刪除 */ }
  }

  // 以兩個方法取代 Export(readings, isCsv: true)
  public static class ReadingExporter
  {
      public static string ExportAsCsv(IReadOnlyList<Reading> readings) { /* ... */ }
      public static string ExportAsJson(IReadOnlyList<Reading> readings) { /* ... */ }
  }
  ```
+ 依據 : 軟體設計原則與程式設計範式知識「命令式：程序抽象」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」

#### 執行模型

+ 實踐 :
  - 效能敏感的迴圈以 `for` 或 `foreach` 搭配 `Span<T>`、`ReadOnlySpan<T>` 直接處理連續記憶體，減少配置與複製；C# 14 提供陣列與 `Span<T>`、`ReadOnlySpan<T>` 之間的隱含轉換。
  - 大型 `readonly struct` 以 `in` 參數傳遞，省去複製。
  - 這類寫法集中於經量測確認的熱點，其餘程式碼維持一般集合與 LINQ 的寫法。
+ 依據 : 軟體設計原則與程式設計範式知識「命令式：執行模型」

### 物件導向

其他適用條目 : CW-2.1、CW-2.3、CW-2.4（見「命令式」）。

#### 封裝

+ 實踐 :
  - 欄位宣告為 `private`，對外以屬性與方法公開；只供組件內部使用的型別宣告為 `internal`。
  - 狀態變更集中於表達意圖的方法或具檢查的屬性存取子，由物件自行維持不變條件。只需檢查單一屬性值時，以 C# 14 的 `field` 關鍵字省去手動宣告的支援欄位。
  - 內部集合以 `IReadOnlyList<T>` 等唯讀介面公開，外部經由方法增減元素。
+ 範例 :
  ```csharp
  public sealed class Thermostat
  {
      private const double MinimumCelsius = 5.0;
      private const double MaximumCelsius = 30.0;
      private const double DefaultCelsius = 20.0;

      public double TargetCelsius
      {
          get;
          set
          {
              ArgumentOutOfRangeException.ThrowIfLessThan(value, MinimumCelsius);
              ArgumentOutOfRangeException.ThrowIfGreaterThan(value, MaximumCelsius);
              field = value;
          }
      } = DefaultCelsius;
  }
  ```
+ 依據 : 軟體設計原則與程式設計範式知識「物件導向：封裝」

#### 繼承

+ SD-2.4 LSP（里氏替換原則）（NON-NEGOTIABLE）：
  - 子型別必須能完全替換其父型別，且不得破壞原有的行為語意；類別繼承與介面實作皆適用。
  - 不得加嚴前置條件 : 覆寫的方法不得拒絕父型別接受的引數，例如對父型別允許的 `null` 或數值範圍拋出 `ArgumentException`。
  - 不得放寬後置條件 : 父型別保證非 `null` 的回傳值，子型別不得回傳 `null`，亦不得以 `!` 抑制編譯器對此的警告。
  - 不得拋出父型別契約未涵蓋的例外 : 父型別的契約應以 XML 文件註解的 `<exception>` 載明例外；子型別的實作例外須轉換為契約所列的型別。契約未載明時，不得以 `NotSupportedException` 或 `NotImplementedException` 略過成員。
  - 不得以 `new` 修飾詞隱藏父型別成員來改變行為，否則經由父型別與子型別參照呼叫會得到不同結果。
+ 理由 : 呼叫端依父型別的契約撰寫；子型別違反契約時，呼叫端會在不知情的情況下取得錯誤的行為。
+ 實踐 : 不供繼承的類別標示 `sealed`；供子型別改寫的成員以 `abstract` 或 `virtual` 明確開放。
+ 範例 :
  ```csharp
  public sealed class MessageStoreException(string message, Exception innerException)
      : Exception(message, innerException);

  public abstract class MessageStore
  {
      /// <summary>取得訊息內容；查無資料時回傳 <see langword="null"/>。</summary>
      /// <exception cref="MessageStoreException">儲存媒介無法讀取。</exception>
      /// <exception cref="OperationCanceledException">作業已取消。</exception>
      public abstract Task<string?> FindContentAsync(Guid messageId, CancellationToken cancellationToken);
  }

  public sealed class FileMessageStore(string rootDirectory) : MessageStore
  {
      private const string MessageFileExtension = ".txt";
      private readonly string _rootDirectory = rootDirectory;

      public override async Task<string?> FindContentAsync(Guid messageId, CancellationToken cancellationToken)
      {
          string path = Path.Combine(_rootDirectory, $"{messageId:N}{MessageFileExtension}");
          if (!File.Exists(path)) return null;

          try
          {
              return await File.ReadAllTextAsync(path, cancellationToken);
          }
          catch (Exception exception) when (exception is IOException or UnauthorizedAccessException)
          {
              // 轉換為父型別契約所列的例外，呼叫端不需得知儲存媒介
              throw new MessageStoreException($"無法讀取訊息 {messageId}。", exception);
          }
      }
  }
  ```
+ 依據 : 軟體設計原則與程式設計範式知識「物件導向：繼承」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

#### 多型

+ 其他適用條目 : SD-2.4（見「繼承」）。
+ 實踐 :
  - 子型別多型 : 以 `interface` 或 `abstract class` 宣告共同操作，呼叫時依實際型別分派。變體固定且行為簡短時，以 `switch` 運算式比對型別同樣清楚。
  - 參數多型 : 以泛型搭配 `where` 條件約束表達；數值演算法可使用 `INumber<T>` 等含靜態抽象成員的介面。
  - 特設多型 : 以多載表達同一操作對不同輸入型別的版本，各版本的語意相同。
  - 為無法修改的型別補充操作時，以 C# 14 的 `extension` 區塊宣告擴充方法與擴充屬性；擴充成員於編譯期決定，不參與動態分派。
+ 範例 :
  ```csharp
  public static class ReadingListExtensions
  {
      extension(IReadOnlyList<Reading> readings)
      {
          public bool HasInvalidReading => readings.Any(reading => !reading.IsValid);
      }
  }
  ```
+ 依據 : 軟體設計原則與程式設計範式知識「物件導向：多型」

#### 類別與原型

+ 實踐 :
  - C# 以類別、結構與 `record` 定義結構再建立實例。
  - C# 不支援以既有物件為原型建立新物件；替代寫法為保留一個 `record` 實例作為範本，以 `with` 運算式複製並改寫差異。
+ 範例 :
  ```csharp
  public sealed record ChartStyle(string FontFamily, int FontSize, bool HasLegend);

  public static class ChartStyles
  {
      public static readonly ChartStyle Standard = new("Segoe UI", FontSize: 12, HasLegend: true);
      public static readonly ChartStyle Compact = Standard with { FontSize = 9, HasLegend = false };
  }
  ```
+ 依據 : 軟體設計原則與程式設計範式知識「物件導向：類別與原型」

### 函數式

其他適用條目 : CW-2.1、CW-2.3、CW-2.4（見「命令式」）。

#### 純函數與無副作用

+ CW-2.2 副作用隔離與純函式優先：
  - 核心業務計算應寫成純函式：相同輸入永遠產生相同輸出，且不修改外部狀態。優先寫為 `static` 方法或不可變型別的成員，且不修改傳入的物件或集合。
  - 核心業務計算不應讀取 `DateTime.Now`、`DateTimeOffset.UtcNow`、`Random.Shared`、`Guid.NewGuid()`、環境變數或可變的 `static` 欄位；所需的值應由程式邊界取得後以參數傳入。
  - 資料庫讀寫、網路請求、系統時間讀取與檔案 I/O 應集中於程式邊界；邊界優先透過 `TimeProvider` 讀取系統時間。
  - 傳入 LINQ 運算子的 Lambda 不應修改外部狀態；LINQ 查詢延後執行，副作用的發生時點與次數取決於列舉方式。
+ 理由 : 純函式的結果僅取決於輸入，閱讀與驗證時不需追蹤外部狀態。
+ 實踐 : C# 沒有以型別標示副作用的單子機制。替代寫法為以 `T?` 表達可能無值、以 `Task<T>` 表達非同步結果、以 `record` 階層表達成功與失敗（見 CW-5.3）。
+ 範例 :
  ```csharp
  public sealed record CacheEntry(string Path, DateTimeOffset LastUsedAt);

  // 核心：純函式
  public static class CachePolicy
  {
      public static ImmutableArray<CacheEntry> SelectExpired(
          IReadOnlyList<CacheEntry> entries, TimeSpan maxIdleTime, DateTimeOffset now) =>
          [.. entries.Where(entry => now - entry.LastUsedAt > maxIdleTime)];
  }

  // 邊界：集中執行副作用
  public sealed class CacheCleaner(TimeProvider timeProvider, TimeSpan maxIdleTime)
  {
      private readonly TimeProvider _timeProvider = timeProvider;
      private readonly TimeSpan _maxIdleTime = maxIdleTime;

      public void RemoveExpired(DirectoryInfo cacheDirectory)
      {
          ImmutableArray<CacheEntry> entries = ReadEntries(cacheDirectory);
          DateTimeOffset now = _timeProvider.GetUtcNow();
          DeleteFiles(CachePolicy.SelectExpired(entries, _maxIdleTime, now));
      }

      private static ImmutableArray<CacheEntry> ReadEntries(DirectoryInfo directory) =>
          [.. directory.EnumerateFiles().Select(file => new CacheEntry(file.FullName, file.LastAccessTimeUtc))];

      private static void DeleteFiles(ImmutableArray<CacheEntry> entries)
      {
          foreach (CacheEntry entry in entries) File.Delete(entry.Path);
      }
  }
  ```
+ 依據 : 軟體設計原則與程式設計範式知識「函數式：純函數」「函數式：無副作用」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

#### 不可變性

+ 其他適用條目 : CW-2.3（見「可變狀態」）。
+ 實踐 :
  - 建立後需要產生多個版本的集合使用 `System.Collections.Immutable`；建立一次、大量查詢的對照表使用 `FrozenDictionary<TKey, TValue>` 或 `FrozenSet<T>`。
  - `record` 以各成員的相等性比較；成員為 `ImmutableArray<T>` 或陣列時比較的是底層陣列的參考，需要逐項比較內容時另行撰寫 `Equals` 與 `GetHashCode`。
+ 依據 : 軟體設計原則與程式設計範式知識「函數式：不可變性」 × 函式、控制流與局部結構原理憲章「CW-2.3 最小化狀態與變數生命週期」

#### 高階函數

+ 實踐 :
  - 函數以 `Func<>`、`Action<>` 或具名委派傳遞；map、filter、reduce 對應 LINQ 的 `Select`、`Where`、`Aggregate`。
  - 不擷取外部變數的 Lambda 標示 `static`，由編譯器確認其未形成閉包。
  - LINQ 查詢延後執行；結果會被多次列舉時，以集合運算式 `[.. query]` 具體化一次。
  - C# 不會自動柯里化函數；替代寫法為以回傳 Lambda 的方法固定部分引數。
  - C# 編譯器不保證尾端遞迴最佳化；深度隨資料量成長的遞迴改以迴圈或 `Stack<T>` 表達。
+ 範例 :
  ```csharp
  public static class ReadingFilters
  {
      // 固定門檻值，回傳可傳入 Where 的函數
      public static Func<Reading, bool> CreateMinimumFilter(double minimumCelsius) =>
          reading => reading.Celsius >= minimumCelsius;

      public static ImmutableArray<string> FindHotSensorIds(
          IReadOnlyList<Reading> readings, double minimumCelsius) =>
          [.. readings
              .Where(CreateMinimumFilter(minimumCelsius))
              .Select(static reading => reading.SensorId)
              .Distinct()];
  }
  ```
+ 依據 : 軟體設計原則與程式設計範式知識「函數式：高階函數」

### 響應式

其他適用條目 : CW-2.1、CW-2.3、CW-2.4（見「命令式」）、CW-2.2（見「函數式」）。

#### 資料流與訂閱

+ 實踐 :
  - 標準函式庫提供 `IObservable<T>` 與 `IObserver<T>` 介面，但不含對應的運算子與現成實作。單一消費者的非同步資料流以 `IAsyncEnumerable<T>` 與 `await foreach` 表達；生產與消費分離時以 `Channel<T>` 傳遞。這兩種寫法由消費端拉取元素，並以等待取代輪詢。
  - 同一處理程序內的推送通知以 `event` 表達，並於訂閱者生命週期結束時以 `-=` 取消訂閱；`IObservable<T>.Subscribe` 回傳的 `IDisposable` 依 CW-5.4 釋放。
  - C# 沒有自動追蹤相依關係並重算的機制；替代寫法為在來源值變更時引發事件，由相依的計算訂閱後重算。
+ 依據 : 軟體設計原則與程式設計範式知識「響應式：資料流」「響應式：訂閱與推送」

#### 運算子組合

+ 實踐 :
  - `IAsyncEnumerable<T>` 可直接使用 .NET 10 標準函式庫 `System.Linq.AsyncEnumerable` 的 `Where`、`Select` 等運算子組成管線。
  - 標準函式庫沒有依到達順序合併資料流的 merge 運算子；替代寫法為多個生產者寫入同一個 `Channel<T>`，全部完成後才呼叫 `Writer.Complete()`。
  - 標準函式庫沒有 debounce 運算子；替代寫法為取得元素後，以 `Task.WhenAny` 比較「下一個元素到達」與 `Task.Delay` 的靜默時間，靜默時間先到時才送出最後一個元素。
+ 依據 : 軟體設計原則與程式設計範式知識「響應式：運算子組合」

#### 非同步事件傳播

+ 實踐 :
  - 等待元素時使用 `await`，不以 `Task.Result` 或 `Wait()` 阻塞執行緒。
  - 非同步方法接受 `CancellationToken` 並往下傳遞；以 `yield return` 撰寫的非同步迭代器，於該參數標示 `[EnumeratorCancellation]`。
  - 排程由 `TaskScheduler` 與 `SynchronizationContext` 決定；耗用 CPU 的處理以 `Task.Run` 移至執行緒集區。
+ 依據 : 軟體設計原則與程式設計範式知識「響應式：非同步事件傳播」

#### 背壓

+ 實踐 : 以 `Channel.CreateBounded<T>` 設定容量，並使用 `BoundedChannelFullMode.Wait`，使生產者在緩衝區已滿時以 `await WriteAsync` 等待；允許遺失資料的情境改用 `DropOldest` 等模式。`IAsyncEnumerable<T>` 由消費端逐一要求元素，本身即具備背壓。
+ 範例 :
  ```csharp
  public sealed class ReadingStream
  {
      private const int BufferCapacity = 256;

      private readonly Channel<Reading> _channel = Channel.CreateBounded<Reading>(
          new BoundedChannelOptions(BufferCapacity) { FullMode = BoundedChannelFullMode.Wait });

      public ValueTask PublishAsync(Reading reading, CancellationToken cancellationToken) =>
          _channel.Writer.WriteAsync(reading, cancellationToken);

      public void Complete() => _channel.Writer.Complete();

      public IAsyncEnumerable<double> ReadValidCelsiusAsync(CancellationToken cancellationToken) =>
          _channel.Reader.ReadAllAsync(cancellationToken)
              .Where(static reading => reading.IsValid)
              .Select(static reading => reading.Celsius);
  }
  ```
+ 依據 : 軟體設計原則與程式設計範式知識「響應式：背壓」

## 通用寫法

### CW-1.1 意圖導向命名

+ 名稱應直接說明「它代表什麼」與「它做什麼」，不應依賴註解解釋；避免 `data`、`info`、`temp`、`flag` 等空泛字眼。
+ 型別應使用名詞，方法應使用動詞或動詞片語，布林值應以 `is`、`has`、`can` 開頭。
+ 大小寫應依 C# 慣例：型別、方法、屬性、常數與列舉成員使用 `PascalCase`，參數與區域變數使用 `camelCase`，私有實例欄位使用 `_camelCase`，介面加 `I` 前綴。布林值的前綴隨之寫為 `IsValid` 或 `isValid`。
+ 回傳 `Task`、`ValueTask` 或 `IAsyncEnumerable<T>` 的非同步方法應加 `Async` 後綴。
+ 單字母名稱僅可用於極短迴圈索引；Lambda 參數亦應使用具語意的名稱。
+ 理由 : 名稱直接說明意圖時，讀者無需另查註解即可理解程式碼。
+ 範例 :
  ```csharp
  // 不符合
  List<Subscription> data = subs.Where(s => s.End < d).ToList();
  bool flag = data.Count > 0;

  // 符合
  Subscription[] lapsedSubscriptions =
      [.. subscriptions.Where(subscription => subscription.EndsOn < today)];
  bool hasLapsedSubscription = lapsedSubscriptions.Length > 0;
  ```

### CW-1.3 早返回／衛語句

+ 方法應在開頭先檢查無效條件，並直接 `return` 或拋出例外；避免以層層巢狀的條件分支包覆主要流程。
+ 呼叫端違反參數契約時，應優先使用標準函式庫的檢查方法，如 `ArgumentNullException.ThrowIfNull`、`ArgumentException.ThrowIfNullOrWhiteSpace`、`ArgumentOutOfRangeException.ThrowIfNegativeOrZero`。可預期的業務分支依 CW-5.3 以回傳值表達。
+ 迴圈內應以 `continue` 先排除不處理的元素。
+ 含 `yield return` 的方法在列舉時才執行檢查，應拆為先檢查引數的一般方法與實際產生元素的區域函式。
+ 理由 : 無效條件在開頭處理完畢後，閱讀主要流程時無需記住外層的條件分支。
+ 範例 :
  ```csharp
  public static IEnumerable<string> SplitIntoChunks(string text, int chunkLength)
  {
      ArgumentNullException.ThrowIfNull(text);
      ArgumentOutOfRangeException.ThrowIfNegativeOrZero(chunkLength);
      return EnumerateChunks(text, chunkLength);

      static IEnumerable<string> EnumerateChunks(string text, int chunkLength)
      {
          for (int start = 0; start < text.Length; start += chunkLength)
          {
              int currentLength = Math.Min(chunkLength, text.Length - start);
              yield return text.Substring(start, currentLength);
          }
      }
  }
  ```

### CW-1.4 單一抽象層級原則

+ 同一個方法內的所有敘述應處於相同的業務或技術抽象層級。
+ 位元、字串與 `Span<T>` 操作等低階細節，應抽出為具名的 `private` 方法或 `static` 區域函式，不與業務流程混寫。
+ 理由 : 讀者無需在業務流程與實作細節之間來回切換。
+ 範例 :
  ```csharp
  public static SignedReport SignReport(Report report)
  {
      byte[] content = SerializeReport(report);
      string checksum = ComputeChecksum(content);
      return new SignedReport(report, checksum);
  }

  private static string ComputeChecksum(ReadOnlySpan<byte> content) =>
      Convert.ToHexStringLower(SHA256.HashData(content));
  ```

### CW-1.5 解釋性變數

+ 複雜的布林條件或數學運算式應拆解為具明確語意的區域變數。
+ 模式比對（如 `is >= Minimum and <= Maximum`）可簡化單一值的條件；合併多個業務判斷的屬性模式，仍應拆為具名的布林變數。
+ 多個值以元組傳遞時應為元素命名，不應以 `Item1`、`Item2` 存取。
+ 理由 : 讀者無需逐項解讀運算式即可理解判斷。
+ 範例 :
  ```csharp
  bool isWithinWorkingHours = localTime.Hour is >= OpeningHour and < ClosingHour;
  bool hasFreeCapacity = activeJobCount < MaxActiveJobCount;
  bool canStartJob = isWithinWorkingHours && hasFreeCapacity;
  if (!canStartJob) return;
  ```

### CW-1.6 自我文件化與有效註解

+ 註解應解釋 Why：業務規則、演算法取捨、規避外部 Bug 的原因；不應重複描述程式碼表面正在做的事。
+ XML 文件註解（`///`）應說明簽章無法表達的契約，如 `null` 回傳值的意義、單位與可能拋出的例外；不應只重述成員名稱。
+ 使用 `#pragma warning disable` 或 `!` 抑制警告時，應以註解說明抑制的理由。
+ 理由 : 過時或與程式碼矛盾的註解比沒有註解更具誤導性。
+ 範例 :
  ```csharp
  // 不符合：重複描述 What
  // 以換行字元合併各行
  string content = string.Join('\n', lines);

  // 符合：解釋 Why
  // 接收端的舊版解析器會將 \r 視為資料的一部分，因此固定使用 \n，不採用 Environment.NewLine
  string content = string.Join('\n', lines);
  ```

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 所有來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式，四項缺一不可。
+ 輸入違反前置條件時，必須立即中止處理並回報明確錯誤，指出欄位名稱與實際值；不得改用預設值或做猜測式修正。回報方式依 CW-5.3 選擇例外或回傳型別。
+ 未通過驗證的輸入不得進入內部狀態：邊界須將原始值轉換為已驗證的型別，內部程式碼只接受該型別。
+ 可為 Null 的參考型別只在編譯期檢查，不得視為對外部輸入的驗證。
+ 數值與日期須以 `TryParse` 或 `TryParseExact` 解析，並明確指定 `CultureInfo.InvariantCulture` 或輸入約定的文化特性。
+ `enum` 的轉型與 `Enum.TryParse` 會接受未定義的數值，須另以 `Enum.IsDefined` 檢查。
+ 以 `System.Text.Json` 還原序列化時，必要欄位須標示 `required`，並啟用 `RespectNullableAnnotations`；還原後仍須驗證長度、範圍與格式。未定義的擴充欄位可忽略（預設行為），已定義的欄位不符時一律失敗（AR-1）。
+ 理由 : 避免髒資料污染內部狀態。
+ 範例 :
  ```csharp
  public sealed record DeviceRegistration
  {
      private const int DeviceIdLength = 12;
      private const int MinimumSlot = 1;
      private const int MaximumSlot = 64;

      private DeviceRegistration(string deviceId, int slot)
      {
          DeviceId = deviceId;
          Slot = slot;
      }

      public string DeviceId { get; }
      public int Slot { get; }

      public static DeviceRegistration Parse(string? rawDeviceId, string? rawSlot) =>
          new(ParseDeviceId(rawDeviceId), ParseSlot(rawSlot));

      private static string ParseDeviceId(string? rawDeviceId)
      {
          if (rawDeviceId is not { Length: DeviceIdLength })
              throw new FormatException($"deviceId 的長度須為 {DeviceIdLength}，實際值為 '{rawDeviceId}'。");
          if (!rawDeviceId.All(char.IsAsciiHexDigitUpper))
              throw new FormatException($"deviceId 須為大寫十六進位字元，實際值為 '{rawDeviceId}'。");

          return rawDeviceId;
      }

      private static int ParseSlot(string? rawSlot)
      {
          if (!int.TryParse(rawSlot, NumberStyles.None, CultureInfo.InvariantCulture, out int slot))
              throw new FormatException($"slot 須為整數，實際值為 '{rawSlot}'。");
          if (slot is < MinimumSlot or > MaximumSlot)
              throw new FormatException($"slot 須介於 {MinimumSlot} 與 {MaximumSlot}，實際值為 {slot}。");

          return slot;
      }
  }
  ```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 絕不撰寫空的 `catch { }` 或 `catch (Exception) { }`；捕捉後只回傳 `null` 或預設值，亦屬吞沒例外。
+ 捕捉例外後，至少須記錄完整上下文日誌（例外物件、操作名稱與相關識別碼），或轉換為具備業務語意的領域例外向上傳遞。
+ 轉換時須將原例外傳入 `innerException`；原樣重新拋出時須使用 `throw;`，不得使用會重設堆疊追蹤的 `throw exception;`。
+ 捕捉範圍須限於能處理的例外型別，可搭配 `when` 篩選；`OperationCanceledException` 不得轉換為一般失敗，須讓它向上傳遞。
+ 啟動的 `Task` 須被 `await`，或由保存該 `Task` 的程式碼負責觀察其結果；不得以 `_ = RunAsync()` 捨棄，否則例外不會被察覺。
+ `async void` 只能用於事件處理常式，且其內部須自行捕捉並記錄例外。
+ 理由 : 例外被吞沒後錯誤不再可見，程式會在錯誤狀態下繼續執行。
+ 範例 :
  ```csharp
  public sealed class BackupException(string message, Exception innerException)
      : Exception(message, innerException);

  public static void CreateBackup(string sourcePath, string backupPath)
  {
      try
      {
          File.Copy(sourcePath, backupPath, overwrite: true);
      }
      catch (Exception exception) when (exception is IOException or UnauthorizedAccessException)
      {
          throw new BackupException($"無法將 {sourcePath} 備份至 {backupPath}。", exception);
      }
  }
  ```

### CW-5.3 不使用異常控制正常流程

+ 例外應僅用於非預期的錯誤狀況；可預期的業務分支應以明確的回傳型別表達，不應以拋出與捕捉例外實作。
+ 回傳型別應依分支內容選擇：
  - 只有「有值或無值」 : 回傳 `T?`，或採用 `bool TryXxx(..., out T value)` 形式。非同步方法不能使用 `out` 參數，應回傳 `Task<T?>`。
  - 失敗有多種原因或附帶資料 : C# 14 沒有內建的 `Result` 與可區分聯集型別，應以 `abstract record` 搭配巢狀的 `sealed record` 表達各種結果，並以 `switch` 運算式處理。
+ 標準函式庫同時提供兩種形式時，可預期的失敗應使用不拋出例外的版本，如 `TryParse`、`TryGetValue`、`FirstOrDefault`。
+ `switch` 運算式的 `_` 分支代表程式錯誤，應拋出 `UnreachableException`。
+ 理由 : 可預期的分支由回傳型別表達後，例外的出現即代表非預期的錯誤狀況。
+ 範例 :
  ```csharp
  public abstract record ReservationResult
  {
      private ReservationResult() { }

      public sealed record Reserved(int SeatNumber) : ReservationResult;
      public sealed record SoldOut(int WaitingCount) : ReservationResult;
  }

  public static string DescribeResult(ReservationResult result) => result switch
  {
      ReservationResult.Reserved reserved => $"已保留座位 {reserved.SeatNumber}",
      ReservationResult.SoldOut soldOut => $"已無座位，候補 {soldOut.WaitingCount} 人",
      _ => throw new UnreachableException(),
  };
  ```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 檔案控制代碼、資料庫連線、網路 Socket 與互斥鎖等非記憶體資源，必須透過 `using`、`await using` 或 `lock` 管理，確保發生例外時仍會釋放。
+ 實作 `IAsyncDisposable` 的資源於非同步方法中須使用 `await using`。
+ 不得只在正常執行路徑呼叫 `Dispose()` 或 `Close()`，亦不得依賴終結器釋放資源。
+ 互斥鎖須使用 `lock` 陳述式，不得手動配對 `Monitor.Enter` 與 `Monitor.Exit`。需跨越 `await` 時使用 `SemaphoreSlim`，並將其 `Release()` 包裝為 `IDisposable`，由 `using` 釋放。
+ 以欄位持有自行建立之資源的型別，須實作 `IDisposable` 或 `IAsyncDisposable`，並由其擁有者以上述方式釋放；直接持有原生控制代碼時須使用 `SafeHandle`。
+ `using` 宣告於所在區塊結束時才釋放；需要提早釋放時，須改用具明確區塊的 `using` 陳述式。
+ 理由 : 若釋放動作只存在於正常執行路徑，例外發生時釋放即被跳過，資源持續被佔用。
+ 範例 :
  ```csharp
  public static async Task CopyFileAsync(
      string sourcePath, string destinationPath, CancellationToken cancellationToken)
  {
      await using FileStream source = File.OpenRead(sourcePath);
      await using FileStream destination = File.Create(destinationPath);
      await source.CopyToAsync(destination, cancellationToken);
  }
  ```

### CW-5.5 併發安全與執行緒紀律

+ 避免多執行緒共享可變狀態：各工作應處理各自的資料並回傳結果，以 `Task.WhenAll` 取得全部結果後再彙整，不由多個工作直接修改同一個集合。
+ 必須共享時，單一計數應優先使用 `Interlocked`，鍵值資料優先使用 `ConcurrentDictionary<TKey, TValue>`；需要同時更新多個欄位時使用 `lock`。
+ 鎖物件應為 `private readonly System.Threading.Lock` 欄位；不應鎖定 `this`、`Type` 物件或字串。
+ 鎖的取得順序 : 需要取得多把鎖時，所有程式路徑應依一致的順序取得。
+ 臨界區範圍 : `lock` 區塊應只包含讀寫共享狀態的敘述，與共享狀態無關的計算移至鎖外。
+ 持有鎖期間的 I/O（NON-NEGOTIABLE）: 絕不在持有鎖的期間執行耗時的外部網路 I/O。編譯器禁止在 `lock` 區塊內使用 `await`，但不會阻止同步呼叫、`Task.Result`，以及持有 `SemaphoreSlim` 期間的 `await`；三者皆受本項約束。
+ 理由 : 不共享可變狀態即無須以鎖協調；於鎖外執行網路 I/O，可避免其他執行緒因外部回應時間而停滯。
+ 範例 :
  ```csharp
  // 各工作不共享狀態，完成後彙整
  public static async Task<long> CountLinesAsync(
      IReadOnlyList<string> paths, CancellationToken cancellationToken)
  {
      long[] lineCounts = await Task.WhenAll(
          paths.Select(path => CountFileLinesAsync(path, cancellationToken)));
      return lineCounts.Sum();
  }

  // 必須共享時，網路 I/O 與驗證於鎖外完成
  public sealed class ExchangeRateCache(HttpClient httpClient)
  {
      private readonly HttpClient _httpClient = httpClient;
      private readonly Lock _syncRoot = new();
      private ExchangeRate? _latestRate;
      private int _refreshCount;

      public async Task RefreshAsync(Uri endpoint, CancellationToken cancellationToken)
      {
          string rawRate = await _httpClient.GetStringAsync(endpoint, cancellationToken);
          ExchangeRate validatedRate = ExchangeRate.Parse(rawRate);

          lock (_syncRoot)
          {
              _latestRate = validatedRate;
              _refreshCount++;
          }
      }
  }
  ```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 進行任何結構重構前，必須先確保目標程式碼具備自動化單元測試；缺少時須先補齊並確認通過。
+ 重構必須以小步提交進行，每次提交前須執行 `dotnet test` 並全數通過。
+ 重構不得改變外部可觀察行為。對其他組件公開的簽章、拋出的例外型別與序列化後的欄位名稱，皆屬外部可觀察行為。
+ 將 `class` 改為 `record` 會改變相等性比較與 `ToString()` 的結果，將 `IEnumerable<T>` 的延後執行改為立即具體化會改變執行時點；此類變更須先有測試涵蓋，外部可觀察到差異時不得視為重構。
+ 理由 : 自動化單元測試是驗證行為未改變的依據，小步提交使每一步的驗證範圍可控。
+ 範例 : 抽出區域函式並執行 `dotnet test` 後提交，再將它改為 `private static` 方法、執行測試後另行提交。

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

+ 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
  - SQL : 必須以 `DbParameter` 傳入外部資料，不得以字串串接或插補字串組成 `CommandText`。資料表與欄位名稱無法參數化，須由程式內的固定對照表選出。
  - 外部程式 : 必須以 `ProcessStartInfo.ArgumentList` 逐一加入引數，不得將外部資料串接至 `Arguments`，亦不得經由 `cmd /c` 或 `sh -c` 執行含外部資料的指令。
  - 規則運算式 : 外部資料作為樣式中的字面文字時，須先以 `Regex.Escape` 處理。
+ 輸出編碼 : 資料輸出至其他直譯情境前，須依該情境編碼。
  - HTML : 使用 `HtmlEncoder.Default.Encode`。
  - URL 的路徑片段與查詢值 : 使用 `Uri.EscapeDataString`。
  - JSON 與 XML : 由 `JsonSerializer` 與 `XmlWriter`（或 `XElement`）產生，不得以字串串接組成。
+ 已通過 CW-5.1 驗證的資料，用於查詢、指令或輸出時仍受本條約束。
+ 理由 : 未編碼的輸出與未隔離的外部資料會被當成程式碼或指令執行。
+ 範例 :
  ```csharp
  public static async Task<long?> FindCustomerIdAsync(
      DbConnection connection, string email, CancellationToken cancellationToken)
  {
      await using DbCommand command = connection.CreateCommand();
      command.CommandText = "SELECT id FROM customers WHERE email = @email";

      DbParameter emailParameter = command.CreateParameter();
      emailParameter.ParameterName = "@email";
      emailParameter.Value = email;
      command.Parameters.Add(emailParameter);

      object? customerId = await command.ExecuteScalarAsync(cancellationToken);
      return customerId is null or DBNull
          ? null
          : Convert.ToInt64(customerId, CultureInfo.InvariantCulture);
  }

  public static string RenderGreeting(string displayName) =>
      $"<p>{HtmlEncoder.Default.Encode(displayName)}</p>";
  ```

## Governance

+ 效力 : 同一事項另有規約規範時，以規約為準；規約未規範的事項依本指南，本指南未規範的事項依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目與細則，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離強度為應的條目時，須說明衝突與理由。本指南「不採用的條目」屬對憲章的偏離，須於規約設計時一併記載。
+ 規約決定事項 : 參數物件的「參數過多」門檻。
+ 修訂程序 : 修訂須經開發人員確認並以版本控管；修訂後須重跑依本指南展開的規約與其後的程式撰寫。所依據的憲章或知識文件修訂時，須重新生成本指南。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其內容未經說明不偏離本指南；撰寫程式與審查變更時，逐條核對適用的要求。
+ 版本紀錄 :
  - 1.0.0 : 初版。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。

**Version**: 1.0.1 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
