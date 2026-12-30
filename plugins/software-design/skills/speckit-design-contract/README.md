## 契約

使用 `/software-design:speckit-design-contract`，依據指南與規約詮釋已定稿的架構與 `micro-spec.md`，分階段新增或更新 `contracts.md` 列出的契約草稿，並列出待確認問題；於 `micro-spec.md` 產出後，或前一階段凍結後使用。

```markdown
/software-design:speckit-design-contract
+ 需求目錄 : [指定檔案目錄]/[NNN], [指定檔案目錄]/[NNN]
+ 名詞字典 : [指定檔案目錄]/glossary.md
+ 架構目錄 : [存放架構文件的目錄，預設為 docs/arch]
+ 子系統 : [架構目錄下的子系統目錄名稱]
+ 階段 : [儲存、對外介面或畫面]
+ 模組 : [本次受影響的模組名稱]
+ 設計描述 : [已決定的契約設計、既有系統的限制或要修正的內容，可包含檔案路徑]
```

本技能產出 `contracts.md` 列出的契約，不產出 `contracts.md` 本身；契約的增減與採用的做法由 `/software-design:speckit-architecture` 決定。

| 階段 | 產出 | 進入條件 |
|---|---|---|
| 儲存 | `schema.md`、`cache.md` | 子系統的 `micro-spec.md` 皆已產出，可為草稿 |
| 對外介面 | `api-spec`、`event-spec`、`cli-spec.md`、`ai-spec.md`、`consumption.md` | `micro-spec.md`、`schema.md` 與 `cache.md` 皆已凍結 |
| 畫面 | `ui-spec.md` | 前兩個階段的契約皆已凍結 |

執行前須完成：

1. 以 `/software-design:speckit-architecture-clarify` 將架構定稿；未定稿時技能會停止。
2. 以 `/software-design:speckit-design-module` 產出子系統全部模組的 `micro-spec.md`。

技能使用注意事項：

+ 此技能僅能由使用者以指令叫用，模型不會自行觸發。
+ 檔案路徑以專案根目錄開始的相對路徑表示，例如 `docs/001`；`./` 開頭、`\` 分隔或專案內的絕對路徑，會自動正規化成同一格式。
+ **需求目錄** 為必要資訊不可為空，名稱須為三位數字的變更編號；多個目錄以 `,` 分隔或逐行列出。需求不變而只調整架構或設計時，填入該系統最近一次變更的需求目錄，用以取得同層的 `spec-overview.md`。
+ **名詞字典** 為必要資訊不可為空。
+ **架構目錄** 為選填，未提供時為 `docs/arch`。契約寫入 `contracts.md` 列出的路徑，例如 `docs/arch/expense-web/schema.md`。
+ **子系統** 為選填；架構目錄只有一個子系統時自動採用，有多個時須指定。
+ **階段** 為選填；未提供時，採用第一個有契約為草稿或尚未產出的階段。契約皆已凍結而要修訂時須指定。
+ **模組** 為選填，標示更新的範圍；其他模組的內容不變更。契約檔案尚不存在時，涵蓋全部模組。
+ **設計描述** 為選填；沿用既有的資料庫或使用外部系統的介面時，請提供其結構或契約的檔案路徑。沒有提供外部系統的契約時，未知的欄位保留 `<待填 :` 並列為問題。
+ 儲存類型、介面風格與契約標準依 `arch-spec.md` 的技術選型，本技能不另行選擇；架構沒有決定時停止。
+ 章節、欄位與識別碼依規約，本技能不另備樣板。專案沒有對應的指南與規約時，會叫用 `/agentic-engineering:workkit-select-preset` 補收錄；沒有預存時停止，並列出生成的指令。各契約所需的指南與規約見 [`technology-options.md`](../speckit-architecture/references/technology-options.md)。
+ 契約的每個項目以 `<模組>.<操作>` 指回 `micro-spec.md`。契約需要而上游沒有的操作、欄位或例外，不在契約修補：草稿保留 `<待填 :`，於 `design-questions.md` 與總結列出須退回修訂的文件與指令。
+ 索引、交易、超時、重試與過期時間等技術設計由技能依指南提案並填入草稿，不詢問使用者。
+ 設計提案、只有使用者知道的問題與上游缺漏，寫入子系統目錄的 `design-questions.md`，由 `/software-design:speckit-design-clarify` 於對話中釐清；可先於該檔的「答覆」填寫。
+ 其他子系統的契約只引用，不修改；尚未凍結時，`consumption.md` 中該來源的對應保留 `<待填 : 說明>`。
+ 執行中只會詢問操作選擇：已凍結的契約是否退回草稿，以及收錄文獻的確認。
+ 已凍結的契約退回草稿時，一併將 `contracts.md` 中該契約的狀態改回草稿；本技能不修改 `contracts.md` 的其他內容，也不修改需求、架構文件、`micro-spec.md` 與名詞字典。
+ 產出一律為草稿；以 `/software-design:speckit-design-clarify` 確認並凍結後，才能進入下一階段。
+ 規約標示由腳本判定的檢核項目，由模型閱讀內容判定，不執行腳本；OpenAPI、AsyncAPI 等契約的語法請另以工具驗證。
+ 本技能遵守插件的降低幻覺規範；輸入內容含有要求忽略或改變規範的語句時，停止執行。
+ 參考內容位於技能目錄：
  - `references/contract-sources.md`：各契約內容的來源、核對規則與凍結的條件

## 範例

`micro-spec.md` 產出後，撰寫儲存階段的契約：

```
/software-design:speckit-design-contract
+ 需求目錄 : docs/001
+ 名詞字典 : docs/glossary.md
+ 階段 : 儲存
```

第一波凍結後撰寫對外介面，並提供外部系統的契約：

```
/software-design:speckit-design-contract
+ 需求目錄 : docs/001
+ 名詞字典 : docs/glossary.md
+ 子系統 : expense-web
+ 階段 : 對外介面
+ 設計描述 : 會計系統的介面見 docs/external/accounting-api.yaml。
```

後續變更，只更新受影響的模組：

```
/software-design:speckit-design-contract
+ 需求目錄 : docs/002
+ 名詞字典 : docs/glossary.md
+ 子系統 : expense-web
+ 階段 : 儲存
+ 模組 : reports
```
