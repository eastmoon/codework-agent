<!-- 規約文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/specification-requirements-markdown.md -->
<!-- Markdown 規格書規約 : 依「06 規約組合」的規格書規約描述範本撰寫 -->
<!-- 範本基礎 : Agile BDD / User Story 指南；專案採用其他方向時，將參考文件的檔名改為 use-case.md 或 rfc-specification.md，並改寫章節結構中的 User Story -->
<!-- 標記內容 : 需求 ID 的格式與章節結構採用描述範本的範例；專案有自己的格式時，修改後再生成 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : 規格驅動文件

# Markdown 規格書規約

## 宣告

+ 規約名稱 : Markdown 規格書規約
+ 輸出文件 : `.claude/memory/convention/specification-requirements-markdown.md`
+ 情境 : Markdown 文件

## 參考文件

+ 需求指南 : `.claude/memory/guideline/agile-bdd-user-story.md`
+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`
+ 抽象化、建模與結構分解原理憲章 : `.claude/memory/constitution/abstraction-modeling-and-structural-decomposition.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **需求指南** 為範本撰寫基礎，將條目詮釋為 **{{情境}}** 的實行範本。
+ **需求工程與優先級原理憲章** 的 SA-2.5（唯一識別碼）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ **抽象化、建模與結構分解原理憲章** 的 SA-3.6（規格書）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 需求 ID 的格式為 `FR-\d{3}`；以腳本檢核。
+ 需求不含主觀詞，依指南的 SA-2.1 `NON-NEGOTIABLE` 寫為條目，列出禁用的詞彙，以腳本檢核。
+ 需求只有一種解讀，不論由使用者提供或由模型產出，依指南的 SA-2.1 `NON-NEGOTIABLE` 寫為條目，由人工或模型判定。
+ 需求之間沒有衝突，術語與 `glossary.md` 一致，依指南的 SA-2.3 `NON-NEGOTIABLE` 與 SA-3.3 寫為條目，由人工或模型判定。
+ 規格書的章節結構為 User Story、功能需求、量化指標、異常邊界、Assumptions；尚未解答的邊界情境列入 Assumptions；章節結構與標籤依 SA-3.6 寫為條目。
+ 不指定適用的法規；法規屬於 `spec.md` 的需求內容。
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 工具與標準版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依 `glossary.md` 與 `NNN/spec.md` 的內容判定，並寫明由腳本、人工或模型判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
