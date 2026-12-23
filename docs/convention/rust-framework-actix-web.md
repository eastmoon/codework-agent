<!-- 規約文獻預案 : 依據 docs/guidance/program-design.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/rust-framework-actix-web.md -->
<!-- Actix Web 4.24 規約 : 依「06 規約組合」的框架規約描述範本撰寫，情境為以 JSON 為主的 HTTP 服務 -->
<!-- 版本 : Actix Web 4.24 需要 Rust 1.89 以上；Rust 指南的方向為 Rust 1.85，因此範例維持 1.85 的語法與標準函式庫，以 1.89 以上編譯。支援 Rust 1.85 的最後版本為 4.12.1，但受多則資安公告影響，因此不採用 -->
<!-- 資安 : 截至 2026-12-23，已公開的公告於 actix-web 4.24.1、actix-http 3.23.3、actix-router 0.5.9 與 awc 3.11.3 修正；相依套件的版本不低於這些版本 -->
<!-- 範本基礎 : Rust 語言範式指南（標準）；專案採用其他等級時，將參考文件的檔名改為 rust-programming-paradigms-strict.md 或 rust-programming-paradigms-prototype.md -->
<!-- 框架機制 : 2026-12-23 依 actix-web 4.24.2、awc 3.11.3 原始碼與 Actix 官方文件核對；升級版本時須重新核對 -->
<!-- 專案設定 : Rust 語言範式指南（標準）沒有交由規約決定的非數值設定 -->
<!-- 範圍 : 不含 WebSocket、身分驗證、樣板引擎、資料存取框架（如 SQLx、Diesel）、日誌框架與測試框架，皆另立規約 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : Rust

# Actix Web 4.24 規約

## 宣告

+ 規約名稱 : Actix Web 4.24 規約
+ 輸出文件 : `.claude/memory/convention/rust-framework-actix-web.md`
+ 情境 : Actix Web 4.24 HTTP 服務

## 參考文件

+ 語言範式指南 : `.claude/memory/guideline/rust-programming-paradigms-standard.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 防禦性編程、錯誤處理與資源安全原理憲章 : `.claude/memory/constitution/defensive-programming-error-handling-and-resource-safety.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **語言範式指南** 為範本撰寫基礎，逐項將指南條目詮釋為 **{{情境}}** 的實行範本。
+ **容錯、可演進性與簡潔性原理憲章** 的 SD-5.1，以及 **防禦性編程、錯誤處理與資源安全原理憲章** 的 CW-5.8 於框架機制層面的寫法，直接寫為規約條目；其餘憲章條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 專案另有外部資安標準時，於本規約引用作為強制約束；標準的內容不依模型的記憶寫入。
+ 框架機制 :
  - 編譯環境 : Actix Web 4.24 以 Rust 1.89 以上編譯；Rust 1.85 的語法與標準函式庫可於該環境使用。
  - 工作執行緒 : `HttpServer` 啟動多個工作執行緒，預設數量為可用的平行度，各自建立一份應用程式。處理函式與擷取器中的阻塞呼叫，會使同一個工作執行緒的其他請求等待。
  - 阻塞工作 : `web::block` 於執行緒池執行同步函式，回傳的結果外層為 `Result<R, BlockingError>`，函式本身的 `Result` 位於內層。閉包與回傳值的型別受 `Send + 'static` 限制。
  - 共用狀態 : `web::Data<T>` 以 `Arc` 共用資料；於 `HttpServer::new` 的閉包外建立並複製時，所有工作執行緒共用同一份，於閉包內建立時各執行緒各有一份。擷取未註冊的型別時，回傳 HTTP 500。
  - 擷取器 : `web::Path<T>`、`web::Query<T>`、`web::Json<T>` 與 `web::Form<T>` 於呼叫處理函式之前，以 `serde` 反序列化請求；失敗時不執行處理函式。
  - 擷取失敗的回應 : 路徑參數預設回傳 HTTP 404，查詢參數預設回傳 400；JSON 本文的內容類型不符時回傳 415，超過大小上限時回傳 413，其他解析失敗回傳 400。各擷取器的設定型別以 `error_handler` 改寫，如 `JsonConfig` 與 `PathConfig`。
  - 處理函式中的擷取錯誤 : 參數宣告為 `Result<T, E>` 或 `Option<T>` 時，擷取失敗仍執行處理函式；`Option<T>` 失敗時為 `None`，不保留錯誤原因。
  - 輸入驗證 : 反序列化只檢查型別與必要欄位，不檢查長度、範圍與格式。`#[serde(try_from = "...")]` 使反序列化經過 `TryFrom`，轉換失敗時擷取失敗。
  - 未知欄位 : `serde` 預設忽略未宣告的欄位，`#[serde(deny_unknown_fields)]` 改為反序列化失敗；`#[serde(default)]` 使缺少的欄位採用預設值。
  - 本文大小 : 預設上限為 JSON 2 MiB、表單 32 KiB、`Bytes` 與 `String` 256 KiB，分別由 `JsonConfig`、`FormConfig` 與 `PayloadConfig` 的 `limit` 設定；以 `web::Payload` 讀取串流時，不套用這些上限。
  - 請求的解壓縮 : `compress-brotli`、`compress-gzip` 與 `compress-zstd` 為預設啟用的功能，啟用任一項時，上述擷取器依 `Content-Encoding` 自動解壓縮本文；三項皆停用時，不解壓縮。
  - 錯誤轉換 : 處理函式回傳 `Result<T, E>`，`E` 實作 `ResponseError` 時轉換為回應。`status_code` 預設為 500，`error_response` 預設以 `Display` 的內容作為純文字本文，因此內部錯誤的訊息會傳送至用戶端。
  - 錯誤紀錄 : `middleware::Logger` 記錄回應所附的錯誤，預設層級為 `debug`，由 `error_log_level_fn` 調整；未啟用此中介軟體或紀錄層級高於 `debug` 時，沒有該紀錄。
  - 請求紀錄 : `middleware::Logger` 的 `%r` 包含查詢字串；`%{redacted}r` 將查詢參數的值取代為 `***`。
  - 輸出編碼 : `HttpResponse::json` 與 `web::Json` 以 JSON 序列化。`body` 與 `web::Html` 直接輸出內容，不進行 HTML 編碼；Actix Web 不提供 HTML 編碼函式。
  - 伺服器的超時 : `client_request_timeout` 只限制讀取請求標頭的時間，預設為 5 秒；沒有限制處理函式執行時間的內建設定。`shutdown_timeout` 為正常關閉時等待請求完成的時間，預設為 30 秒，逾時的工作執行緒強制結束。
  - 外部呼叫 : Actix Web 不提供呼叫外部服務的用戶端。`awc` 為同一專案的獨立套件，`ClientBuilder::timeout` 限制收到回應之前的總時間，預設為 5 秒，`disable_timeout` 停用；該時間不涵蓋讀取回應本文，本文的超時預設停用，由 `ClientResponse::timeout` 設定。
  - 其他作業的超時 : `actix_web::rt::time::timeout` 限制 future 的執行時間，超時時回傳 `Err` 並捨棄該 future；已於 `web::block` 開始執行的函式不會因此中止。
  - 進入點 : `#[actix_web::main]` 建立執行環境並執行非同步的 `main`；`HttpServer::run` 的 future 於伺服器停止後完成，回傳 `std::io::Result<()>`。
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
