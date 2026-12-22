# 預存記憶目錄

本目錄記錄代理工程插件提供的預存憲章、指南、規約與知識，供三層文獻工作流與知識工作流依定義勾選複製至專案記憶，或作為改寫的基礎；預存規約依據的指南、憲章與知識，以及預存指南依據的憲章與知識，作為依賴一併複製。

+ 代號 : 小寫英數與 `-`，於同一種類內唯一；不同種類可使用相同代號。
+ 種類 : `constitution`、`guideline`、`convention` 或 `knowledge`；複製至專案的 `.claude/memory/<種類>/`。
+ 領域 : 預存所屬的領域，不寫入預存文獻；收錄時取自本 repo 生成預存所用的描述 `docs/constitution/*-domain.md`、`docs/knowledge/*-domain.md`、`docs/guideline/*.md` 開頭的 `+ 領域 :`，依章節的輸出文件對應；不來自描述的預存沿用既有的值，未分類時為 `—`。記憶定義範本的預存勾選清單依此欄分組，領域依本表中首次出現的順序排列，未標示者列於「未分類」之下。
+ 識別 : `<種類>/<代號>`，即檔案路徑去除 `.md`；依賴欄與預存記憶腳本 `shell/memory.sh` 以識別指稱預存。
+ 檔案 : 相對於插件 `memory/` 目錄的路徑。
+ 依賴 : 以 `,` 分隔的識別；無依賴時為 `—`。取自預存指南與預存規約一級標題後的 `+ 依據 : <名稱>, ...`，對應為名稱相同的預存文獻：指南對應憲章或知識，規約對應指南、憲章或知識；複製或改寫時，依賴的預存一併複製。
+ 版本 : 不記錄於本目錄，以預存文獻治理段落的 `**Version**` 為準。
+ 新增或更新預存時，於本 repo 以本地技能 `wf-preset-agentic-engineering-memory` 收錄已生成的文獻並重新彙整本目錄，使用方式見插件說明的 **收錄預存**。

| 代號 | 種類 | 領域 | 名稱 | 檔案 | 依賴 | 說明 |
|---|---|---|---|---|---|---|
| `abstraction-modeling-and-structural-decomposition` | constitution | 軟體分析領域 | 抽象化、建模與結構分解原理憲章 | `constitution/abstraction-modeling-and-structural-decomposition.md` | — | 關注點分離、資訊隱藏與抽象化、通用語言、多維度正交建模與正規化單一事實來源 |
| `non-functional-requirements-and-constraints` | constitution | 軟體分析領域 | 非功能性需求與約束條件原理憲章 | `constitution/non-functional-requirements-and-constraints.md` | — | 品質屬性權衡、邊界條件與極端情境分析及合規與安全左移 |
| `problem-space-and-systems-thinking` | constitution | 軟體分析領域 | 問題空間與系統思維原理憲章 | `constitution/problem-space-and-systems-thinking.md` | — | 問題空間與解決方案空間分離、根本原因分析、康威定律與系統邊界與上下文隔離 |
| `requirements-engineering-and-prioritization` | constitution | 軟體分析領域 | 需求工程與優先級原理憲章 | `constitution/requirements-engineering-and-prioritization.md` | — | 需求的明確性、完整性、一致性、可驗證性、可追蹤性、必要性與可行性，及雙向需求分解與價值驅動的優先級排序 |
| `validation-communication-and-evolution-management` | constitution | 軟體分析領域 | 驗證、溝通與演進管理原理憲章 | `constitution/validation-communication-and-evolution-management.md` | — | 早期驗證與快速回饋、假設顯性化與變更影響分析 |
| `data-model-and-state-management` | constitution | 軟體設計領域 | 資料模型與狀態管理原理憲章 | `constitution/data-model-and-state-management.md` | — | 讓非法狀態無法被表示、不可變性優先、單一事實來源與顯式狀態機設計 |
| `fault-tolerance-evolvability-and-simplicity` | constitution | 軟體設計領域 | 容錯、可演進性與簡潔性原理憲章 | `constitution/fault-tolerance-evolvability-and-simplicity.md` | — | 為失敗而設計、冪等性、可測試性、可觀測性與 KISS、YAGNI、DRY，及全面容錯與適度設計、預留擴充與不預先抽象的取捨 |
| `interface-contract-and-abstraction-design` | constitution | 軟體設計領域 | 介面、契約與抽象設計原理憲章 | `constitution/interface-contract-and-abstraction-design.md` | — | 資訊隱藏與封裝、契約式設計、最小驚訝原則、CQS、CQRS 與 Postel 法則，及寬容輸入與快速失敗的取捨 |
| `module-component-and-object-oriented-design` | constitution | 軟體設計領域 | 模組、元件與物件導向設計原理憲章 | `constitution/module-component-and-object-oriented-design.md` | — | 高內聚低耦合、SRP、OCP、LSP、ISP、DIP、包內聚三原則、無環依賴、穩定依賴與穩定抽象、組合優於繼承與迪米特法則 |
| `system-architecture-and-macro-structure` | constitution | 軟體設計領域 | 系統架構與巨觀結構原理憲章 | `constitution/system-architecture-and-macro-structure.md` | — | 關注點分離、分層與依賴方向控制、限界上下文與模組化邊界及架構權衡與適度設計 |
| `clean-code-and-readability` | constitution | 程式編寫領域 | 整潔程式碼與可讀性原理憲章 | `constitution/clean-code-and-readability.md` | — | 意圖導向命名、童子軍規則、早返回衛語句、單一抽象層級、解釋性變數與自我文件化註解 |
| `code-smell-detection-and-refactoring` | constitution | 程式編寫領域 | 程式碼壞味道識別與重構原理憲章 | `constitution/code-smell-detection-and-refactoring.md` | — | 膨脹類、物件導向濫用、變更阻礙與耦合過緊四類壞味道的識別與重構 |
| `defensive-programming-error-handling-and-resource-safety` | constitution | 程式編寫領域 | 防禦性編程、錯誤處理與資源安全原理憲章 | `constitution/defensive-programming-error-handling-and-resource-safety.md` | — | 不信任外部輸入與快速失敗、禁止吞沒異常、不以異常控制正常流程、確定性資源管理、併發安全與可驗證的重構循環 |
| `design-pattern-application` | constitution | 程式編寫領域 | 設計模式應用原理憲章 | `constitution/design-pattern-application.md` | — | 設計模式選用準則，及預留擴充與不預先抽象的取捨 |
| `functions-control-flow-and-local-structure` | constitution | 程式編寫領域 | 函式、控制流與局部結構原理憲章 | `constitution/functions-control-flow-and-local-structure.md` | — | 短小且單一職責的函式、副作用隔離與純函式優先、最小化狀態與變數生命週期及消除魔術數字與字串 |
| `abstraction-lifting` | constitution | 程式摘要領域 | 抽象層級提升原理憲章 | `constitution/abstraction-lifting.md` | — | 從語法操作轉向業務意圖、分層金字塔摘要與語意分塊 |
| `control-flow-simplification-and-edge-case-capture` | constitution | 程式摘要領域 | 控制流簡化與邊界條件捕捉原理憲章 | `constitution/control-flow-simplification-and-edge-case-capture.md` | — | 守衛條件與主路徑分離、布林邏輯正規化、異常與容錯語意解讀及隱含假設與邊界行為識別 |
| `data-flow-state-transition-and-side-effect-tracking` | constitution | 程式摘要領域 | 資料流、狀態變遷與副作用追蹤原理憲章 | `constitution/data-flow-state-transition-and-side-effect-tracking.md` | — | 輸入－轉換－輸出映射、狀態變遷顯性化與副作用隔離 |
| `fidelity-and-structuring` | constitution | 程式摘要領域 | 結構化表達與事實忠實度原理憲章 | `constitution/fidelity-and-structuring.md` | — | 嚴格忠於實作、通用語言對齊、多模態邏輯呈現與不確定性顯性標註 |
| `pattern-and-idiom-recognition` | constitution | 程式摘要領域 | 設計模式與程式慣用法還原原理憲章 | `constitution/pattern-and-idiom-recognition.md` | — | 設計模式反向識別、語言慣用法與並發原語抽象及橫切關注點過濾 |
| `components` | constitution | 人機互動與傳播設計領域 | 元件憲章 | `constitution/components.md` | — | 全狀態覆蓋、鍵盤與焦點可見性、非同步載入防跳動、同心圓圓角法則與社交摩擦力精準調控 |
| `design-style` | constitution | 人機互動與傳播設計領域 | 設計風格憲章 | `constitution/design-style.md` | — | 無障礙對比底線、機能性色彩分層、深色模式海拔反轉、排印網格對齊與動態個性統一 |
| `layout` | constitution | 人機互動與傳播設計領域 | 佈局憲章 | `constitution/layout.md` | — | 空間留白取代框線、觸控熱區與安全區底線、轉場方向映射層級、進退場非對稱、轉場可中斷與樂觀更新 |
| `design-tokens` | constitution | 使用者介面工程領域 | 設計代幣憲章 | `constitution/design-tokens.md` | — | 嚴禁引用原始代幣、語意命名去視覺化與代幣單一事實來源 |
| `motion-and-interaction-tokens` | constitution | 使用者介面工程領域 | 互動代幣憲章 | `constitution/motion-and-interaction-tokens.md` | — | 動態參數全面代幣化、指南留白與規約填充、前庭覺無障礙自動降級與合成層屬性約束 |
| `computer-systems-and-computing-fundamentals` | knowledge | 電腦科學領域 | 電腦系統與計算機基礎原理知識 | `knowledge/computer-systems-and-computing-fundamentals.md` | — | 計算機組織與架構、記憶體階層與管理、作業系統原理與編譯執行原理 |
| `data-structures-algorithms-and-theory-of-computation` | knowledge | 電腦科學領域 | 資料結構、演算法與計算理論知識 | `knowledge/data-structures-algorithms-and-theory-of-computation.md` | — | 複雜度分析、核心資料結構、核心演算法範式與有限狀態機 |
| `databases-and-storage-systems` | knowledge | 電腦科學領域 | 資料庫與儲存系統原理知識 | `knowledge/databases-and-storage-systems.md` | — | 關聯式資料庫原理、儲存引擎與 NoSQL |
| `network-communication-and-information-security` | knowledge | 電腦科學領域 | 網路通訊與資訊安全原理知識 | `knowledge/network-communication-and-information-security.md` | — | OSI 與 TCP/IP 網路協定堆疊、安全與密碼學基礎 |
| `distributed-systems-and-microservice-architecture` | knowledge | 軟體工程領域 | 分散式系統與微服務架構原理知識 | `knowledge/distributed-systems-and-microservice-architecture.md` | — | CAP 與 PACELC、BASE、共識演算法、分散式交易、高可用與容錯、資料分片與路由、快取策略與冪等性 |
| `software-design-principles-and-programming-paradigms` | knowledge | 軟體工程領域 | 軟體設計原則與程式設計範式知識 | `knowledge/software-design-principles-and-programming-paradigms.md` | — | 程式設計範式與領域驅動設計 |
| `software-engineering-testing-and-observability` | knowledge | 軟體工程領域 | 軟體工程、測試與可觀測性原理知識 | `knowledge/software-engineering-testing-and-observability.md` | — | 版本控制與協作、自動化測試金字塔、CI/CD 持續整合與部署及可觀測性三大支柱 |
| `design-pattern-application` | knowledge | 程式編寫領域 | 設計模式應用原理知識 | `knowledge/design-pattern-application.md` | — | 創建型、結構型與行為型設計模式 |
| `components` | knowledge | 人機互動與傳播設計領域 | 元件知識 | `knowledge/components.md` | — | 預設用途與能指、微互動四要素模型與人際非語言線索轉譯 |
| `design-style` | knowledge | 人機互動與傳播設計領域 | 設計風格知識 | `knowledge/design-style.md` | — | 色彩空間與感知模型、對比度計算公式、字體排印解剖學、海拔與光影物理及動態物理學與緩動曲線 |
| `layout` | knowledge | 人機互動與傳播設計領域 | 佈局知識 | `knowledge/layout.md` | — | 格式塔視覺組織心理學、費茨、席克、米勒與雅各布定律、空間拓撲與轉場編排、社交臨場感與溝通節奏及進退場時間比例 |
| `design-tokens` | knowledge | 使用者介面工程領域 | 設計代幣知識 | `knowledge/design-tokens.md` | — | 三層繼承架構、W3C Design Tokens 格式標準與空間與尺寸比例尺 |
| `motion-and-interaction-tokens` | knowledge | 使用者介面工程領域 | 互動代幣知識 | `knowledge/motion-and-interaction-tokens.md` | — | 時間持續比例尺、動態插槽抽象機制、多模態回饋參數與合成層渲染效能模型 |
| `rendering-physics` | knowledge | 使用者介面工程領域 | 渲染物理知識 | `knowledge/rendering-physics.md` | — | FLIP（First、Last、Invert、Play）動畫渲染原理 |
| `state-model` | knowledge | 使用者介面工程領域 | 狀態模型知識 | `knowledge/state-model.md` | — | 有限狀態機與互動元件的八種生命週期狀態 |
| `python-code-summarization` | guideline | Python | Python 程式摘要指南 | `guideline/python-code-summarization.md` | `constitution/abstraction-lifting`, `constitution/data-flow-state-transition-and-side-effect-tracking`, `constitution/control-flow-simplification-and-edge-case-capture`, `constitution/pattern-and-idiom-recognition`, `constitution/fidelity-and-structuring`, `knowledge/design-pattern-application` | 將 Python 程式碼還原為邏輯描述的抽象層級、資料流與副作用、控制流與邊界條件、模式與慣用法，及忠實度與表達 |
| `python-programming-paradigms-prototype` | guideline | Python | Python 語言範式指南（原型） | `guideline/python-programming-paradigms-prototype.md` | `constitution/module-component-and-object-oriented-design`, `constitution/defensive-programming-error-handling-and-resource-safety`, `knowledge/software-design-principles-and-programming-paradigms` | 原型等級，用於驗證想法與一次性腳本；四種範式的實踐與安全底線，同一專案只選用一個等級 |
| `python-programming-paradigms-standard` | guideline | Python | Python 語言範式指南（標準） | `guideline/python-programming-paradigms-standard.md` | `constitution/module-component-and-object-oriented-design`, `constitution/functions-control-flow-and-local-structure`, `constitution/clean-code-and-readability`, `constitution/defensive-programming-error-handling-and-resource-safety`, `knowledge/software-design-principles-and-programming-paradigms` | 標準等級，用於一般工具與內部服務；四種範式與通用寫法，同一專案只選用一個等級 |
| `python-programming-paradigms-strict` | guideline | Python | Python 語言範式指南（嚴謹） | `guideline/python-programming-paradigms-strict.md` | `constitution/module-component-and-object-oriented-design`, `constitution/functions-control-flow-and-local-structure`, `constitution/clean-code-and-readability`, `constitution/defensive-programming-error-handling-and-resource-safety`, `constitution/design-pattern-application`, `knowledge/software-design-principles-and-programming-paradigms`, `knowledge/design-pattern-application` | 嚴謹等級，用於長期維護、多人協作的系統；四種範式、通用寫法與設計模式，同一專案只選用一個等級 |
| `typescript-code-summarization` | guideline | Typescript | TypeScript 程式摘要指南 | `guideline/typescript-code-summarization.md` | `constitution/abstraction-lifting`, `constitution/data-flow-state-transition-and-side-effect-tracking`, `constitution/control-flow-simplification-and-edge-case-capture`, `constitution/pattern-and-idiom-recognition`, `constitution/fidelity-and-structuring`, `knowledge/design-pattern-application` | 將 TypeScript 程式碼還原為邏輯描述的抽象層級、資料流與副作用、控制流與邊界條件、模式與慣用法，及忠實度與表達 |
| `typescript-programming-paradigms-prototype` | guideline | Typescript | TypeScript 語言範式指南（原型） | `guideline/typescript-programming-paradigms-prototype.md` | `constitution/module-component-and-object-oriented-design`, `constitution/defensive-programming-error-handling-and-resource-safety`, `knowledge/software-design-principles-and-programming-paradigms` | 原型等級，用於驗證想法與一次性腳本；四種範式的實踐與安全底線，同一專案只選用一個等級 |
| `typescript-programming-paradigms-standard` | guideline | Typescript | TypeScript 語言範式指南（標準） | `guideline/typescript-programming-paradigms-standard.md` | `constitution/module-component-and-object-oriented-design`, `constitution/functions-control-flow-and-local-structure`, `constitution/clean-code-and-readability`, `constitution/defensive-programming-error-handling-and-resource-safety`, `knowledge/software-design-principles-and-programming-paradigms` | 標準等級，用於一般工具與內部服務；四種範式與通用寫法，同一專案只選用一個等級 |
| `typescript-programming-paradigms-strict` | guideline | Typescript | TypeScript 語言範式指南（嚴謹） | `guideline/typescript-programming-paradigms-strict.md` | `constitution/module-component-and-object-oriented-design`, `constitution/functions-control-flow-and-local-structure`, `constitution/clean-code-and-readability`, `constitution/defensive-programming-error-handling-and-resource-safety`, `constitution/design-pattern-application`, `knowledge/software-design-principles-and-programming-paradigms`, `knowledge/design-pattern-application` | 嚴謹等級，用於長期維護、多人協作的系統；四種範式、通用寫法與設計模式，同一專案只選用一個等級 |
