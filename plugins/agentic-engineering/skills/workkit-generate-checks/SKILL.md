---
name: "workkit-generate-checks"
description: 依據規約的檢核清單生成可執行的檢查腳本與項目對照文件；於規約生成並審閱後，要以腳本驗證規約時使用；需指定規約文件或已填寫檢查定義，規約須含 CHECKLIST，並需 Docker 驗證腳本；寫入輸出目錄，預設為 .claude/checks/<規約檔名>，以及快取目錄。
allowed-tools: Read, Write, Glob, Bash(docker run *), Bash(bash "${CLAUDE_PLUGIN_ROOT}/shell/definition.sh" *), AskUserQuestion
user-invocable: true
disable-model-invocation: true
---

## 規範

+ 降低幻覺規範 : `${CLAUDE_PLUGIN_ROOT}/rules/reduce-hallucination.md`
+ 搜尋授權範圍 : **輸出目錄**，僅用於步驟 7 列出既有的檢查腳本。

---

## 輸入

```text
$ARGUMENTS
```

+ 如果輸入不為空，在繼續操作之前，**必須** 考慮使用者輸入。
+ 路徑正規化 : 使用者輸入的路徑一律以專案根目錄為基準並正規化，後續步驟一律使用正規化後的路徑。
  - 去除前後空白，以及包住路徑的反引號或引號
  - 路徑分隔符號統一為 `/`，並去除開頭的 `./` 與結尾的 `/`
  - 若為 `${CLAUDE_PROJECT_DIR}` 內的絕對路徑 → 轉為相對於該目錄的路徑
+ CHECKS_DEFINITION_PATH : `.claude/memory/definition/checks.md`，檢查定義
+ CHECKS_DEFINITION_SHELL_PATH : `${CLAUDE_PLUGIN_ROOT}/shell/definition.sh`，記憶定義狀態腳本
+ CHECKS_INPUT : 規約文件、檢查範圍、架構記憶、輸出目錄的來源
  - 若 {{ARGUMENTS}} 中的 **規約文件** 不為空 → 為 {{ARGUMENTS}}
  - 否則 → 為 {{CHECKS_DEFINITION_PATH}} 中於步驟 0 選定的章節；以下欄位於步驟 0 選定章節後取值；讀取前執行 `bash "{{CHECKS_DEFINITION_SHELL_PATH}}" status "${CLAUDE_PROJECT_DIR}" checks` 取得定義狀態
    + 若結束代碼非 0 → 停止進程 → 列印 `⛔ 檢查定義狀態檢查失敗。`，並列出標準錯誤的內容。
    + 若狀態為 `missing` → 停止進程 → 列印 `⛔ 檢查定義不存在，請執行 workkit-init-project 建立範本，或於對話中指定規約文件。`
    + 若狀態為 `todo` → 停止進程 → 列印 `⛔ 檢查定義尚未完成。`，並依輸出的行號逐一列出所在的行號與內容。
    + 若狀態為 `residual` → 停止進程 → 列印 `⛔ 檢查定義仍有範本提示文字。`，並依輸出的行號逐一列出所在的行號與內容；提示填寫時須連同提示文字一併取代。
    + 若 {{CHECKS_DEFINITION_PATH}} 未包含任何一級標題章節 → 停止進程 → 列印 `⛔ 檢查定義未包含任何章節。`
+ CHECKS_CONVENTION_PATH : 為 {{CHECKS_INPUT}} 中的 **規約文件** 路徑，依路徑正規化處理
  - 若 {{CHECKS_CONVENTION_PATH}} 為空 → 停止進程 → 列印 `⛔ 規約文件未被指定。`
  - 若 {{CHECKS_CONVENTION_PATH}} 檔案不存在 → 停止進程 → 列印 `⛔ 規約文件不存在。`
  - CHECKS_CONVENTION_NAME : {{CHECKS_CONVENTION_PATH}} 的檔名，不含副檔名
+ CHECKS_SCOPE : 為 {{CHECKS_INPUT}} 中的 **檢查範圍**，以 `,` 分隔的路徑樣式
  - 若 {{CHECKS_SCOPE}} 為空 → 於步驟 2 推導
+ CHECKS_ARCHITECTURE_PATH : 為 {{CHECKS_INPUT}} 中的 **架構記憶** 路徑，依路徑正規化處理
  - 若 {{CHECKS_ARCHITECTURE_PATH}} 為空 → 為 `.claude/memory/infrastructure/architecture.md`
+ CHECKS_OUTPUT_DIR : 為 {{CHECKS_INPUT}} 中的 **輸出目錄** 路徑，依路徑正規化處理
  - 若 {{CHECKS_OUTPUT_DIR}} 為空 → 為 `.claude/checks/{{CHECKS_CONVENTION_NAME}}`
+ CHECKS_CLASSIFICATION_PATH : `${CLAUDE_SKILL_DIR}/references/classification.md`，分類準則
+ CHECKS_INTERFACE_PATH : `${CLAUDE_SKILL_DIR}/references/check-interface.md`，檢查腳本介面
+ CHECKS_MANIFEST_TEMPLATE_PATH : `${CLAUDE_SKILL_DIR}/templates/manifest.txt`，執行清單的參考結構
+ CHECKS_DOC_TEMPLATE_PATH : `${CLAUDE_SKILL_DIR}/templates/checks.md`，對照文件的參考結構
+ CHECKS_SHELL_DIR : `${CLAUDE_PLUGIN_ROOT}/shell`，插件腳本目錄
+ CHECKS_RUNNER_PATH : `{{CHECKS_SHELL_DIR}}/checks.sh`，插件提供的執行器
+ CHECKS_SKILL_NAME : `${CLAUDE_SKILL_DIR}` 的最後一層目錄名稱，轉為小寫，`a-z`、`0-9` 以外的字元改為 `-`，並去除首尾的 `-`
+ CHECKS_CACHE_DIR : `${CLAUDE_PROJECT_DIR}/.claude/cache/{{CHECKS_SKILL_NAME}}`，路徑分隔符號統一為 `/`
  - CHECKS_PROMPT_PATH : `{{CHECKS_CACHE_DIR}}/prompt.md`，存放本次的完整輸入 {{ARGUMENTS}}
  - CHECKS_BUILD_DIR : `{{CHECKS_CACHE_DIR}}/build`，待驗證的檢查腳本與執行清單
  - CHECKS_VERIFY_DIR : `{{CHECKS_CACHE_DIR}}/verify`，驗證樣本
+ CHECKS_RETRY_LIMIT : `3`，同一項目驗證連續失敗的上限

---

## 職責

+ 嚴格遵守以下原則生成檢查
  - 項目來源
    + 檢查僅來自 {{CHECKS_CONVENTION_PATH}} 的 CHECKLIST 項目，每個檢查腳本對應一個項目；不新增 CHECKLIST 以外的檢查。
  - 項目編號
    + 編號為 `P<原則序號>-C<項目序號>`；原則序號依規約中含 CHECKLIST 的原則標題順序，項目序號依該 CHECKLIST 的條列順序。
    + 對照文件記錄每個項目的原文，供規約重新生成後比對。
  - 分類
    + 每個項目依 {{CHECKS_CLASSIFICATION_PATH}} 歸為 **腳本檢查**、**模型檢查**、**待確認** 其中之一。
    + 腳本檢查產生檢查腳本；模型檢查與待確認不產生腳本，列於對照文件。
  - 不補參數
    + 門檻、範圍、排除項目、邊界條件須來自規約原文；規約未寫明時歸為待確認，不自行設定預設值。
  - 腳本介面與限制
    + 檢查腳本依 {{CHECKS_INTERFACE_PATH}} 撰寫，僅使用 bash 與 POSIX 工具 ( `grep`、`sed`、`awk` )；不使用專案的程式語言、linter 或任何需另行安裝的工具。
    + 檢查腳本不讀取標準輸入、不連線網路、不修改任何檔案、不執行受檢的程式碼。
  - 驗證後才輸出
    + 每個檢查腳本須以通過樣本與違反樣本驗證，驗證通過才寫入 {{CHECKS_OUTPUT_DIR}}。
  - 不註冊掛勾
    + 不修改 `.claude/settings.json` 或任何掛勾設定；執行方式記錄於對照文件。
  - 寫入範圍
    + 除 {{CHECKS_OUTPUT_DIR}} 與 {{CHECKS_CACHE_DIR}} 外，不建立或修改任何檔案；不刪除既有檔案。
+ 執行器介面 : 執行器 `{{CHECKS_RUNNER_PATH}}` 由插件提供，不由本技能產生
  - `run "<輸出目錄>" <檔案>...` : 依 `manifest.txt` 的範圍篩選檔案，執行清單中的檢查腳本，彙整違反輸出；有違反時結束代碼為 1。
  - `verify "<輸出目錄>" "<驗證目錄>"` : 對清單中的每個檢查腳本執行驗證樣本，逐項列印 `pass` 或 `fail`；通過樣本須無輸出且結束代碼為 0，違反樣本須輸出含項目編號的違反並以結束代碼 1 結束。
  - 失敗時結束代碼非 0，並於標準錯誤列印失敗原因；執行器不讀取標準輸入、不互動詢問。
+ 輸出格式
  - `{{CHECKS_OUTPUT_DIR}}/checks/<項目編號>.sh` : 檢查腳本。
  - `{{CHECKS_OUTPUT_DIR}}/manifest.txt` : 執行清單，依 {{CHECKS_MANIFEST_TEMPLATE_PATH}}。
  - `{{CHECKS_OUTPUT_DIR}}/checks.md` : 對照文件，依 {{CHECKS_DOC_TEMPLATE_PATH}}。

---

## 步驟

### 0. 選擇檢查定義 ( 僅於 {{CHECKS_INPUT}} 來自 {{CHECKS_DEFINITION_PATH}} 時執行 )

+ 讀取檢查定義 `{{CHECKS_DEFINITION_PATH}}`，列出所有一級標題章節的名稱。
  - 僅一個章節 → 採用該章節。
  - 多個章節 → 詢問使用者採用哪一個章節；章節超過 4 個時，以其他選項輸入章節名稱。
+ 選定章節中的 **規約文件**、**檢查範圍**、**架構記憶**、**輸出目錄** 作為 {{CHECKS_INPUT}}；留空的欄位依 **輸入** 的預設處理。

---

### 1. 讀取規約

+ 讀取規約文件 `{{CHECKS_CONVENTION_PATH}}`。
  - 若未包含任何 `**CHECKLIST**` 段落 → 停止進程 → 列印 `⛔ 規約文件未包含 CHECKLIST。`
+ CHECKS_ITEMS : 依原則標題與 CHECKLIST 條列擷取的項目，每項記錄項目編號、所屬原則與項目原文。
+ CHECKS_CONVENTION_VERSION : 規約的版本行；未記載時為 `未記載`。

---

### 2. 決定檢查範圍

+ 若 {{CHECKS_SCOPE}} 不為空 → 採用，依據為輸入。
+ 否則若 `{{CHECKS_ARCHITECTURE_PATH}}` 存在 → 讀取架構記憶，以目錄地圖中用途為原始碼或測試、且可寫入為 `是` 的目錄，結合子專案的程式語言推導路徑樣式，記為 {{CHECKS_SCOPE}}，依據為架構記憶。
+ 仍無法推導 → 詢問使用者受檢檔案的路徑樣式，記為 {{CHECKS_SCOPE}}，依據為使用者回覆。
+ CHECKS_SCOPE_SOURCE : {{CHECKS_SCOPE}} 的依據。

---

### 3. 分類項目

+ 讀取分類準則 `{{CHECKS_CLASSIFICATION_PATH}}`。
+ 依分類準則將 {{CHECKS_ITEMS}} 逐項分類，並寫明理由。
+ 列出分類表 ( 項目編號、項目原文、分類、理由 )，詢問使用者是否依此產生，並等待回覆。
  - 使用者以回覆調整分類 → 更新分類表後重新詢問。
  - 若使用者未明確同意 → 停止進程 → 列印 `⛔ 使用者取消執行。`
+ 若沒有任何腳本檢查項目 → 略過步驟 4、步驟 5。

---

### 4. 撰寫檢查腳本

+ 若 `{{CHECKS_CACHE_DIR}}` 目錄不存在 → 以寫入工具建立 `{{CHECKS_CACHE_DIR}}` 目錄
+ 將完整輸入 {{ARGUMENTS}} 原樣寫入 `{{CHECKS_PROMPT_PATH}}`，覆蓋原本內容。
+ 讀取檢查腳本介面 `{{CHECKS_INTERFACE_PATH}}` 與執行清單的參考結構 `{{CHECKS_MANIFEST_TEMPLATE_PATH}}`。
+ 於 `{{CHECKS_BUILD_DIR}}` 撰寫：
  - 每個腳本檢查項目的 `checks/<項目編號>.sh`，依介面第 1 至 4 節。
  - `manifest.txt`，`[scope]` 為 {{CHECKS_SCOPE}}，`[checks]` 為所有腳本檢查的項目編號。
+ 於 `{{CHECKS_VERIFY_DIR}}` 為每個腳本檢查項目撰寫一份通過樣本與一份違反樣本，依介面第 5 節。

---

### 5. 驗證

+ 以容器執行執行器的 `verify`：
```bash
docker run --rm --network none \
  -v "{{CHECKS_BUILD_DIR}}://checks:ro" \
  -v "{{CHECKS_VERIFY_DIR}}://verify:ro" \
  -v "{{CHECKS_SHELL_DIR}}://shell:ro" \
  bash:5.2 bash //shell/checks.sh verify //checks //verify
```
  - 容器內路徑以 `//` 開頭，避免 Windows 的 Git Bash 將其轉換為主機路徑；Linux 容器內 `//checks` 與 `/checks` 相同。
  - 若輸出未包含任何項目的 `pass` 或 `fail` ( 例如容器無法執行 ) → 停止進程 → 列印 `⛔ 驗證容器無法執行。`，並列出標準錯誤的內容。
+ 驗證結果為 `fail` 的項目 → 修正該項目的檢查腳本或樣本後重新驗證。
  - 同一項目連續失敗達 {{CHECKS_RETRY_LIMIT}} 次 → 列出失敗項目與輸出，詢問使用者 **改為模型檢查**、**改為待確認** 或 **停止**。
    + 改為模型檢查或待確認 → 自 `{{CHECKS_BUILD_DIR}}/manifest.txt` 移除該項目，並更新分類表。
    + 停止 → 停止進程 → 列印 `⛔ 使用者停止驗證。`
+ 所有清單中的項目皆為 `pass` 後，進入下一步驟。

---

### 6. 撰寫對照文件

+ 讀取對照文件的參考結構 `{{CHECKS_DOC_TEMPLATE_PATH}}`。
+ 依參考結構撰寫 `checks.md` 內容：來源記錄 {{CHECKS_CONVENTION_PATH}} 與 {{CHECKS_CONVENTION_VERSION}}，檢查範圍記錄 {{CHECKS_SCOPE}} 與 {{CHECKS_SCOPE_SOURCE}}，項目對照依最終分類表。

---

### 7. 輸出

+ 以 Glob 列出 `{{CHECKS_OUTPUT_DIR}}/checks/*.sh`。
  - CHECKS_UNUSED : 不在本次執行清單中的既有檢查腳本。
+ 若 `{{CHECKS_OUTPUT_DIR}}` 目錄不存在 → 以寫入工具建立 `{{CHECKS_OUTPUT_DIR}}` 目錄
+ 將驗證通過的 `checks/<項目編號>.sh`、`manifest.txt`，以及 `checks.md` 寫入 `{{CHECKS_OUTPUT_DIR}}`，覆蓋同名檔案。
  - {{CHECKS_UNUSED}} 不刪除；執行器僅執行執行清單中的腳本。

---

### 8. 總結

+ 列出腳本檢查、模型檢查、待確認的數量。
+ 逐一列出待確認項目與缺少的資訊。
+ 列出 {{CHECKS_UNUSED}}。
+ 列出執行方式 : `bash "{{CHECKS_RUNNER_PATH}}" run "{{CHECKS_OUTPUT_DIR}}" <檔案>...`。
+ 輸出 `✅ 執行完畢`
