<!-- 規約文獻預案 : 依據 docs/guidance/program-design.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/typescript-framework-angular.md -->
<!-- Angular 22 規約 : 依「06 規約組合」的框架規約描述範本撰寫，情境為獨立元件與 Signals 的用戶端渲染 -->
<!-- 版本 : Angular 22.3.4 搭配 Angular CLI 22.3.2 與 RxJS 7.8.2；支援 TypeScript 6.0（不含 6.1），與 TypeScript 指南的方向（TypeScript 6）相符；TypeScript 的最新版本為 7，不在支援範圍，安裝時固定於 6.0。開發環境需要 Node.js 22.22.3 以上的 22、24.15.0 以上的 24，或 26 以上 -->
<!-- 資安 : 2026-12-23 查詢 OSV 與 npm，core、common、compiler、compiler-cli、platform-browser 22.3.4，Angular CLI 與 build 22.3.2，以及 RxJS 7.8.2 皆沒有已知公告；22.0.0 至 22.1.0 受已修正的公告影響，最低修正版本為 22.1.1 -->
<!-- 範本基礎 : TypeScript 語言範式指南（標準）；專案採用其他等級時，將參考文件的檔名改為 typescript-programming-paradigms-strict.md 或 typescript-programming-paradigms-prototype.md -->
<!-- 框架機制 : 2026-12-23 依 Angular 22.3.4、Angular CLI 22.3.2 與 RxJS 7.8.2 的原始碼，以及 Angular 22.3.4 原始碼內的官方文件（adev/src/content）核對；升級版本時須重新核對 -->
<!-- 專案設定 : TypeScript 語言範式指南（標準）將 noImplicitOverride、編譯選項與執行環境版本交由規約決定；noImplicitOverride 於 Angular CLI 的嚴格專案已預設啟用，lib 於 Angular CLI 的專案未設定，因此另行指定 -->
<!-- 範圍 : 不含伺服器渲染、NgModule、路由、表單（含 Signal Forms）與測試框架，皆另立規約；畫面的風格、元件與互動依 docs/guidance/user-interface-design.md -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : Typescript

# Angular 22 規約

## 宣告

+ 規約名稱 : Angular 22 規約
+ 輸出文件 : `.claude/memory/convention/typescript-framework-angular.md`
+ 情境 : Angular 22，獨立元件與 Signals，用戶端渲染

## 參考文件

+ 語言範式指南 : `.claude/memory/guideline/typescript-programming-paradigms-standard.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 防禦性編程、錯誤處理與資源安全原理憲章 : `.claude/memory/constitution/defensive-programming-error-handling-and-resource-safety.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **語言範式指南** 為範本撰寫基礎，逐項將指南條目詮釋為 **{{情境}}** 的實行範本。
+ **容錯、可演進性與簡潔性原理憲章** 的 SD-5.1，以及 **防禦性編程、錯誤處理與資源安全原理憲章** 的 CW-5.8 於框架機制層面的寫法，直接寫為規約條目；其餘憲章條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 專案另有外部資安標準時，於本規約引用作為強制約束；標準的內容不依模型的記憶寫入。
+ 框架機制 :
  - 編譯環境 : Angular 22.3 支援 TypeScript 6.0 以上、6.1 以下（不含 6.1）。Angular CLI 建立的專案將 `target` 設為 `ES2022`，未設定 `lib`，因此只載入 ES2022 與 DOM 的型別宣告；`target` 低於 `ES2022` 時，Angular CLI 改為 `ES2022`。
  - 執行環境 : Angular 22 支援 2026-05-07 時 Baseline「widely available」所列的瀏覽器；`lib` 只提供型別宣告，不為瀏覽器補上缺少的 API。
  - 樣板的型別檢查 : `strictTemplates` 未設定時為 `true`，設為 `false` 時才停用。
  - API 的穩定性 : `signal`、`computed`、`linkedSignal`、`effect`、`toSignal`、`toObservable`、`takeUntilDestroyed`、`resource`、`rxResource` 與 `httpResource` 為穩定版，後三者自 22.0 起穩定；`debounced` 與 `resourceFromSnapshots` 為實驗性，`pendingUntilEvent` 與 `ErrorHandler.onViewError` 使用的 `ErrorDetails` 為開發者預覽，成為穩定版之前可能變更。
  - 獨立元件 : 元件、指令與管道預設為獨立的，不需標示 `standalone: true`；獨立元件以 `imports` 列出樣板使用的依賴。
  - 變更偵測 : 預設不使用 Zone.js，由通知觸發：樣板讀取的 signal 變更、樣板或 host 的事件處理、`markForCheck`（`AsyncPipe` 自動呼叫）與 `ComponentRef.setInput`。於計時器或 Promise 中直接修改一般欄位不觸發，畫面不更新。提供 `provideZoneChangeDetection` 時改用 Zone.js。
  - OnPush : 元件的策略預設為 `OnPush`；`Eager` 為每次都檢查，`Default` 為 `Eager` 的已棄用名稱。`OnPush` 元件於輸入的參考變更、元件或其子元件處理事件、樣板讀取的 signal 變更，或標記為待檢查時檢查。
  - Signal : 以 `Object.is` 比較新舊值，相同時不通知；直接修改既有物件或陣列後設定同一參考，視為沒有變更。`asReadonly` 只移除寫入方法，不防止修改內部的物件。
  - 衍生值 : `computed` 延遲計算並快取結果，為唯讀；`linkedSignal` 於來源變更時重新計算，並可另外寫入。
  - Effect : 於變更偵測期間執行，至少執行一次；元件的 effect 於該元件檢查前執行，元件以外建立者於所有元件檢查前執行。只追蹤同步讀取的 signal，`await` 之後的讀取不追蹤。預設可寫入 signal，`allowSignalWrites` 已棄用且沒有作用。`onCleanup` 登記的函式於下次執行前與銷毀時執行；建立時所在的元件或服務銷毀時，effect 自動銷毀，設定 `manualCleanup` 時除外。
  - 注入 : `inject`、`effect`、`toSignal`、`resource` 與 `httpResource` 只能於注入環境呼叫，如建構函式與欄位初始化；除 `inject` 外，於其他位置建立時以 `injector` 選項指定。
  - 資源釋放 : `DestroyRef.onDestroy` 與 `ngOnDestroy` 於元件銷毀時執行；`takeUntilDestroyed` 於銷毀時結束 Observable，`AsyncPipe` 與 `toSignal` 自動取消訂閱，`resource` 與 `httpResource` 中止進行中的載入。直接呼叫 `subscribe` 時不自動取消。
  - 輸入 : `input` 為唯讀的 signal，`input.required` 於編譯期檢查是否提供；型別只於編譯期檢查，不驗證執行期的外部資料。
  - HTTP 請求 : `HttpClient` 預設於根注入器提供，`provideHttpClient` 用於設定攔截器等功能；預設以 `fetch` 執行，加入 `withXhr` 時改用 `XMLHttpRequest`。請求於訂閱時發出，每次訂閱各發出一次，取消訂閱時中止。
  - 回應的驗證 : `HttpClient` 方法與 `httpResource` 的泛型參數為型別斷言，不驗證回應內容；以 `unknown` 作為回應型別時，未縮小型別就使用不能通過編譯。`httpResource` 的 `parse` 選項接收未驗證的回應內容，其回傳值成為 resource 的值，拋出錯誤時 resource 進入錯誤狀態。
  - Resource : `httpResource` 與 `resource` 於請求參數依賴的 signal 變更時，中止前一次載入並重新載入；參數為 `undefined` 時不載入。因此進行中的寫入操作可能被中止，官方文件將兩者限於讀取，寫入使用 `HttpClient`。`resource` 的 `loader` 未將 `abortSignal` 傳給外部呼叫時，只捨棄結果，不中止呼叫。
  - Resource 的錯誤 : 載入失敗時以 `status` 與 `error` 呈現，不傳送至 `ErrorHandler`；錯誤狀態下讀取 `value` 會拋出錯誤，`hasValue` 則回傳 `false`。
  - HTTP 錯誤 : 連線失敗、逾時、錯誤狀態碼與回應解析失敗，皆以 `HttpErrorResponse` 送至 Observable 的錯誤通道；連線失敗與逾時的 `status` 為 0。
  - 外部呼叫的超時 : `HttpClient` 與 `httpResource` 的請求以 `timeout` 選項指定毫秒數，未指定時 Angular 不設時限；值不是正整數時拋出錯誤。逾時中止請求，`HttpErrorResponse` 的 `error` 為名稱是 `TimeoutError` 的 `DOMException`。時限只計算後端請求，不含攔截器造成的延遲。`resource` 沒有超時選項，由 `loader` 內的呼叫設定。
  - 重試 : RxJS 的 `retry` 於錯誤時重新訂閱而再次發出請求，不區分錯誤的種類與請求方法；未指定次數時不限次數，未指定 `delay` 時立即重試。`timeout` 選項的時限於每次請求重新計算。`httpResource` 不自動重試。
  - 錯誤的讀取 : `toSignal` 的來源發生錯誤時，於讀取該 signal 時拋出該錯誤。
  - 未處理的錯誤 : 樣板的事件處理函式、effect 與變更偵測期間拋出的錯誤，以及 `AsyncPipe` 的來源錯誤，傳送至 `ErrorHandler`，預設輸出至 `console.error`。計時器的回呼、未處理的 Promise，以及未提供錯誤處理的 `subscribe`，其錯誤成為瀏覽器的全域錯誤；提供 `provideBrowserGlobalErrorListeners` 時才轉送至 `ErrorHandler`，Angular CLI 建立的專案已預設加入。
  - 輸出編碼 : 樣板插值的內容一律跳脫。繫結至 `innerHTML` 的內容移除不安全的元素與屬性；連結與表單的網址為 `javascript:` 協定時加上 `unsafe:` 前綴，其他協定不檢查；`iframe` 的 `src` 等資源網址只接受標示為信任的值，否則拋出錯誤。
  - 禁止的繫結 : 繫結至 `on` 開頭的事件屬性、`iframe` 的 `sandbox` 與 `allow` 等安全屬性，以及 SVG 動畫的 `attributeName` 時拋出錯誤；`iframe` 的安全屬性只能以靜態屬性設定。
  - 動態元件 : 以 `<script>` 作為元件的宿主元素時拋出錯誤。
  - 略過安全處理 : `DomSanitizer` 的 `bypassSecurityTrust` 系列方法將值標示為信任，不再處理；透過 `ElementRef` 或 `document` 直接操作 DOM 時，沒有自動的安全處理，`DomSanitizer.sanitize` 可明確執行安全處理。
  - 樣板 : 樣板會編譯為可執行的程式碼；外部資料併入樣板字串並於執行期編譯時，可執行任意程式碼。Angular CLI 預設於建置時編譯樣板（AOT）。
  - Trusted Types : Angular 以名稱為 `angular` 的政策支援 Trusted Types；使用 `bypassSecurityTrust` 系列方法時，另需允許 `angular#unsafe-bypass`。強制執行由伺服器的 `Content-Security-Policy` 標頭設定。
  - XSRF 權杖 : `HttpClient` 預設將 `XSRF-TOKEN` cookie 的值加入同源請求的 `X-XSRF-TOKEN` 標頭，GET、HEAD 與 QUERY 除外；以解析後的來源判定是否同源，不同源時不加入。cookie 的設定與標頭的驗證由伺服器執行。
  - 格式字串 : `formatDate` 與 `DatePipe` 的格式超過 256 個字元，或數字管道的 `digitsInfo` 指定超過 100 位數時，拋出錯誤。
+ 專案設定 : 於 `tsconfig.json` 啟用 `noImplicitOverride`，並將 `lib` 設為 `["ES2025", "DOM", "ESNext.Disposable"]`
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
