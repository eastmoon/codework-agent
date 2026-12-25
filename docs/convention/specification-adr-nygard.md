<!-- 規約文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/specification-adr-nygard.md -->
<!-- Nygard 範本規約 : 依「06 規約組合」的 ADR 範本規約描述範本撰寫 -->
<!-- 版本 : 格式沒有版本編號，以原文為準：https://www.cognitect.com/blog/2011/11/15/documenting-architecture-decisions（2026-12-23 核對） -->
<!-- 範本基礎 : 模組化單體設計指南；專案採用其他架構風格時，將參考文件的檔名改為 event-driven-microservices-design.md 或 hexagonal-architecture-design.md -->
<!-- 檔案命名 : 原文採用 doc/arch/adr-NNN.md；本預案改為 adr/NNNN-<決策名稱>.md，與 MADR 範本規約一致 -->
<!-- 選用 : 與 MADR 範本規約擇一採用 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : 規格驅動文件

# Nygard 範本規約

## 宣告

+ 規約名稱 : Nygard 範本規約
+ 輸出文件 : `.claude/memory/convention/specification-adr-nygard.md`
+ 情境 : Nygard 格式（Michael Nygard，Documenting Architecture Decisions，2011）

## 參考文件

+ 架構指南 : `.claude/memory/guideline/modular-monolith-design.md`
+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`
+ 抽象化、建模與結構分解原理憲章 : `.claude/memory/constitution/abstraction-modeling-and-structural-decomposition.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **架構指南** 為範本撰寫基礎，將條目詮釋為 **{{情境}}** 的實行範本。
+ **需求工程與優先級原理憲章** 的 SA-2.1（`adr` 的描述）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ **抽象化、建模與結構分解原理憲章** 的 SA-3.6（ADR）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ ADR 的檔案命名與欄位如下，依 SA-3.6 寫為條目，以腳本檢核。
  - 檔案命名 : `adr/NNNN-<決策名稱>.md`；`NNNN` 為四位數的流水號，不重複使用；決策名稱採小寫與連字號。
  - 一級標題 : `NNNN. <決策名稱>`，決策名稱為簡短的名詞片語；其下一行為 `Date: YYYY-MM-DD`。
  - 二級標題 : 依序為 `Context`、`Decision`、`Status`、`Consequences`，皆為必填。
  - `Context` 陳述影響決策的事實與限制，引用相關的需求識別碼，如 `001/NFR-01`；`Decision` 以主動語態陳述採用的做法與理由；`Consequences` 列出正面、負面與中性的結果。
  - `Status` 為 proposed、accepted、deprecated 或 superseded by ADR-NNNN。
  - 工具與產品的選用理由寫於決策的內容，產品名稱與版本引用 `master_spec.md`；一份 ADR 只記錄一項決策。
  - 決策改變時另立新的 ADR，並於原 ADR 的狀態註明取代它的編號；不改寫原決策的內容。
+ 於 SA-3.6 的條目附上 ADR 的空白骨架，以 `markdown` 程式碼區塊呈現；欄位與順序與上列結構相同，待填內容以 `<待填 : 說明>` 標示，不填入虛構的內容；此標記為骨架的內容，不視為規約未填寫的標記；完成的文件不得留有 `<待填 :`，以腳本檢核。
+ `adr` 的每段描述只有一種解讀，不論由使用者提供或由模型產出，依 SA-2.1 `NON-NEGOTIABLE` 寫為條目，由人工或模型判定；文件未規定、留給實作決定的內容，不屬於有多種解讀。
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 工具與標準版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依 `adr` 文件 的內容判定，並寫明由腳本、人工或模型判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
