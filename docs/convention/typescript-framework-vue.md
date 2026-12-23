<!-- 規約文獻預案 : 依據 docs/guidance/program-design.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/typescript-framework-vue.md -->
<!-- Vue 3.5 規約 : 依「06 規約組合」的框架規約描述範本撰寫，情境為單檔元件與組合式 API 的用戶端渲染 -->
<!-- 版本 : Vue 3.5 沒有限定 TypeScript 的版本，型別檢查工具 vue-tsc 需要 5.0 以上，與 TypeScript 指南的方向（TypeScript 5.2）相符 -->
<!-- 範本基礎 : TypeScript 語言範式指南（標準）；專案採用其他等級時，將參考文件的檔名改為 typescript-programming-paradigms-strict.md 或 typescript-programming-paradigms-prototype.md -->
<!-- 框架機制 : 2026-12-23 依 Vue 3.5.48 原始碼與 vuejs.org 文件核對；升級版本時須重新核對 -->
<!-- 專案設定 : TypeScript 語言範式指南（標準）交由規約決定的非數值設定為 noImplicitOverride -->
<!-- 範圍 : 不含選項式 API、伺服器渲染、路由（Vue Router）、狀態管理（Pinia）與測試框架，皆另立規約；畫面的風格、元件與互動依 docs/guidance/user-interface-design.md -->

# Vue 3.5 規約

## 宣告

+ 規約名稱 : Vue 3.5 規約
+ 輸出文件 : `.claude/memory/convention/typescript-framework-vue.md`
+ 情境 : Vue 3.5，單檔元件與組合式 API（`<script setup lang="ts">`），用戶端渲染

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
  - 響應式狀態 : `ref` 與 `reactive` 對物件進行深層追蹤，直接修改內部的屬性也會觸發更新；`shallowRef` 只追蹤 `.value` 的重新指派。
  - 代理與原始物件 : `reactive` 回傳原始物件的代理，兩者不相等；直接修改原始物件不會觸發更新。解構 `reactive` 物件取得的基本型別值失去響應性。
  - 唯讀 : `readonly` 回傳深層唯讀的代理，寫入無效，並於開發環境警告；原始物件仍可修改。
  - 衍生值 : `computed` 快取結果，只於依賴變更後重新計算；取值函式中的副作用與非同步作業不受框架管理。
  - 監看 : `watch` 預設於來源變更後才執行，`immediate` 使其立即執行一次；`watchEffect` 立即執行，並追蹤同步執行期間讀取的狀態，第一個 `await` 之後的讀取不追蹤。
  - 監看的清理 : `onWatcherCleanup` 與回呼的 `onCleanup` 參數登記清理函式，於下次執行前與停止時執行；`onWatcherCleanup` 只能於第一個 `await` 之前呼叫。
  - 監看的停止 : 於 `setup` 同步建立的監看隨元件卸載停止；於非同步回呼中建立者不會自動停止，由回傳的控制函式停止。
  - 非同步取得資料 : 回應的抵達順序可能與請求順序不同；未於清理函式中止或忽略時，較舊的回應可能覆寫較新的狀態。
  - 生命週期 : `onMounted`、`onUnmounted` 等函式只能於 `setup` 的同步執行期間登記；事件監聽器與計時器不會自動移除，由 `onUnmounted` 清理。`<script setup>` 頂層的 `await` 使元件成為非同步元件，由 `Suspense` 等待；`Suspense` 為實驗性功能。
  - DOM 更新 : 狀態變更後，DOM 於下一個更新週期才更新；`nextTick` 等待更新完成。
  - Props : 為單向資料流，重新指派 prop 無效並於開發環境警告；物件與陣列的內部屬性仍可由子元件修改，並影響父元件。
  - Props 的解構 : 於 `<script setup>` 解構 `defineProps` 的結果時，編譯器保留響應性；將解構的變數直接傳入函式時，只傳入當時的值。
  - Props 的驗證 : `defineProps` 的型別宣告編譯為執行期的檢查，只於開發環境輸出警告，不阻止渲染，正式環境不檢查；不能作為外部資料的驗證。
  - 錯誤攔截 : `onErrorCaptured` 接收子孫元件的錯誤，不含元件本身；回傳 `false` 時停止傳遞，`app.config.errorHandler` 也不會收到。
  - 錯誤的來源 : `onErrorCaptured` 與 `app.config.errorHandler` 接收渲染、事件處理函式、生命週期函式、`setup` 與監看的錯誤，包含這些函式回傳的 Promise 被拒絕；`setTimeout` 回呼與未回傳的 Promise 不在此範圍。
  - 未處理的錯誤 : 未設定 `app.config.errorHandler` 時，開發環境重新拋出錯誤，正式環境只輸出至 `console.error`；`throwUnhandledErrorInProduction` 使正式環境也拋出。
  - 輸出編碼 : 樣板插值與屬性繫結的內容自動跳脫；`v-html` 與渲染函式的 `innerHTML` 不跳脫。
  - 網址與樣式 : 繫結的 `href` 與 `src` 不檢查網址協定，`javascript:` 網址可執行；繫結的樣式不檢查內容。
  - 樣板 : 樣板會編譯為可執行的程式碼；外部資料作為元件的 `template` 時，可執行任意程式碼。
  - 注入 : `inject` 於沒有對應的 `provide` 且未指定預設值時，回傳 `undefined`。
  - 外部呼叫 : Vue 不提供網路請求，也不為監看或 `Suspense` 的請求設定超時；超時由發出請求的程式碼設定。`defineAsyncComponent` 的 `timeout` 只限制元件的載入時間，未設定時不限時。
+ 專案設定 : 於 `tsconfig.json` 啟用 `noImplicitOverride`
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
