## 專案初始化

使用 `/agentic-engineering:workkit-init-project`，依據建置清單檢查專案，並以插件腳本建立代理應用框架的專案結構；於新專案或既有專案導入代理應用框架時使用。

```markdown
/agentic-engineering:workkit-init-project
+ 建置項目 : [選填，僅執行的項目代號，以 , 分隔]
+ 專案名稱 : [選填，README.md 的標題，預設為專案目錄名稱]
+ 專案簡介 : [選填，一至兩句話說明專案用途，寫入 README.md 與 AGENTS.md]
```

技能使用注意事項：

+ 此技能僅能由使用者以指令叫用，模型不會自行觸發。
+ 建置位置固定為專案根目錄。
+ **建置項目** 為選填；為空時執行建置清單的所有項目。
+ 執行前會列出各項目的狀態與動作 ( 建立、補齊、略過、待確認 )，經使用者確認後才開始建置。
+ 詢問僅發生於以下情形：
  - 執行計畫確認。
  - 建置參數，例如 `README.md` 的專案名稱與簡介；僅於叫用時未提供時詢問。
  - 覆寫確認，例如 `AGENTS.md` 已存在時詢問保留或覆寫。
+ **專案名稱**、**專案簡介** 依序取自叫用時的輸入、執行中詢問的回覆、預設值；專案簡介由 `README.md` 與 `AGENTS.md` 共用，只詢問一次。未提供專案簡介時兩個檔案皆寫入待辦標記 `TODO(PROJECT_SUMMARY)`，`workkit-inspect-project` 的 C1.2 會列出需要補齊的位置。
+ `README.md` 已存在時略過，不詢問專案名稱與簡介。
+ 既有內容不會被覆寫，除非於覆寫確認中選擇覆寫；補齊僅新增缺少的內容。
+ 建置一律由插件腳本 `shell/init-project.sh` 執行；腳本由插件另行提供，不由本技能產生。
+ 參考內容位於技能目錄：
  - `references/init-items.md`：建置清單，含項目格式與內附清單；新增項目時於此加列，並於插件 `shell/` 目錄撰寫對應腳本。

## 建置清單

| 代號 | 名稱 | 建置內容 |
|---|---|---|
| `gitattributes` | Git 屬性 | `.gitattributes`，不存在時建立 |
| `gitignore` | Git 忽略規則 | `.gitignore`，不存在時建立 |
| `cache` | 快取目錄忽略 | `.gitignore` 補齊 `cache/`、`.claude/cache/` 規則 |
| `readme` | 專案說明 | `README.md`，不存在時建立含專案名稱與專案簡介的最低限度文件 |
| `memory` | 專案記憶目錄 | `.claude/memory/` 及 `infrastructure/`、`knowledge/`、`constitution/`、`guideline/`、`convention/` |
| `definition` | 記憶定義範本 | `.claude/memory/definition/` 的 6 份範本，補齊缺少的範本 |
| `agents` | 代理人說明 | `AGENTS.md` 預設骨架，專案簡介與 `README.md` 共用 |
| `claude` | Claude 入口 | `CLAUDE.md`，含 `@AGENTS.md` 引用 |

## 記憶定義範本

`definition` 自插件內各技能目錄的 `definition.md` 複製代理工程技能所需的描述範本，並更名為下表的正式名稱；填寫完成並移除所有待辦標記後，相應技能在對話未提供內容時讀取範本：

| 範本 | 來源 | 讀取的技能 | 內容 |
|---|---|---|---|
| `architecture.md` | `skills/workkit-generate-architecture/definition.md` | `workkit-generate-architecture` | 專案類型勾選與架構描述 |
| `constitution.md` | `skills/wf-constitution/definition.md` | `wf-constitution` | 預存憲章勾選區塊，以及憲章來源文件，每個一級標題為一份憲章 |
| `knowledge.md` | `skills/wf-knowledge/definition.md` | `wf-knowledge` | 預存知識勾選區塊，以及知識來源文件，每個一級標題為一份知識文件；選用，不使用時刪除範例章節且不勾選預存 |
| `guideline.md` | `skills/wf-guideline/definition.md` | `wf-guideline` | 預存指南勾選區塊，以及指南來源文件，每個一級標題為一份指南 |
| `convention.md` | `skills/wf-convention/definition.md` | `wf-convention` | 預存規約勾選區塊，以及規約來源文件，每個一級標題為一份規約 |
| `checks.md` | `skills/workkit-generate-checks/definition.md` | `workkit-generate-checks` | 每個一級標題為一份規約的檢查設定 |

+ 預存勾選區塊依插件 `memory/catalog.md` 產生；目錄的領域欄有值時依領域分組，領域行 `- <領域>` 不是項目，依職務涉及的領域勾選其下的 `- [ ] <名稱> ( <代號> )`。
+ 調整範本內容時修改技能目錄的 `definition.md`；已複製至專案的範本不會被覆寫，除非於覆寫確認中選擇覆寫。
+ 章節只填寫一部分時，相應技能停止並列出未填寫的部分；已勾選預存時可保留未編輯的範例章節；對話中已提供內容時，技能採用對話內容，不讀取範本。
+ 定義是生成記憶的依據，不屬於記憶內容；其他技能參考記憶時不讀取此目錄。

## 範例

執行建置清單的所有項目：

```
/agentic-engineering:workkit-init-project
```

於叫用時提供專案名稱與簡介，建置時不再詢問：

```
/agentic-engineering:workkit-init-project
+ 專案名稱 : order-service
+ 專案簡介 : 提供訂單建立、查詢與取消的後端服務。
```

僅檢查 Git 忽略規則與快取目錄忽略：

```
/agentic-engineering:workkit-init-project
+ 建置項目 : gitignore, cache
```
