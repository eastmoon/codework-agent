<!-- 規約文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/specification-requirements-gherkin.md -->
<!-- Gherkin 語法規約 : 依「06 規約組合」的 Gherkin 語法規約描述範本撰寫 -->
<!-- 版本 : 採用 Cucumber Gherkin 43（最新為 43.1.2），2026-12-23 依 https://github.com/cucumber/gherkin 的發行版本核對 -->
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
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 工具與標準版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依 `.feature` 檔 的內容判定，並寫明由腳本、人工或模型判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
