<!-- 指南文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份指南，每份指南綁定一個方向 -->
<!-- 生成方式 : /agentic-engineering:wf-guideline docs/guideline/specification-architecture.md -->
<!-- 選用 : 工作流會生成本檔的所有章節；專案只採用一個方向時，只以該章節的內容執行 /agentic-engineering:workkit-generate-guideline -->
<!-- 模組化單體設計指南 : 依「05 指南組合」的架構指南描述範本撰寫，方向為模組化單體 -->
<!-- 事件驅動微服務設計指南 : 依「05 指南組合」的架構指南描述範本撰寫，方向為事件驅動微服務 -->
<!-- 六角架構設計指南 : 依「05 指南組合」的架構指南描述範本撰寫，方向為六角架構 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域；位於第一個一級標題之前，工作流不予執行，由 wf-preset-agentic-engineering-memory 收錄預存時對應至預存目錄的領域欄 -->

+ 領域 : 規格驅動文件

# 模組化單體設計指南

## 宣告

+ 指南名稱 : 模組化單體設計指南
+ 輸出文件 : `.claude/memory/guideline/modular-monolith-design.md`
+ 方向 : 模組化單體

## 參考文件

+ 系統架構與巨觀結構原理憲章 : `.claude/memory/constitution/system-architecture-and-macro-structure.md`
+ 模組、元件與物件導向設計原理憲章 : `.claude/memory/constitution/module-component-and-object-oriented-design.md`
+ 介面、契約與抽象設計原理憲章 : `.claude/memory/constitution/interface-contract-and-abstraction-design.md`
+ 資料模型與狀態管理原理憲章 : `.claude/memory/constitution/data-model-and-state-management.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 軟體設計原則與程式設計範式知識 : `.claude/memory/knowledge/software-design-principles-and-programming-paradigms.md`
+ 分散式系統與微服務架構原理知識 : `.claude/memory/knowledge/distributed-systems-and-microservice-architecture.md`
+ 網路通訊與資訊安全原理知識 : `.claude/memory/knowledge/network-communication-and-information-security.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 「系統結構」章節的詮釋內容如下
  - 僅採用 **系統架構與巨觀結構原理憲章** 的 SD-1.1、SD-1.2、SD-1.3、SD-1.4、SD-1.5 為條目。
+ 「模組依賴」章節的詮釋內容如下
  - 僅採用 **模組、元件與物件導向設計原理憲章** 的 SD-2.7、SD-2.8、SD-2.9 為條目。
+ 「讀寫模型」章節的詮釋內容如下
  - 僅採用 **介面、契約與抽象設計原理憲章** 的 SD-3.5 為條目。
+ 「資料所有權」章節的詮釋內容如下
  - 僅採用 **資料模型與狀態管理原理憲章** 的 SD-4.3（權威儲存位置）為條目。
+ 「簡潔性」章節的詮釋內容如下
  - 僅採用 **容錯、可演進性與簡潔性原理憲章** 的 SD-5.5、SD-5.6 為條目。
+ 基於 **{{方向}}** 說明每個條目的實行方式，並提供轉譯示範；不只重述原則名稱。
+ 以 **軟體設計原則與程式設計範式知識** 的 SE-1.2「領域驅動設計」名詞撰寫條目；**軟體設計原則與程式設計範式知識** 不作為條目。
+ 以 **分散式系統與微服務架構原理知識** 的 SE-2.1「CAP 定理與 PACELC」、SE-2.2「BASE 理論」、SE-2.6「資料分片與路由」名詞撰寫條目；**分散式系統與微服務架構原理知識** 不作為條目。
+ 以 **網路通訊與資訊安全原理知識** 的 CS-3.3「同步與非同步通訊」名詞撰寫條目；**網路通訊與資訊安全原理知識** 不作為條目。
+ 寫明 `master_spec.md` 記錄採用的工具、標準與產品版本，`adr` 記錄選用理由。
+ 寫明架構文件如何記錄每個部署單元的邊界、對外連線與允許的通訊方向；不寫拓撲設定檔。
+ 以抽象的代表名詞指稱第三方軟體與函式庫，如關聯式資料庫、快取，不寫產品名稱。
+ 納入條目「衝突」所列的仲裁規則 AR-2、AR-3，不另行取捨。
+ AR-3 只適用於其「涉及條目」所列的條目；SD-1.2 不在其中，領域層對基礎設施的依賴依 SD-1.2 撰寫，此項不列為牴觸。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 條目名稱後以括號標示面向者，只撰寫該面向；未列出的憲章條目由其他文件承接或仍由憲章規範，不寫入。指名的憲章條目未寫入指南時，逐一列於總結並說明原因。

# 事件驅動微服務設計指南

## 宣告

+ 指南名稱 : 事件驅動微服務設計指南
+ 輸出文件 : `.claude/memory/guideline/event-driven-microservices-design.md`
+ 方向 : 事件驅動微服務

## 參考文件

+ 系統架構與巨觀結構原理憲章 : `.claude/memory/constitution/system-architecture-and-macro-structure.md`
+ 模組、元件與物件導向設計原理憲章 : `.claude/memory/constitution/module-component-and-object-oriented-design.md`
+ 介面、契約與抽象設計原理憲章 : `.claude/memory/constitution/interface-contract-and-abstraction-design.md`
+ 資料模型與狀態管理原理憲章 : `.claude/memory/constitution/data-model-and-state-management.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 軟體設計原則與程式設計範式知識 : `.claude/memory/knowledge/software-design-principles-and-programming-paradigms.md`
+ 分散式系統與微服務架構原理知識 : `.claude/memory/knowledge/distributed-systems-and-microservice-architecture.md`
+ 網路通訊與資訊安全原理知識 : `.claude/memory/knowledge/network-communication-and-information-security.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 「系統結構」章節的詮釋內容如下
  - 僅採用 **系統架構與巨觀結構原理憲章** 的 SD-1.1、SD-1.2、SD-1.3、SD-1.4、SD-1.5 為條目。
+ 「模組依賴」章節的詮釋內容如下
  - 僅採用 **模組、元件與物件導向設計原理憲章** 的 SD-2.7、SD-2.8、SD-2.9 為條目。
+ 「讀寫模型」章節的詮釋內容如下
  - 僅採用 **介面、契約與抽象設計原理憲章** 的 SD-3.5 為條目。
+ 「資料所有權」章節的詮釋內容如下
  - 僅採用 **資料模型與狀態管理原理憲章** 的 SD-4.3（權威儲存位置）為條目。
+ 「簡潔性」章節的詮釋內容如下
  - 僅採用 **容錯、可演進性與簡潔性原理憲章** 的 SD-5.5、SD-5.6 為條目。
+ 基於 **{{方向}}** 說明每個條目的實行方式，並提供轉譯示範；不只重述原則名稱。
+ 以 **軟體設計原則與程式設計範式知識** 的 SE-1.2「領域驅動設計」名詞撰寫條目；**軟體設計原則與程式設計範式知識** 不作為條目。
+ 以 **分散式系統與微服務架構原理知識** 的 SE-2.1「CAP 定理與 PACELC」、SE-2.2「BASE 理論」、SE-2.6「資料分片與路由」名詞撰寫條目；**分散式系統與微服務架構原理知識** 不作為條目。
+ 以 **網路通訊與資訊安全原理知識** 的 CS-3.3「同步與非同步通訊」名詞撰寫條目；**網路通訊與資訊安全原理知識** 不作為條目。
+ 寫明 `master_spec.md` 記錄採用的工具、標準與產品版本，`adr` 記錄選用理由。
+ 寫明架構文件如何記錄每個部署單元的邊界、對外連線與允許的通訊方向；不寫拓撲設定檔。
+ 以抽象的代表名詞指稱第三方軟體與函式庫，如關聯式資料庫、快取，不寫產品名稱。
+ 納入條目「衝突」所列的仲裁規則 AR-2、AR-3，不另行取捨。
+ AR-3 只適用於其「涉及條目」所列的條目；SD-1.2 不在其中，領域層對基礎設施的依賴依 SD-1.2 撰寫，此項不列為牴觸。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 條目名稱後以括號標示面向者，只撰寫該面向；未列出的憲章條目由其他文件承接或仍由憲章規範，不寫入。指名的憲章條目未寫入指南時，逐一列於總結並說明原因。

# 六角架構設計指南

## 宣告

+ 指南名稱 : 六角架構設計指南
+ 輸出文件 : `.claude/memory/guideline/hexagonal-architecture-design.md`
+ 方向 : 六角架構

## 參考文件

+ 系統架構與巨觀結構原理憲章 : `.claude/memory/constitution/system-architecture-and-macro-structure.md`
+ 模組、元件與物件導向設計原理憲章 : `.claude/memory/constitution/module-component-and-object-oriented-design.md`
+ 介面、契約與抽象設計原理憲章 : `.claude/memory/constitution/interface-contract-and-abstraction-design.md`
+ 資料模型與狀態管理原理憲章 : `.claude/memory/constitution/data-model-and-state-management.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 軟體設計原則與程式設計範式知識 : `.claude/memory/knowledge/software-design-principles-and-programming-paradigms.md`
+ 分散式系統與微服務架構原理知識 : `.claude/memory/knowledge/distributed-systems-and-microservice-architecture.md`
+ 網路通訊與資訊安全原理知識 : `.claude/memory/knowledge/network-communication-and-information-security.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 「系統結構」章節的詮釋內容如下
  - 僅採用 **系統架構與巨觀結構原理憲章** 的 SD-1.1、SD-1.2、SD-1.3、SD-1.4、SD-1.5 為條目。
+ 「模組依賴」章節的詮釋內容如下
  - 僅採用 **模組、元件與物件導向設計原理憲章** 的 SD-2.7、SD-2.8、SD-2.9 為條目。
+ 「讀寫模型」章節的詮釋內容如下
  - 僅採用 **介面、契約與抽象設計原理憲章** 的 SD-3.5 為條目。
+ 「資料所有權」章節的詮釋內容如下
  - 僅採用 **資料模型與狀態管理原理憲章** 的 SD-4.3（權威儲存位置）為條目。
+ 「簡潔性」章節的詮釋內容如下
  - 僅採用 **容錯、可演進性與簡潔性原理憲章** 的 SD-5.5、SD-5.6 為條目。
+ 基於 **{{方向}}** 說明每個條目的實行方式，並提供轉譯示範；不只重述原則名稱。
+ 以 **軟體設計原則與程式設計範式知識** 的 SE-1.2「領域驅動設計」名詞撰寫條目；**軟體設計原則與程式設計範式知識** 不作為條目。
+ 以 **分散式系統與微服務架構原理知識** 的 SE-2.1「CAP 定理與 PACELC」、SE-2.2「BASE 理論」、SE-2.6「資料分片與路由」名詞撰寫條目；**分散式系統與微服務架構原理知識** 不作為條目。
+ 以 **網路通訊與資訊安全原理知識** 的 CS-3.3「同步與非同步通訊」名詞撰寫條目；**網路通訊與資訊安全原理知識** 不作為條目。
+ 寫明 `master_spec.md` 記錄採用的工具、標準與產品版本，`adr` 記錄選用理由。
+ 寫明架構文件如何記錄每個部署單元的邊界、對外連線與允許的通訊方向；不寫拓撲設定檔。
+ 以抽象的代表名詞指稱第三方軟體與函式庫，如關聯式資料庫、快取，不寫產品名稱。
+ 納入條目「衝突」所列的仲裁規則 AR-2、AR-3，不另行取捨。
+ AR-3 只適用於其「涉及條目」所列的條目；SD-1.2 不在其中，領域層對基礎設施的依賴依 SD-1.2 撰寫，此項不列為牴觸。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 條目名稱後以括號標示面向者，只撰寫該面向；未列出的憲章條目由其他文件承接或仍由憲章規範，不寫入。指名的憲章條目未寫入指南時，逐一列於總結並說明原因。
