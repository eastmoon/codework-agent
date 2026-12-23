<!-- 規約文獻預案 : 依據 docs/guidance/program-design.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/cpp-framework-drogon.md -->
<!-- Drogon 1.9 規約 : 依「06 規約組合」的框架規約描述範本撰寫，情境為以協程撰寫處理函式的 HTTP 服務 -->
<!-- 版本 : Drogon 1.9.14；協程需要 C++20，與 C++ 語言範式指南（標準）的方向相符 -->
<!-- 資安 : 截至 2026-12-23，1.9.14 仍受 CVE-2023-26137 與 CVE-2023-26138（標頭與 Cookie 的 CR/LF 注入）影響，修正已併入 master 但尚未發布；GHSA-hv4q-wjv9-x524（multipart 解析的越界讀取）的剩餘修正亦同；CVE-2026-94143 與 CVE-2026-94144（ORM 的 Mapper::orderBy 與 Criteria 的 JSON 建構子）的議題未關閉，1.9.14 的原始碼仍將欄位名稱直接併入 SQL，ORM Mapper 不在本規約範圍 -->
<!-- 範本基礎 : C++ 語言範式指南（標準），方向為 C++20；專案採用其他等級時，將參考文件的檔名改為 cpp-programming-paradigms-strict.md 或 cpp-programming-paradigms-prototype.md -->
<!-- 框架機制 : 2026-12-23 依 Drogon v1.9.14 原始碼與 drogon-docs 核對；升級版本時須重新核對 -->
<!-- 專案設定 : C++ 語言範式指南（標準）將識別字的書寫樣式交由規約決定；採用 Drogon 公開介面與範例的樣式 -->
<!-- 範圍 : 含內建的 DbClient 與 CSP 視圖；不含 WebSocket、Redis、ORM Mapper 與測試框架，皆另立規約 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : C++

# Drogon 1.9 規約

## 宣告

+ 規約名稱 : Drogon 1.9 規約
+ 輸出文件 : `.claude/memory/convention/cpp-framework-drogon.md`
+ 情境 : Drogon 1.9 HTTP 服務，協程處理函式

## 參考文件

+ 語言範式指南 : `.claude/memory/guideline/cpp-programming-paradigms-standard.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 防禦性編程、錯誤處理與資源安全原理憲章 : `.claude/memory/constitution/defensive-programming-error-handling-and-resource-safety.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **語言範式指南** 為範本撰寫基礎，逐項將指南條目詮釋為 **{{情境}}** 的實行範本。
+ **容錯、可演進性與簡潔性原理憲章** 的 SD-5.1，以及 **防禦性編程、錯誤處理與資源安全原理憲章** 的 CW-5.8 於框架機制層面的寫法，直接寫為規約條目；其餘憲章條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 專案另有外部資安標準時，於本規約引用作為強制約束；標準的內容不依模型的記憶寫入。
+ 框架機制 :
  - 事件迴圈 : 每個 IO 執行緒執行一個事件迴圈，依序處理請求、回呼與計時器；處理函式中的阻塞呼叫會使同一個迴圈的其他請求等待。IO 執行緒數預設為 1，由 `number_of_threads` 或 `setThreadNum` 設定。
  - 控制器 : 每個控制器類別只有一個實例，存續至程式結束；IO 執行緒多於一個時，處理函式可能於多個執行緒同時執行，並共用成員變數。
  - 協程 : Drogon 提供 `Task<T>` 與名稱以 `Coro` 結尾的非同步介面，處理函式可回傳 `Task<HttpResponsePtr>`。`co_await` 期間執行緒可處理其他請求，恢復執行時可能位於不同的執行緒。
  - 協程的生命週期 : 以參考傳入的參數與 lambda 的擷取，可能於協程暫停期間失效；`async_func` 使 lambda 的擷取存續至協程結束。例外離開 `AsyncTask` 時程式終止；離開 `Task` 時於 `co_await` 處重新拋出。
  - 協程的回傳值 : `execSqlCoro` 與 `sendRequestCoro` 的 `co_await` 結果，為暫時的等待物件內部資料的 `const` 參考；以值接收時複製結果，以 `const auto&` 或 `auto&&` 接收時，參考於該敘述結束後失效。
  - 例外處理 : 處理函式拋出衍生自 `std::exception` 的例外時，交由 `setExceptionHandler` 設定的函式；未設定時記錄錯誤並回傳 HTTP 500。其他型別的例外只記錄錯誤，不回傳回應。非協程的非同步回呼中拋出的例外，不在此攔截範圍內。
  - 路徑參數 : 映射至處理函式參數的 `int`、`long`、`long long`、`unsigned long`、`unsigned long long` 與浮點數，以 `std::stoi` 等函式轉換，無法轉換或超出範圍時回傳 HTTP 400；`unsigned int`、`short` 等其他整數型別以 `std::stringstream` 轉換，失敗時不回報錯誤，處理函式仍會執行。數字之後的多餘字元會被忽略，如 `12abc` 轉換為 12；空值轉換為該型別的預設值。長度與業務範圍不檢查。
  - 請求參數 : `getParameter` 於參數不存在時回傳空字串；`getOptionalParameter` 於參數不存在與轉換失敗時皆回傳空的 `std::optional`，兩者無法區分。
  - JSON 本文 : `getJsonObject` 於內容類型不是 `application/json`、本文為空或解析失敗時，回傳空的 `shared_ptr`；內容類型不符與解析失敗的原因由 `getJsonError` 取得。只解析語法，不檢查欄位的型別、長度與範圍。
  - 本文大小 : `client_max_body_size` 限制請求本文的大小，預設為 1M。
  - 輸出編碼 : CSP 視圖的 `[[ ]]`、`{% %}` 與 `$$` 皆直接輸出，不進行 HTML 編碼；`HttpViewData::htmlTranslate` 將 `"`、`&`、`<` 與 `>` 轉換為 HTML 編碼，不轉換單引號。`setBody` 直接輸出內容，不進行編碼。
  - 標頭輸出 : `addHeader`、`addCookie` 與 `newRedirectionResponse` 的內容直接寫入標頭，不檢查也不移除 CR 與 LF；內容含 CR 與 LF 時，會形成額外的標頭或回應。`HttpClient` 送出的請求標頭亦同。
  - 資料庫查詢 : `execSqlCoro` 將 SQL 敘述之後的引數綁定至預留位置，PostgreSQL 為 `$1`、`$2`，MySQL 為 `?`；併入 SQL 字串的內容不經綁定。失敗時於 `co_await` 處拋出衍生自 `DrogonDbException` 的例外。
  - 交易 : `Transaction` 物件解構時，尚未提交或復原者自動執行 commit；敘述執行失敗時自動復原。因其他例外離開範圍時，已執行的敘述仍會提交，除非先呼叫 `rollback`。
  - 同步介面 : `execSqlSync` 與回傳結果的 `HttpClient::sendRequest` 會阻塞目前的執行緒；於用戶端所屬的事件迴圈呼叫後者會造成死鎖。`FastDbClient` 只能於 IO 執行緒或主執行緒使用，其同步介面會造成永久阻塞。
  - 外部呼叫的超時 : `HttpClient` 的 `sendRequest` 與 `sendRequestCoro` 以 `timeout` 參數設定秒數，預設為 0，表示不限時；`sendRequestCoro` 超時時拋出 `HttpException`。
  - 資料庫的超時 : `DbClient` 以設定檔的 `timeout` 或 `setTimeout` 設定秒數，預設為 -1，表示不限時；超時時產生 `TimeoutError`。
+ 專案設定 : 識別字的書寫樣式於 `.clang-tidy` 的 `readability-identifier-naming` 設定；類別與結構為 `CamelCase`，函式、參數與變數為 `camelBack`，私有成員變數為 `camelBack` 加後綴 `_`，常數與列舉成員為 `CamelCase` 加前綴 `k`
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
