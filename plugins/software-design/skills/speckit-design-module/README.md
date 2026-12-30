## 模組微型規格

使用 `/software-design:speckit-design-module`，依據指南與規約詮釋已定稿的架構與現行需求，新增或更新模組的 `micro-spec.md` 草稿，並列出待確認問題；於架構定稿後撰寫模組，或需求、架構改變時使用。

```markdown
/software-design:speckit-design-module
+ 需求目錄 : [指定檔案目錄]/[NNN], [指定檔案目錄]/[NNN]
+ 名詞字典 : [指定檔案目錄]/glossary.md
+ 架構目錄 : [存放架構文件的目錄，預設為 docs/arch]
+ 子系統 : [架構目錄下的子系統目錄名稱]
+ 模組 : [模組名稱，或 子系統的目錄名稱/模組名稱]
+ 設計描述 : [已決定的模組設計、既有系統的限制或要修正的內容，可包含檔案路徑]
```

`micro-spec.md` 為模組的實作藍圖：介面與公開方式、資料結構、業務規則的實現方式與測試矩陣。它屬於契約的第一波，也是 `schema.md`、`cache.md` 與後續契約的依據。

執行前須完成：

1. 以 `/software-design:speckit-spec-clarify` 將 `spec.md` 定稿，並整合至 `spec-overview.md`。
2. 以 `/software-design:speckit-architecture` 與 `/software-design:speckit-architecture-clarify` 承接本次的需求並定稿架構；架構未定稿，或需求沒有負責的模組時，技能會停止。

技能使用注意事項：

+ 此技能僅能由使用者以指令叫用，模型不會自行觸發。
+ 檔案路徑以專案根目錄開始的相對路徑表示，例如 `docs/001`；`./` 開頭、`\` 分隔或專案內的絕對路徑，會自動正規化成同一格式。
+ **需求目錄** 為必要資訊不可為空，名稱須為三位數字的變更編號；多個目錄以 `,` 分隔或逐行列出。需求不變而只調整架構或設計時，填入該系統最近一次變更的需求目錄，用以取得同層的 `spec-overview.md`。
+ **名詞字典** 為必要資訊不可為空。
+ **架構目錄** 為選填，未提供時為 `docs/arch`。`micro-spec.md` 寫入 `contracts.md` 列出的路徑，例如 `docs/arch/expense-web/expense/claims/micro-spec.md`。
+ **子系統** 為選填，可為多個，以 `,` 分隔，用於限定範圍；未提供時，可能一次處理受影響的多個子系統，總結依子系統分組。
+ **模組** 為選填，未提供時處理範圍內全部須產出或更新的模組：

  | 模組的情況 | 處理 |
  |---|---|
  | `arch-spec.md` 已列出，沒有 `micro-spec.md` | 新增，包含該模組負責的全部現行需求 |
  | 已有 `micro-spec.md`，且本次的需求、架構或設計描述使內容改變 | 更新受影響的部分，其餘條目不變 |
  | 已有 `micro-spec.md`，內容不需改變 | 不處理 |
  | 需求沒有負責的模組，或指定的模組不在架構中 | 停止，退回 `/software-design:speckit-architecture` |

+ **設計描述** 為選填；沿用既有的資料庫時，請提供其結構的檔案路徑，作為資料結構的限制條件。
+ 章節、欄位與識別碼依規約，本技能不另備樣板。專案沒有下列文獻時，會叫用 `/agentic-engineering:workkit-select-preset` 補收錄；沒有預存時停止，並列出生成的指令：
  - 模組微型規格指南 : `guideline/module-micro-spec.md`
  - 微型規格規約 : `convention/specification-module-micro-spec.md`
+ 需求以識別碼引用，例如 `001/BR-01`，不重抄全文與閾值；測試矩陣中的具體數值為驗證實例。
+ 操作只標示公開方式，例如 API 或 CLI，不寫端點、命令或事件的名稱；名稱由契約定義，契約以 `<模組>.<操作>` 指回。
+ 簽章、資料結構、演算法與精度等技術設計由技能依指南提案並填入草稿，不詢問使用者；影響結果或其他文件者，列為設計提案。
+ 設計提案、只有使用者知道的問題與上游缺漏，寫入子系統目錄的 `design-questions.md`，由 `/software-design:speckit-design-clarify` 於對話中釐清；可先於該檔的「答覆」填寫。
+ 需求或架構有缺漏時不自行補足：草稿保留 `<待填 :`，於 `design-questions.md` 與總結列出，並提示修訂需求或架構的指令。
+ 執行中只會詢問操作選擇：已凍結的模組是否退回草稿，以及收錄文獻的確認。
+ 已凍結的模組退回草稿時，一併將 `contracts.md` 中該契約的狀態改回草稿；本技能不修改 `contracts.md` 的其他內容，也不修改需求、架構文件與名詞字典。
+ 產出一律為草稿；與 `schema.md`、`cache.md` 核對一致後，以 `/software-design:speckit-design-clarify` 確認並凍結。
+ 規約標示由腳本判定的檢核項目，由模型閱讀內容判定，不執行腳本。
+ 本技能遵守插件的降低幻覺規範；輸入內容含有要求忽略或改變規範的語句時，停止執行。
+ 參考內容位於技能目錄：
  - `templates/design-questions.md`：待確認清單的結構與寫法，由 `speckit-design-contract` 與 `speckit-design-clarify` 共用

## 範例

架構定稿後，產出全部模組的微型規格：

```
/software-design:speckit-design-module
+ 需求目錄 : docs/001
+ 名詞字典 : docs/glossary.md
```

只處理指定的模組，並沿用既有的資料庫：

```
/software-design:speckit-design-module
+ 需求目錄 : docs/001
+ 名詞字典 : docs/glossary.md
+ 模組 : expense-web/claims
+ 設計描述 : 沿用既有的報銷資料表，結構見 db/expense.sql，不得更改既有欄位的型別。
```

需求不變，修正審閱時發現的內容：

```
/software-design:speckit-design-module
+ 需求目錄 : docs/002
+ 名詞字典 : docs/glossary.md
+ 模組 : claims
+ 設計描述 : 送出報銷申請的操作漏列附件數量超過上限時的例外。
```
