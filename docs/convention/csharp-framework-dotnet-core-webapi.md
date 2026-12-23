<!-- 規約文獻預案 : 依據 docs/guidance/program-design.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/csharp-framework-dotnet-core-webapi.md -->
<!-- ASP.NET Core 10 Web API 規約 : 依「06 規約組合」的框架規約描述範本撰寫，情境為控制器式的 Web API -->
<!-- 版本 : 採用 ASP.NET Core 10.0.16（.NET 10，支援 C# 14），與 C# 指南的方向（C# 14）相符 -->
<!-- 資安 : 截至 2026-12-23，ASP.NET Core 與 .NET 執行階段已公布的公告皆於 10.0.16 修正；最低修正版本為 10.0.16 -->
<!-- 範本基礎 : C# 語言範式指南（標準）；專案採用其他等級時，將參考文件的檔名改為 csharp-programming-paradigms-strict.md 或 csharp-programming-paradigms-prototype.md -->
<!-- 框架機制 : 2026-12-23 依 ASP.NET Core 10.0.16（https://github.com/dotnet/aspnetcore/tree/v10.0.16）、.NET 執行階段 10.0.16（https://github.com/dotnet/runtime/tree/v10.0.16）與 Microsoft.Extensions.Http.Resilience 10.11.1（https://github.com/dotnet/extensions/tree/v10.11.1）的原始碼，以及 Microsoft Learn 文件（https://learn.microsoft.com/aspnet/core/）核對；升級版本時須重新核對 -->
<!-- 專案設定 : C# 語言範式指南（標準）沒有交由規約決定的非數值設定 -->
<!-- 範圍 : 不含 Minimal API、身分驗證、資料存取框架（如 Entity Framework Core）與測試框架，皆另立規約 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : C#

# ASP.NET Core 10 Web API 規約

## 宣告

+ 規約名稱 : ASP.NET Core 10 Web API 規約
+ 輸出文件 : `.claude/memory/convention/csharp-framework-dotnet-core-webapi.md`
+ 情境 : ASP.NET Core 10 Web API，控制器式

## 參考文件

+ 語言範式指南 : `.claude/memory/guideline/csharp-programming-paradigms-standard.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 防禦性編程、錯誤處理與資源安全原理憲章 : `.claude/memory/constitution/defensive-programming-error-handling-and-resource-safety.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **語言範式指南** 為範本撰寫基礎，逐項將指南條目詮釋為 **{{情境}}** 的實行範本。
+ **容錯、可演進性與簡潔性原理憲章** 的 SD-5.1，以及 **防禦性編程、錯誤處理與資源安全原理憲章** 的 CW-5.8 於框架機制層面的寫法，直接寫為規約條目；其餘憲章條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 專案另有外部資安標準時，於本規約引用作為強制約束；標準的內容不依模型的記憶寫入。
+ 框架機制 :
  - 輸入驗證 : 模型繫結與模型驗證於動作方法執行前完成。控制器標示 `[ApiController]` 時，驗證失敗自動回傳 HTTP 400 與 `ValidationProblemDetails`；設定 `SuppressModelStateInvalidFilter` 為 `true` 會停用此行為。
  - 可為 Null 的型別 : 專案啟用 `Nullable` 時，不可為 Null 的參考型別屬性與參數，驗證時視為標示 `[Required(AllowEmptyStrings = true)]`，JSON 本文中的空字串可通過驗證。
  - 繫結來源 : `[ApiController]` 依型別與名稱推論來源：已註冊於 DI 容器的複雜型別為服務，其他複雜型別為請求本文，名稱與路由範本相符者為路由，其餘為查詢字串。
  - JSON : 控制器預設以 `System.Text.Json` 處理請求與回應，選項由 `AddJsonOptions` 設定。
  - JSON 的寬鬆預設 : 讀取時不區分欄位名稱大小寫、接受以字串表示的數值、忽略未宣告的欄位，欄位重複時不回報錯誤；`NumberHandling`、`UnmappedMemberHandling` 與 `AllowDuplicateProperties` 可改變後三項。實值型別的欄位缺少時不回報錯誤，保留預設值；屬性標示 `required` 或 `[JsonRequired]` 時，缺少欄位會使還原序列化失敗，並回傳 HTTP 400。
  - 輸出編碼 : 未設定 `JsonSerializerOptions.Encoder` 時，控制器的 JSON 輸出使用 `JavaScriptEncoder.UnsafeRelaxedJsonEscaping`，不跳脫 `<`、`>`、`&` 等 HTML 敏感字元；設定為 `JavaScriptEncoder.Default` 時跳脫。`ContentResult` 直接輸出字串，不進行編碼。
  - 本文大小 : Kestrel 的 `MaxRequestBodySize` 預設為 30,000,000 位元組，設為 `null` 時不限制。
  - 例外處理 : `UseExceptionHandler` 加入的中介軟體攔截其後的中介軟體與端點拋出的例外，並依註冊順序呼叫 `IExceptionHandler`，直到 `TryHandleAsync` 回傳 `true`；只註冊 `IExceptionHandler` 而未加入該中介軟體時，不會被呼叫。皆未處理時，由設定的路徑、處理函式或 `AddProblemDetails` 註冊的 Problem Details 產生回應。用戶端已中斷連線時，`OperationCanceledException` 與 `IOException` 不交由 `IExceptionHandler` 處理；回應未開始時，狀態碼設為 499。
  - 例外日誌 : 自 .NET 10 起，`TryHandleAsync` 回傳 `true` 的例外，中介軟體預設不輸出日誌與診斷；`ExceptionHandlerOptions.SuppressDiagnosticsCallback` 回傳 `false` 時恢復輸出。
  - 服務生命週期 : Scoped 服務在同一個請求內共用一個實例，Singleton 服務由所有請求共用，Transient 服務每次解析皆建立實例。Singleton 直接注入 Scoped 服務時，該服務的行為等同 Singleton；預設只有開發環境會檢查並拋出例外。Singleton 可由 `IServiceScopeFactory` 建立的範圍解析 Scoped 服務。`IExceptionHandler` 的生命週期為 Singleton。
  - 資源釋放 : 由容器建立的 `IDisposable` 服務由容器釋放；Scoped 與 Transient 服務於請求結束時釋放，解析服務的程式碼不負責釋放。
  - 請求的併發 : 不同請求可能同時執行，並共用 Singleton 服務的狀態。`HttpContext` 不是執行緒安全。
  - 取消 : 動作方法的 `CancellationToken` 參數繫結至 `HttpContext.RequestAborted`，用戶端中斷連線時觸發；未傳遞給下層呼叫時，下層的作業不會隨之取消。
  - 請求超時 : 伺服器預設不限制請求的處理時間。`AddRequestTimeouts` 與 `UseRequestTimeouts` 只加入機制，另設定時限才會生效；到達時限時觸發 `HttpContext.RequestAborted`，不會強制中止執行中的程式碼。因此拋出的 `OperationCanceledException` 傳遞至該中介軟體，且回應未開始時，預設回傳 HTTP 504。附加偵錯工具時不觸發。
  - 外部呼叫 : `HttpClient.Timeout` 預設為 100 秒，超時時拋出 `TaskCanceledException`，其內部例外為 `TimeoutException`。`AddHttpClient` 註冊的具型別用戶端為 Transient；由 Singleton 持有時，可能無法反映 DNS 變更。
  - 重試 : `AddStandardResilienceHandler` 由 `Microsoft.Extensions.Http.Resilience` 套件提供，包含並行限制、總超時、重試、熔斷與單次超時，並將 `HttpClient.Timeout` 設為無限，改由總超時與單次超時控制；預設對所有 HTTP 方法重試，包含 POST，`DisableForUnsafeHttpMethods` 停用對 POST、PATCH、PUT、DELETE 與 CONNECT 的重試。
  - 設定檔驗證 : 選項類別以 `ValidateDataAnnotations` 啟用驗證，預設於首次取用時執行；加上 `ValidateOnStart` 時於應用程式啟動時執行。巢狀物件與集合元素預設不驗證，屬性標示 `[ValidateObjectMembers]` 或 `[ValidateEnumeratedItems]` 時才驗證。
+ 專案設定 : 無
+ 指南交由規約決定的非數值設定，依上列專案設定寫入對應的條目，並附上設定檔片段；未列出者不自行決定，列於總結。
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 每個條目的實行範本附上可直接套用的程式碼或設定檔片段，不只以文字說明寫法。
+ 實行範本只使用 **{{情境}}** 支援的功能，並符合本規約的所有條目；版本差異影響寫法時，寫明適用的版本，並於總結逐一列出供查證。
+ 框架的預設行為已符合條目時，寫明依賴的預設行為，不重複實作。
+ **{{情境}}** 為測試框架時，**防禦性編程、錯誤處理與資源安全原理憲章** 的 CW-5.7 直接寫為規約條目，以該框架的功能落實測試的結構、獨立性與命名；測試的取材與範圍不寫入。不是測試框架時，CW-5.7 不寫入。
+ 檔案結構與量化門檻不寫入，框架規定的檔案位置除外。
+ 實行範本需要憲章與指南未界定的數值時，如超時時間與重試次數，以具名常數表示並註明僅為示意；檢核項目只判定是否設定，不判定數值。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 框架版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依程式碼與專案設定檔的內容判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
