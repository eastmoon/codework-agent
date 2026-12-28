<!-- 指南文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份指南，每份指南綁定一個方向 -->
<!-- 生成方式 : /agentic-engineering:wf-guideline docs/guideline/specification-module-micro-spec.md -->
<!-- 模組微型規格指南 : 依「05 指南組合」的模組微型規格指南描述範本撰寫，方向為語言中立的模組規格 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域；位於第一個一級標題之前，工作流不予執行，由 wf-preset-agentic-engineering-memory 收錄預存時對應至預存目錄的領域欄 -->

+ 領域 : 規格驅動文件

# 模組微型規格指南

## 宣告

+ 指南名稱 : 模組微型規格指南
+ 輸出文件 : `.claude/memory/guideline/module-micro-spec.md`
+ 方向 : 語言中立的模組規格

## 參考文件

+ 模組、元件與物件導向設計原理憲章 : `.claude/memory/constitution/module-component-and-object-oriented-design.md`
+ 介面、契約與抽象設計原理憲章 : `.claude/memory/constitution/interface-contract-and-abstraction-design.md`
+ 資料模型與狀態管理原理憲章 : `.claude/memory/constitution/data-model-and-state-management.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 整潔程式碼與可讀性原理憲章 : `.claude/memory/constitution/clean-code-and-readability.md`
+ 函式、控制流與局部結構原理憲章 : `.claude/memory/constitution/functions-control-flow-and-local-structure.md`
+ 非功能性需求與約束條件原理憲章 : `.claude/memory/constitution/non-functional-requirements-and-constraints.md`
+ 防禦性編程、錯誤處理與資源安全原理憲章 : `.claude/memory/constitution/defensive-programming-error-handling-and-resource-safety.md`
+ 軟體設計原則與程式設計範式知識 : `.claude/memory/knowledge/software-design-principles-and-programming-paradigms.md`
+ 資料結構、演算法與計算理論知識 : `.claude/memory/knowledge/data-structures-algorithms-and-theory-of-computation.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 「模組與類別」章節的詮釋內容如下
  - 僅採用 **模組、元件與物件導向設計原理憲章** 的 SD-2.1、SD-2.2、SD-2.3、SD-2.4、SD-2.5、SD-2.6、SD-2.10、SD-2.11 為條目。
  - 僅採用 **容錯、可演進性與簡潔性原理憲章** 的 SD-5.7 為條目。
  - SD-5.7 的業務規則 : 有需求來源的規則以識別碼引用 `spec-overview.md` 的條目，如 `001/BR-01`，不重抄全文，只寫模組如何實現，包含前置條件、例外、精度與測試；沒有需求來源的規則只於擁有它的模組寫出全文，其他模組以識別碼引用。
+ 「純函式」章節的詮釋內容如下
  - 僅採用 **函式、控制流與局部結構原理憲章** 的 CW-2.2 為條目。
  - 僅採用 **整潔程式碼與可讀性原理憲章** 的 CW-1.4 為條目。
+ 「介面與契約」章節的詮釋內容如下
  - 僅採用 **介面、契約與抽象設計原理憲章** 的 SD-3.1、SD-3.2（方法的前置條件、後置條件與不變量）、SD-3.3（函式名稱、參數順序與回傳值）、SD-3.4 為條目。
+ 「資料與狀態」章節的詮釋內容如下
  - 僅採用 **資料模型與狀態管理原理憲章** 的 SD-4.1（型別與值物件）、SD-4.2、SD-4.4 為條目。
  - SD-4.4 的狀態轉移 : 業務實體的轉移引用 `spec-overview.md` 的狀態轉移表，不重抄整張表，只補上觸發各轉移的操作與不允許時的例外；沒有需求來源的狀態，如技術上的處理階段，才列出完整的轉移表。
+ 「輸入、異常與資源」章節的詮釋內容如下
  - 僅採用 **防禦性編程、錯誤處理與資源安全原理憲章** 的 CW-5.1（設定檔的輸入）、CW-5.2（異常的攔截、轉換或向上傳遞）、CW-5.4（持有的資源與釋放時機）、CW-5.5（共享狀態、鎖的取得順序，以及持有鎖期間的 I/O 的先後順序）、CW-5.8（輸出情境與外部輸入的標示） 為條目。
  - CW-5.5 的鎖的取得順序 : 操作需同時持有兩把以上的鎖時，寫出全模組一致的取得順序，並列出適用的操作；沒有此類操作時寫「無同時持有多把鎖的操作」。轉譯示範包含適當與不適當各一則。
+ 「約束與效能」章節的詮釋內容如下
  - 僅採用 **非功能性需求與約束條件原理憲章** 的 SA-4.1（模組層級的效能與精度） 為條目。
+ 「測試矩陣」章節的詮釋內容如下
  - 僅採用 **容錯、可演進性與簡潔性原理憲章** 的 SD-5.3 為條目。
  - 僅採用 **非功能性需求與約束條件原理憲章** 的 SA-4.2（模組層級的邊界條件） 為條目。
+ 基於 **{{方向}}** 說明每個條目的實行方式，並提供轉譯示範；不只重述原則名稱。
+ 以 **軟體設計原則與程式設計範式知識** 的 SE-1.1「程式設計範式」名詞撰寫條目；**軟體設計原則與程式設計範式知識** 不作為條目。
+ 以 **資料結構、演算法與計算理論知識** 的 CS-2.2「核心資料結構原理」、CS-2.3「核心演算法範式」、CS-2.4「有限狀態機」名詞撰寫條目；**資料結構、演算法與計算理論知識** 不作為條目。
+ 條目作用於規格文件：寫出資料結構、模組的公開介面與業務規則的實現方式；不規定私有函式的拆分與內部變數；演算法與精度會影響結果時，寫明為約束。
+ 「測試矩陣」章節分列正常情境與異常情境，並涵蓋「介面與契約」章節寫出的每個前置條件與例外。
+ 內文以抽象的代表名詞指稱第三方軟體與函式庫；產品與版本只列於依賴章節。
+ 不寫虛擬碼與特定程式語言、框架的寫法；範例以介面簽章與文字描述表達。
+ 納入條目「衝突」所列的仲裁規則 AR-1、AR-3，不另行取捨。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 條目名稱後以括號標示面向者，只撰寫該面向；未列出的憲章條目由其他文件承接或仍由憲章規範，不寫入。指名的憲章條目未寫入指南時，逐一列於總結並說明原因。
