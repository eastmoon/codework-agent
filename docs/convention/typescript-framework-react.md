<!-- 規約文獻預案 : 依據 docs/guidance/program-design.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/typescript-framework-react.md -->
<!-- React 19.3 規約 : 依「06 規約組合」的框架規約描述範本撰寫，情境為 React 19.3 的用戶端渲染 -->
<!-- 版本 : React 與 React DOM 19.3.1 搭配 @types/react 19.3.4 與 @types/react-dom 19.3.0；型別套件需要 TypeScript 5.6 以上，與 TypeScript 指南的方向（TypeScript 6）相容，2026-12-23 以 TypeScript 6.0.3 編譯確認 -->
<!-- 資安 : 2026-12-23 查詢 OSV 與 npm，react 與 react-dom 19.3.1 沒有已知公告 -->
<!-- 範本基礎 : TypeScript 語言範式指南（標準）；專案採用其他等級時，將參考文件的檔名改為 typescript-programming-paradigms-strict.md 或 typescript-programming-paradigms-prototype.md -->
<!-- 框架機制 : 2026-12-23 依 React 19.3.1 原始碼與 react.dev（19.3 的文件，2026-12-07 的版本）核對；升級 React 版本時須重新核對 -->
<!-- 專案設定 : TypeScript 語言範式指南（標準）將 noImplicitOverride 與其他編譯選項交由規約決定；lib 供指南的 ES2025 標準函式庫與 using 使用，jsx 為編譯 JSX 所需 -->
<!-- 範圍 : 不含伺服器渲染、Server Components 與 Server Functions，也不含測試框架，皆另立規約；畫面的風格、元件與互動依 docs/guidance/user-interface-design.md -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : Typescript

# React 19.3 規約

## 宣告

+ 規約名稱 : React 19.3 規約
+ 輸出文件 : `.claude/memory/convention/typescript-framework-react.md`
+ 情境 : React 19.3，用戶端渲染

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
  - 渲染 : 元件函式的本體於渲染期間執行，React 可能多次執行同一次渲染，Strict Mode 於開發環境額外執行一次；事件處理函式與 Effect 不在渲染期間執行。
  - 狀態 : React 以 `Object.is` 比較新舊狀態，相同時略過更新；直接修改既有物件或陣列後傳回同一參考，視為沒有變更。
  - Hook : 只能在函式元件或自訂 Hook 的頂層呼叫，不能位於條件、迴圈、巢狀函式或 `try`／`catch`／`finally` 區塊；`use` 不是 Hook，可位於條件與迴圈，但不能位於 `try`／`catch` 區塊。
  - Effect : 依賴變更時，先以舊值執行清理函式，再以新值執行設定函式；元件移除時執行清理函式。Strict Mode 於開發環境額外執行一次設定與清理。Effect 不在伺服器渲染期間執行。
  - Effect Event : `useEffectEvent` 回傳的函式讀取最近一次渲染的 props 與狀態；其識別於每次渲染改變，不列入 Effect 的依賴。只能於 Effect 或其他 Effect Event 內呼叫，不能傳給其他元件或 Hook；於渲染期間呼叫時拋出錯誤。
  - 非同步取得資料 : 回應的抵達順序可能與請求順序不同；未於清理函式中止或忽略時，較舊的回應可能覆寫較新的狀態。
  - 以 `use` 讀取 Promise : Promise 未完成時元件暫停，由最近的 Suspense 顯示替代內容；於渲染期間建立且未快取的 Promise，每次渲染都是新的實例，因此重複暫停。
  - Action : `useActionState` 依序執行多次呼叫，前一次完成後才執行下一次；其中一次拋出錯誤時，取消佇列中其餘的呼叫，錯誤由 Error Boundary 攔截。以 `startTransition` 執行的多個非同步 Action 不保證依呼叫順序完成。`startTransition` 中於 `await` 之後的狀態更新，再次以 `startTransition` 包裹才屬於 Transition。
  - Transition : 19.3 的各個 Transition 獨立渲染，較慢的 Transition 不延後無關的 Transition；標記為 Transition 的更新可被其他更新中斷。`ViewTransition` 自 19.3 起為穩定版，只由 Transition、Suspense 或 `useDeferredValue` 的更新觸發，一般的狀態更新不觸發。
  - Error Boundary : 以類別元件的 `static getDerivedStateFromError` 與 `componentDidCatch` 實作，沒有函式元件的寫法；攔截子元件於渲染期間的錯誤、Effect 的設定與清理函式同步拋出的錯誤、`use` 讀取的 Promise 被拒絕，以及 `useTransition` 的 `startTransition` 中拋出的錯誤；不攔截事件處理函式、其他非同步程式碼、伺服器渲染與 Error Boundary 本身的錯誤。
  - 未攔截的錯誤 : 渲染期間的錯誤沒有 Error Boundary 攔截時，React 自畫面移除整個 UI。事件處理函式拋出的錯誤，以及自 `react` 匯入的 `startTransition` 中拋出的錯誤，回報至 `window.reportError`，不移除 UI。
  - 錯誤回報 : `createRoot` 的 `onCaughtError` 與 `onUncaughtError` 選項，分別接收已被與未被 Error Boundary 攔截的錯誤；未設定時，前者輸出至 `console.error`，後者回報至 `window.reportError`。
  - 輸出編碼 : JSX 內嵌的字串由 React DOM 以文字寫入，不解析為 HTML；`dangerouslySetInnerHTML` 與經由 ref 設定的 `innerHTML` 不跳脫，也不移除不安全的內容。`href`、`src`、`action` 與 `formAction` 等屬性的 `javascript:` 網址由 React DOM 取代為拋出錯誤的網址，其他網址協定不檢查。
  - Trusted Types : React DOM 自 19.3 起將 Trusted Types 的物件原樣傳給瀏覽器，不轉換為字串；React 不建立政策，也不驗證內容。強制執行由伺服器的 `Content-Security-Policy` 標頭設定，政策由應用程式提供。
  - 型別與驗證 : React 19 忽略函式元件的 `propTypes`；props 的 TypeScript 型別只於編譯期檢查，不驗證執行期的外部資料。
  - 外部呼叫 : React 不提供網路請求，也不為 Effect、`use` 或 Suspense 的等待設定超時；超時由發出請求的程式碼設定。
+ 專案設定 : 於 `tsconfig.json` 啟用 `noImplicitOverride`，將 `lib` 設為 `["ES2025", "DOM", "ESNext.Disposable"]`，並將 `jsx` 設為 `react-jsx`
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
