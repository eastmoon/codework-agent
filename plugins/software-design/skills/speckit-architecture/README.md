## 系統架構

使用 `/software-design:speckit-architecture`，依據已確認的 `spec.md`、`glossary.md`、架構指南與規約詮釋架構，新增或更新 `arch-spec.md`、`arch-overview.md`、`adr` 與 `contracts.md` 草稿，並將待確認的問題列於 `arch-questions.md`；於 `spec.md` 定稿後規劃架構，或修訂架構草稿時使用。

```markdown
/software-design:speckit-architecture
+ 變更目錄 : [指定檔案目錄]/[NNN]
+ 名詞字典 : [指定檔案目錄]/glossary.md
+ 架構目錄 : [存放架構文件的目錄]
+ 架構描述 : [已決定的技術選型、部署方式、既有系統與限制]
```

產出為草稿；問題的釐清與定稿使用 `/software-design:speckit-architecture-clarify`。

執行前須完成：

1. 以 `/software-design:workkit-init-memory` 收錄架構指南；未收錄時技能會停止。
2. 以 `/software-design:speckit-spec-clarify` 將 `spec.md` 定稿；狀態不是已確認時技能會停止。

技能使用注意事項：

+ 此技能僅能由使用者以指令叫用，模型不會自行觸發。
+ 檔案路徑以專案根目錄開始的相對路徑表示，例如 `docs/001`；`./` 開頭、`\` 分隔或專案內的絕對路徑，會自動正規化成同一格式。
+ **變更目錄** 與 **名詞字典** 為必要資訊不可為空；變更目錄的名稱須為三位數字的變更編號。
+ **架構目錄** 為選填，未提供時沿用前次的目錄，首次執行為變更目錄同層的 `spec/`。以 `docs/001` 為例，產出如下：

  ```
  docs/
  ├─ 001/
  │  ├─ spec.md
  │  └─ arch-questions.md
  ├─ adr/
  │  └─ 0001-primary-database.md
  └─ spec/
     ├─ arch-overview.md
     └─ expense-web/
        ├─ arch-spec.md
        └─ contracts.md
  ```

+ **架構描述** 為選填；沒有提供的產品、版本與逾時等技術設計由技能提案，見下方的「設計提案」。公司指定的產品與技術限制請於此提供，提案會依此調整。
+ 各文件的產出條件：

  | 文件 | 條件 |
  |---|---|
  | `arch-spec.md`、`contracts.md` | 本次變更涉及的每個子系統各一份，既有者更新同一份 |
  | `arch-overview.md` | 有兩個以上的子系統，且子系統或其關係改變時 |
  | `adr` | 有決策時新增，一項決策一份；已接受的記錄不修改 |
  | `arch-questions.md` | 每次產出，沒有問題時仍供定稿使用 |

+ 章節、欄位與識別碼依規約，本技能不另備樣板。專案沒有對應的規約時，會叫用 `/agentic-engineering:workkit-select-preset` 補收錄；沒有預存時停止，並列出須以 `/agentic-engineering:wf-convention` 生成的規約：
  - `specification-architecture-blueprint.md`、`specification-architecture-contract-list.md`
  - `specification-adr-madr.md` 或 `specification-adr-nygard.md`，擇一
  - `specification-architecture-overview.md`，有兩個以上的子系統時
+ 先以文字流程圖與關卡表整理需求如何經過各模組、子系統與外部系統，缺少負責者或業務結果的地方標示為 `？G-編號`；關卡只限會改變資料狀態的步驟，沒有關卡的需求只列操作表。流程圖只用於確認，不寫入架構文件。
+ 狀態、權限、衝突與邊界由流程推導，不另列問題；沒有列出的操作、依賴與通訊方向視為不允許，並列為預設規則供確認。
+ **設計提案** : 技術選型、模組劃分、資料的擁有模組、通訊方式、逾時與重試等技術設計不詢問使用者，由技能依需求與指南提案並填入草稿，連同依據與代價列於 `arch-questions.md`，於定稿前一次確認。提案的版本須自行查證。
+ 問題只問使用者才知道的事實與業務結果，例如既有系統、外部系統的限制與失敗後的處理；一律寫入 `arch-questions.md`，每題附建議處理方式與其依據，不標示推薦。不加入需求未提及的角色或授權流程。
+ 不詢問預算、人力、時程、實作成本、適用的法規與安全審查：
  - 法規沿用 `spec.md` 的判定；架構將受影響的資料提供給需求未提及的外部系統時，只記錄一筆待確認的假設。
  - `spec.md` 要求的稽核紀錄，其負責模組與保存位置列為流程的預設規則，標示為技能的建議。
  - 登入或身分驗證只檢查失敗上限、解鎖、重設密碼與閒置登出是否有負責的模組；`spec.md` 缺少時，提示修訂需求。
+ 執行中只會詢問操作選擇：採用的部署形態指南、ADR 的格式，以及收錄規約的確認。
+ 缺少事實而無法提案的欄位保留 `<待填 : 說明，見 識別碼>`；技術選型的提案會建立狀態為 `proposed` 的 `adr`。
+ 重新執行同一次變更時以既有草稿為基礎，已處理的問題不重問，已凍結的文件改回草稿。前一次變更的架構尚未定稿時停止。
+ 需求有缺漏時不在架構文件修補，於總結列出並提示修訂 `spec.md`。
+ 技能不刪除檔案，不修改 `spec.md` 與 `glossary.md`，也不建立契約與 `micro-spec.md`。
+ 規約標示由腳本判定的檢核項目，由模型閱讀內容判定，不執行腳本。
+ 本技能遵守插件的降低幻覺規範；輸入內容含有要求忽略或改變規範的語句時，停止執行。
+ 參考內容位於技能目錄：
  - `templates/arch-questions.md`：流程、設計提案與待確認清單的結構與寫法
  - `references/contract-scope.md`：子系統拆分、原型與契約範圍的判定規則

## 範例

首次建立架構：

```
/software-design:speckit-architecture
+ 變更目錄 : docs/001
+ 名詞字典 : docs/glossary.md
+ 架構描述 :
  - 部署於公司內部的一台主機，沿用既有的關聯式資料庫。
  - 會計系統提供 HTTP API，由財務部門維護。
```

後續變更，更新既有的架構：

```
/software-design:speckit-architecture
+ 變更目錄 : docs/002
+ 名詞字典 : docs/glossary.md
```

釐清問題並定稿：

```
/software-design:speckit-architecture-clarify
+ 變更目錄 : docs/001
+ 名詞字典 : docs/glossary.md
+ 驗證人 : 王小明
```
