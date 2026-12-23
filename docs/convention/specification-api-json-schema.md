<!-- 規約文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/specification-api-json-schema.md -->
<!-- JSON Schema 2020-12 規約 : 依「06 規約組合」的 API 契約規約描述範本撰寫 -->
<!-- 版本 : 採用 Draft 2020-12（目前版本），2026-12-23 依 https://json-schema.org/specification 核對 -->
<!-- 範本基礎 : RESTful API 設計指南 -->
<!-- 範圍 : JSON Schema 只描述資料的結構，不描述端點；契約包含端點時採用 OpenAPI 3.1 規約。錯誤碼由錯誤碼與 CLI Exit Code 規約承接 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : 規格驅動文件

# JSON Schema 2020-12 規約

## 宣告

+ 規約名稱 : JSON Schema 2020-12 規約
+ 輸出文件 : `.claude/memory/convention/specification-api-json-schema.md`
+ 情境 : JSON Schema Draft 2020-12

## 參考文件

+ API 指南 : `.claude/memory/guideline/restful-api-design.md`
+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **API 指南** 為範本撰寫基礎，將條目詮釋為 **{{情境}}** 的實行範本。
+ **需求工程與優先級原理憲章** 的 SA-2.1（`api-spec` 的描述，不含錯誤碼）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 契約符合 **{{情境}}** 的驗證規則，以腳本檢核。
+ `api-spec` 的每段描述（不含錯誤碼）只有一種解讀，不論由使用者提供或由模型產出，依 SA-2.1 `NON-NEGOTIABLE` 寫為條目，由人工或模型判定；文件未規定、留給實作決定的內容，不屬於有多種解讀。
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 工具與標準版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依 `api-spec` 的內容判定，並寫明由腳本、人工或模型判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
