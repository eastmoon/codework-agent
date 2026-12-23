<!-- 規約文獻預案 : 依據 docs/guidance/program-design.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/python-framework-fastapi.md -->
<!-- FastAPI 0.168 規約 : 依「06 規約組合」的框架規約描述範本撰寫，情境為以 JSON 為主的 HTTP API -->
<!-- 版本 : 採用 FastAPI 0.168.4（需要 Python 3.11 以上）與 Pydantic 2.14.4（需要 Python 3.10 以上），彼此相容，並與 Python 指南的方向（Python 3.11）相符；外部呼叫的用戶端採用 HTTPX 0.29.0（需要 Python 3.10 以上） -->
<!-- 資安 : 截至 2026-12-23，採用的版本沒有未修正的公告；最低修正版本為 fastapi 0.163.2、starlette 1.11.2 與 pydantic 2.14.2。FastAPI 0.168.4 只要求 starlette 1.6.0 以上與 pydantic 2.9.0 以上，相依套件的版本另行限制，不低於上列版本 -->
<!-- 範本基礎 : Python 語言範式指南（標準）；專案採用其他等級時，將參考文件的檔名改為 python-programming-paradigms-strict.md 或 python-programming-paradigms-prototype.md -->
<!-- 框架機制 : 2026-12-23 依 FastAPI 0.168.4（https://github.com/fastapi/fastapi/tree/0.168.4）、Starlette 1.11.2（https://github.com/Kludex/starlette/tree/1.11.2）、Pydantic 2.14.4（https://github.com/pydantic/pydantic/tree/v2.14.4）與 HTTPX 0.29.0（https://github.com/encode/httpx/tree/0.29.0）的原始碼與文件核對；升級版本時須重新核對 -->
<!-- 專案設定 : Python 語言範式指南（標準）沒有交由規約決定的非數值設定 -->
<!-- 範圍 : 不含 WebSocket、身分驗證、資料存取框架（如 SQLAlchemy）與測試框架，皆另立規約 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : Python

# FastAPI 0.168 規約

## 宣告

+ 規約名稱 : FastAPI 0.168 規約
+ 輸出文件 : `.claude/memory/convention/python-framework-fastapi.md`
+ 情境 : FastAPI 0.168 HTTP API，Pydantic 2 模型

## 參考文件

+ 語言範式指南 : `.claude/memory/guideline/python-programming-paradigms-standard.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 防禦性編程、錯誤處理與資源安全原理憲章 : `.claude/memory/constitution/defensive-programming-error-handling-and-resource-safety.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **語言範式指南** 為範本撰寫基礎，逐項將指南條目詮釋為 **{{情境}}** 的實行範本。
+ **容錯、可演進性與簡潔性原理憲章** 的 SD-5.1，以及 **防禦性編程、錯誤處理與資源安全原理憲章** 的 CW-5.8 於框架機制層面的寫法，直接寫為規約條目；其餘憲章條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 專案另有外部資安標準時，於本規約引用作為強制約束；標準的內容不依模型的記憶寫入。
+ 框架機制 :
  - 執行環境 : FastAPI 0.168 於 Python 3.11 以上執行。
  - 執行緒 : 以 `def` 宣告的路徑操作函式與相依函式於執行緒池執行；以 `async def` 宣告者於事件迴圈執行，其中的阻塞呼叫會使其他請求等待。由程式直接呼叫的一般函式不會移至執行緒池。
  - 輸入驗證 : 路徑、查詢、標頭與本文依參數的型別標註，於呼叫路徑操作函式之前由 Pydantic 驗證；失敗時引發 `RequestValidationError`，預設回傳 HTTP 422，不執行函式。
  - 長度、範圍與格式 : 只有型別標註時不檢查長度與業務範圍；以 `Annotated` 搭配 `Path`、`Query` 或 `Field` 的 `max_length`、`ge`、`le`、`pattern` 等參數宣告。`pattern` 以搜尋方式比對，未加 `^` 與 `$` 時，部分相符即通過。
  - 型別轉換 : Pydantic 預設嘗試轉換型別，JSON 的 `true` 與 `"123"` 可轉換為 `int`；`strict=True` 停用轉換。FastAPI 先將 JSON 本文解析為 Python 物件，再由 Pydantic 驗證，因此 `strict=True` 時，日期與時間等型別不接受 JSON 的字串。`float` 預設接受 `nan` 與無限大，`allow_inf_nan=False` 停用。
  - 未知欄位 : Pydantic 模型預設忽略未宣告的欄位，`extra="forbid"` 改為驗證失敗。
  - 不可變模型 : `ConfigDict(frozen=True)` 使模型的欄位不可重新指派；欄位參照的可變物件仍可修改。
  - 內容類型 : `strict_content_type` 預設為 `True`，沒有 JSON 內容類型的本文不會解析為 JSON。
  - 本文大小 : `max_body_size` 可於應用程式、路由器或路徑操作設定，超過時回傳 HTTP 413；預設為 `None`，沿用上層的設定，各層皆未設定時不限制大小。表單另以 `form_limits` 限制，預設為 `max_fields` 1,000 個、`max_files` 1,000 個，以及每個文字欄位 `max_part_size` 1 MiB；超過時回傳 HTTP 400。
  - 驗證錯誤的內容 : 預設的 HTTP 422 回應包含 `RequestValidationError.errors()` 的內容，其中可能含有使用者的輸入值；以 `exception_handler(RequestValidationError)` 改寫。
  - 回應模型 : 回傳型別標註或 `response_model` 用於驗證並過濾輸出，只保留宣告的欄位；驗證失敗時引發 `ResponseValidationError`。直接回傳 `Response` 物件時，不經過驗證與過濾。有回應模型且未指定 `response_class` 時，輸出的 `nan` 與無限大預設序列化為 `null`，不回報錯誤。
  - 例外處理 : `HTTPException` 轉換為對應狀態碼的回應，內容為 `detail`；`exception_handler` 將指定的例外型別轉換為回應。未處理的例外回傳 HTTP 500 與固定文字，並重新拋出由伺服器記錄；`debug=True` 時，回應包含追蹤堆疊。
  - 相依注入 : `Depends` 於每次請求解析相依函式，同一請求內預設重複使用其結果。
  - 資源釋放 : 以 `yield` 提供資源的相依函式，於 `yield` 之後執行清理；預設於回應送出後執行，`scope="function"` 時於回應送出前執行。使用資源時的例外於 `yield` 處拋出；捕捉後未重新拋出時，用戶端收到 HTTP 500，伺服器的紀錄中沒有原本的例外。
  - 應用程式的生命週期 : `FastAPI(lifespan=...)` 接受非同步內容管理器，`yield` 之前於啟動時執行，之後於關閉時執行。`Depends(scope="lifespan")` 的相依函式同樣於啟動時建立資源、關閉時清理，由所有請求共用。
  - 背景工作 : `BackgroundTasks` 於回應送出後，在同一個行程依序執行；工作的例外無法改變已送出的回應，且其後的工作不執行。`scope` 為預設值的 `yield` 相依函式，於背景工作結束後才執行清理。
  - 輸出編碼 : 預設的回應以 JSON 序列化。`HTMLResponse` 直接輸出內容，不進行 HTML 編碼；`Jinja2Templates` 對 `.html`、`.htm` 與 `.xml` 樣板預設啟用自動編碼，`safe` 過濾器停用該值的編碼。
  - 外部呼叫 : FastAPI 不提供呼叫外部服務的用戶端。HTTPX 為獨立套件，`AsyncClient` 與 `Client` 以 `timeout` 設定超時，預設為網路無活動 5 秒，不是整個請求的總時限；超時時拋出 `TimeoutException`，`timeout=None` 停用。
  - 外部呼叫的總時限 : `async with asyncio.timeout(seconds)` 限制區塊的總執行時間，超時時取消區塊內的等待，並於區塊外拋出 `TimeoutError`；無法中止已於執行緒池執行的同步函式。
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
