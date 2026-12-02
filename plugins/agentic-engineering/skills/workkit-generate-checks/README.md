## 檢查腳本生成

使用 `/agentic-engineering:workkit-generate-checks`，依據規約的檢核清單生成可執行的檢查腳本與項目對照文件；於規約生成並審閱後，要以腳本驗證規約時使用。

```markdown
/agentic-engineering:workkit-generate-checks
+ 規約文件 : [選填，規約文件路徑；未指定時讀取檢查定義]
+ 檢查範圍 : [選填，受檢檔案的路徑樣式，以 , 分隔]
+ 架構記憶 : [選填，預設為 .claude/memory/infrastructure/architecture.md]
+ 輸出目錄 : [選填，預設為 .claude/checks/<規約檔名>]
```

技能使用注意事項：

+ 檔案路徑以專案根目錄開始的相對路徑表示，例如 `.claude/memory/convention/python-readability.md`；`./` 開頭、`\` 分隔或專案內的絕對路徑，會自動正規化成同一格式。
+ 此技能僅能由使用者以指令叫用，模型不會自行觸發。
+ **規約文件** 須包含 `**CHECKLIST**` 段落。
  - 未指定時讀取檢查定義 `.claude/memory/definition/checks.md`：每個一級標題為一份規約的檢查設定，欄位與呼叫範例相同；多個章節時詢問採用哪一個。
  - 檢查定義由 `workkit-init-project` 建立，不存在、仍含待辦標記，或殘留範本提示文字 ( 只刪除 `TODO(<代號>): ` 前綴 ) 時停止並列出未填寫的位置。
+ **檢查範圍** 未提供時，依架構記憶中可寫入的原始碼、測試目錄與程式語言推導；無法推導時詢問。
+ 每個 CHECKLIST 項目編號為 `P<原則序號>-C<項目序號>`，並分類為：
  - 腳本檢查 : 以 bash 與 POSIX 工具可由單一檔案文字判定，且參數皆已寫明；產生檢查腳本。
  - 模型檢查 : 需理解語意、跨檔案或執行程式才能判定；列於對照文件。
  - 待確認 : 可由程式判定但規約缺少參數；列出缺少的資訊，不自行補值。
+ 分類表經使用者確認後才產生腳本；每個檢查腳本以通過與違反樣本在容器中驗證，通過後才輸出。
  - 驗證需要 Docker，使用 `bash:5.2` 映像檔，且不連線網路。
+ 產出位於輸出目錄：
  - `checks/<項目編號>.sh` : 檢查腳本。
  - `manifest.txt` : 執行清單，記錄檢查範圍與執行的項目。
  - `checks.md` : 項目對照、模型檢查、待確認與執行方式。
+ 執行器 `shell/checks.sh` 由插件提供，不由本技能產生；本技能不註冊掛勾。
+ 輸出目錄中不在本次清單的舊檢查腳本不會刪除，僅於總結列出；執行器只執行清單中的腳本。
+ 參考內容位於技能目錄：
  - `references/classification.md` : 分類準則。
  - `references/check-interface.md` : 檢查腳本介面與驗證樣本規範。
  - `templates/manifest.txt`、`templates/checks.md` : 執行清單與對照文件的參考結構。
+ 快取目錄 `.claude/cache/workkit-generate-checks/` :
  - `prompt.md` : 原樣保存本次呼叫技能的完整輸入，每次執行覆寫。
  - `build/` : 待驗證的檢查腳本與執行清單。
  - `verify/` : 驗證樣本。

## 範例

依規約生成檢查，檢查範圍由架構記憶推導：

```
/agentic-engineering:workkit-generate-checks
+ 規約文件 : .claude/memory/convention/python-readability.md
```

指定檢查範圍與輸出目錄：

```
/agentic-engineering:workkit-generate-checks
+ 規約文件 : .claude/memory/convention/python-readability.md
+ 檢查範圍 : app/backend/src/**/*.py, app/backend/test/**/*.py
+ 輸出目錄 : .claude/checks/python-readability
```

## 定義範本

+ 本技能目錄的 `definition.md` 為定義範本，由 `workkit-init-project` 複製為 `.claude/memory/definition/checks.md`。
+ 調整範本格式時修改 `definition.md`，並與本技能的輸入格式保持一致。
