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
+ 抽象化、建模與結構分解原理憲章 : `.claude/memory/constitution/abstraction-modeling-and-structural-decomposition.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **API 指南** 為範本撰寫基礎，將條目詮釋為 **{{情境}}** 的實行範本。
+ **需求工程與優先級原理憲章** 的 SA-2.1（`api-spec` 的描述，不含錯誤碼）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ **抽象化、建模與結構分解原理憲章** 的 SA-3.6（資料結構契約）直接寫為規約條目，條目名稱後以括號標示面向者只撰寫該面向；其餘條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 契約符合 **{{情境}}** 的驗證規則，以腳本檢核。
+ 每份結構的必填關鍵字如下，依 SA-3.6 寫為條目，以腳本檢核是否填寫。
  - 根層級 : `$schema`、`$id`、`title`、`description`、`type`；型別為物件時加上 `properties` 與 `required`。
  - `$id` 包含主要版本；重複使用的結構定義於 `$defs`，以 `$ref` 引用，不重抄。
  - 欄位 : `type` 與 `description`；字串依指南寫出 `format`、`pattern` 或 `enum`，以及 `minLength`、`maxLength`；數值寫出 `minimum`、`maximum` 並於說明註明單位；陣列寫出 `items`、`minItems`、`maxItems`。
  - 自由文字於說明註明「無格式限制」；欄位之間恆成立的關係寫於根層級的 `description`。
+ 根層級的 `description` 以 `來源操作:` 列出使用該結構的操作；來源操作以 `<模組>.<操作>` 標示，如 `Order.cancel`，該操作須存在於對應的 `micro-spec.md`；依 SA-3.6 寫為條目，以腳本檢核。
+ 不以 `additionalProperties: false` 拒絕未知欄位；未知欄位忽略，已知欄位違規時拒絕；以腳本檢核。
+ 於 SA-3.6 的條目附上 結構文件 的空白骨架，以 `json` 程式碼區塊呈現；欄位與順序與上列結構相同，待填內容以 `<待填 : 說明>` 標示，不填入虛構的內容；此標記為骨架的內容，不視為規約未填寫的標記；完成的文件不得留有 `<待填 :`，以腳本檢核；結構文件沒有狀態欄位，所屬契約於 `contracts.md` 的狀態為已凍結者視為完成。
+ `api-spec` 的每段描述（不含錯誤碼）只有一種解讀，不論由使用者提供或由模型產出，依 SA-2.1 `NON-NEGOTIABLE` 寫為條目，由人工或模型判定；文件未規定、留給實作決定的內容，不屬於有多種解讀。
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 工具與標準版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依 `api-spec` 的內容判定，並寫明由腳本、人工或模型判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
