<!-- 規約文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/specification-requirements-gherkin.md -->
<!-- Gherkin 語法規約 : 依「06 規約組合」的 Gherkin 語法規約描述範本撰寫 -->
<!-- 版本 : 採用 Cucumber Gherkin 43（最新為 43.1.2），2026-12-23 依 https://github.com/cucumber/gherkin 的發行版本核對 -->
<!-- 語法機制 : 2026-12-25 依 Gherkin v43.1.2 的語法定義、關鍵字表與 JavaScript 版解析器原始碼（https://github.com/cucumber/gherkin/tree/v43.1.2）及 Cucumber 官方參考文件（https://cucumber.io/docs/gherkin/reference/）核對；升級版本時須重新核對；標籤名稱可含斜線於 2026-12-28 依同一版本的 JavaScript 版解析器原始碼核對 -->
<!-- 選用 : 僅於驗收情境另存為 `.feature` 檔時使用；驗收情境寫在 `spec.md` 時不需要 -->
<!-- 範本基礎 : Agile BDD / User Story 指南；Use Case 與 RFC 規格書的 Scenario 寫於 `spec.md`，另存為 `.feature` 檔時須另立情境 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : 規格驅動文件

# Gherkin 語法規約

## 宣告

+ 規約名稱 : Gherkin 語法規約
+ 輸出文件 : `.claude/memory/convention/specification-requirements-gherkin.md`
+ 情境 : Cucumber Gherkin 43；驗收情境的 `.feature` 檔

## 參考文件

+ 需求指南 : `.claude/memory/guideline/agile-bdd-user-story.md`
+ 抽象化、建模與結構分解原理憲章 : `.claude/memory/constitution/abstraction-modeling-and-structural-decomposition.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **需求指南** 為範本撰寫基礎，將條目詮釋為 **{{情境}}** 的實行範本。
+ **抽象化、建模與結構分解原理憲章** 的 SA-3.6（Gherkin）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 寫出 `.feature` 檔的關鍵字與檔案結構，依 SA-3.6 寫為條目。
  - `.feature` 檔與所屬的 `spec.md` 位於同一目錄，並列於 `spec.md` 的情境關聯表。
  - 識別碼的唯一性以同一變更目錄為範圍；`spec.md` 已定義的業務規則只以標籤引用，不於 `.feature` 檔重複定義。
  - 標籤引用其他變更定義的條目時加上變更編號，如 `@001/BR-01`、`@001/EP-01`；標籤的格式與檢核項目皆包含此寫法。
  - 描述引用其他變更定義的條目時同樣加上變更編號，但不加 `@`，如 `依賴 : 001/SC-012-01`。
  - 取代既有情境的情境，標題使用本次變更的識別碼；被取代的情境列於 `spec.md` 的變更影響，不於 `.feature` 檔標示。
+ SA-2.3 的衝突比對包含其他變更的情境；已於 `spec.md` 的變更影響列為被取代的情境不列入比對。
+ SA-2.4 的業務規則對應，包含 `spec.md` 與 `.feature` 檔定義的業務規則；本次變更定義的每條業務規則至少有一個情境以標籤引用。
+ 以下語法機制已查證，撰寫條目、示範與檢核項目時以此為準，不需再列於總結供查證：
  - 檔案 : 一個檔案最多一個 `Feature`；`Background` 位於所有情境之前；Gherkin 沒有狀態、版本與變更日誌欄位。
  - 語言 : 未寫 `# language:` 時，關鍵字預設為英文。
  - 同義關鍵字 : `Feature` 為 `Business Need`、`Ability`；`Scenario` 為 `Example`；`Scenario Outline` 為 `Scenario Template`；`Examples` 為 `Scenarios`；`*` 可取代任一步驟關鍵字。`Rule` 與 `But` 皆有效。
  - 歸屬 : `Rule` 之下的情境只歸屬該 `Rule`。
  - 描述 : 可寫於 `Feature`、`Rule`、`Background`、`Scenario`、`Scenario Outline` 與 `Examples` 之下，可包含空行；以 `@`、`#` 或所在位置可接續的關鍵字加冒號開頭的行，會被解析為標籤、註解或語法元素；`Background` 與情境的描述中，以步驟關鍵字加空格（如 `Given `、`* `）開頭的行會被解析為步驟。
  - 註解 : 只有行首（可有前置空格）的 `#` 為註解；步驟行末的 `#` 會成為步驟內容；標籤行例外，可於空格後接 `#` 註解。
  - 標籤 : 可用於 `Feature`、`Rule`、`Scenario`、`Scenario Outline` 與 `Examples`，不可用於 `Background`；名稱不得含空白，可含連字號與斜線（如 `@BR-01`、`@001/BR-01`）。
  - 步驟資料 : Doc String 以 `"""` 或三個反引號包圍；資料表以 `|` 分隔，同一張表各列的欄數須相同。
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 工具與標準版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依 `.feature` 檔 的內容判定，並寫明由腳本、人工或模型判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
