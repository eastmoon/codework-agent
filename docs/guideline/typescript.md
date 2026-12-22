<!-- 指南文獻預案 : 依據 docs/guidance/program-design.md 撰寫，每個一級標題為一份指南，方向皆為 TypeScript 5.2 -->
<!-- 生成方式 : /agentic-engineering:wf-guideline docs/guideline/typescript.md -->
<!-- 語言範式指南（標準） : 依「05 指南組合」的語言範式指南描述範本與標準等級的取代內容撰寫，無選用章節 -->

# TypeScript 語言範式指南（標準）

## 宣告

+ 指南名稱 : TypeScript 語言範式指南（標準）
+ 輸出文件 : `.claude/memory/guideline/typescript-programming-paradigms-standard.md`
+ 方向 : TypeScript 5.2

## 參考文件

+ 軟體設計原則與程式設計範式知識 : `.claude/memory/knowledge/software-design-principles-and-programming-paradigms.md`
+ 模組、元件與物件導向設計原理憲章 : `.claude/memory/constitution/module-component-and-object-oriented-design.md`
+ 函式、控制流與局部結構原理憲章 : `.claude/memory/constitution/functions-control-flow-and-local-structure.md`
+ 整潔程式碼與可讀性原理憲章 : `.claude/memory/constitution/clean-code-and-readability.md`
+ 防禦性編程、錯誤處理與資源安全原理憲章 : `.claude/memory/constitution/defensive-programming-error-handling-and-resource-safety.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 等級 : 標準；用於一般工具與內部服務，要求行為穩定且易於局部理解與修改。
+ 不採用 : SD-2.1、SD-2.2、SD-2.3、SD-2.5、SD-2.6、SD-2.10、SD-2.11、CW-3.4；理由為規模與變動頻率尚不足以回收抽象與解耦的成本。
+ 指南依序分為下列章節：
  - 適用等級 : 寫明上列等級與用途、不採用的條目編號與理由，以及同一專案只選用一個等級。
  - 範式 : 以 **軟體設計原則與程式設計範式知識** 的 SE-1.1 程式設計範式（命令式、物件導向、函數式、響應式）內容為條目；要求取自 **函式、控制流與局部結構原理憲章**，以及 **模組、元件與物件導向設計原理憲章** 的 SD-2.4，未涵蓋者寫為實踐；兩份憲章不作為條目。
  - 通用寫法 : 以 **整潔程式碼與可讀性原理憲章**、**防禦性編程、錯誤處理與資源安全原理憲章** 內容為條目，條目的要求來自同一份憲章。
+ 不採用的條目只限強度為應或可選手法者；標示 `NON-NEGOTIABLE` 的條目與細則一律寫入，不得列為不採用。
+ 知識條目只有不採用的憲章條目可對應時，視為無規範條目涵蓋，寫為實踐，不使用要求用語。
+ 基於 **{{方向}}** 增加條目內容的細節，使其符合該語言的語法與撰寫風格。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一項要求適用於多個範式時，只於最先出現的範式條目寫明，其他範式條目只列出條目編號，不重述。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 採用的憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 範例以 **{{方向}}** 支援的語法與標準函式庫撰寫，並符合本指南的所有要求；不沿用憲章中其他語言的範例。
+ **{{方向}}** 不支援的範式機制，寫明該語言的替代寫法；沒有替代寫法時不寫入，列於總結。
+ 框架、模組類型與程式規模的細節不寫入；憲章交由下層界定的數值，寫明由規約決定。
+ CW-5.8 只寫語言與標準函式庫層面的寫法；框架機制的寫法由框架規約承接，不寫入。
+ SD-2.7、SD-2.8、SD-2.9 由模組規約承接，不寫入，也不列為不採用。
+ CW-5.7 由測試框架的框架規約承接，不寫入，也不列為不採用。
+ 採用的憲章條目未寫入指南時，逐一列於總結並說明原因。
