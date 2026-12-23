## 產生規約提示詞預案

使用 `/wf-create-convention-prompt`，依據指導文件的規約描述範本產生規約提示詞預案，並標示所屬指南的領域；於新增框架、模組等情境的規約預案，或更新既有的規約預案時使用。

```markdown
/wf-create-convention-prompt
+ 指導文件 : [指導文件路徑]
+ 規約類型 : [指導文件中的規約類型，未提供時詢問]
+ 情境 : [框架與版本、模組類型等，未提供時詢問]
+ 所屬指南 : [作為範本基礎的指南路徑，未提供時詢問]
+ 輸出文件 : [規約提示詞預案的存放路徑]
+ 標記內容 : [描述範本中其他待辦標記的內容，選填]
  - [代號] : [內容]
```

技能使用注意事項：

+ 檔案路徑以專案根目錄開始的相對路徑表示，例如 `docs/convention/python-framework-fastapi.md`；`./` 開頭、`\` 分隔或專案內的絕對路徑，會自動正規化成同一格式。
+ 此技能僅能由使用者以指令叫用，模型不會自行觸發。
+ **指導文件**、**輸出文件** 為必要資訊不可為空；其他欄位未提供時，執行中會詢問。
+ **輸出文件** 是交給 `wf-convention` 的描述；生成後的規約存放於 `.claude/memory/convention/`，檔名與輸出文件相同。
+ **規約類型** 的名稱須與指導文件相同，例如 `程式設計指導` 的模組規約、框架規約、規模規約；測試框架與 Linter 屬於框架規約。
+ **情境** 包含第三方依賴時，不限規約類型，皆會查證版本與資安公告；未指定版本時採用最新穩定版。有版本差異或資安風險時，會列出可用的版本並詢問採用哪一個。
+ **所屬指南** 須已生成。領域取自指南預案 `docs/guideline/*.md` 中 `+ 領域 :` 的內容，寫於輸出文件的第一個一級標題之前。
+ **標記內容** 填寫描述範本中其他待辦標記的內容，例如規模規約的 `THRESHOLD`、`METRIC`。
+ 一次產生一份規約的描述；輸出文件已存在時，只新增或更新該規約的章節。
+ 產出內容依以下原則：
  - 忠於範本：只取代待辦標記，不增刪或改寫範本的規則。
  - 不自行補寫：範本不足或與憲章不一致時，列出並詢問。
  - 事實須查證：第三方依賴的版本、機制與資安公告由官方來源查證，並於檔案開頭的註解寫明核對的日期與版本。
  - 先確認再寫入：同意執行計畫之前，不寫入預案。
+ 查證第三方依賴時會連線至網路。
+ 快取目錄 `.claude/cache/wf-create-convention-prompt/`：`prompt.md` 原樣保存本次呼叫技能的完整輸入，每次執行覆寫。
+ 輸出格式：Markdown，完成後依指導文件的「組合檢查」逐項確認。
+ 此技能只產生預案；確認後由使用者執行 `/agentic-engineering:wf-convention <輸出文件>` 生成規約。
+ 產生指南預案時，改用 `/wf-create-guideline-prompt`；建立或修訂指導文件時，改用 `/wf-semantic-document-of-extended-design`。

## 範例

### 框架規約

```
/wf-create-convention-prompt
+ 指導文件 : `docs/guidance/program-design.md`
+ 規約類型 : 框架規約
+ 情境 : FastAPI
+ 所屬指南 : `.claude/memory/guideline/python-programming-paradigms-standard.md`
+ 輸出文件 : `docs/convention/python-framework-fastapi.md`
```

### 只提供必要資訊

規約類型、情境與所屬指南於執行中詢問。

```
/wf-create-convention-prompt
+ 指導文件 : `docs/guidance/program-design.md`
+ 輸出文件 : `docs/convention/python-framework-click.md`
```

### 規模規約

```
/wf-create-convention-prompt
+ 指導文件 : `docs/guidance/program-design.md`
+ 規約類型 : 規模規約
+ 情境 : 單一函式
+ 所屬指南 : `.claude/memory/guideline/python-programming-paradigms-standard.md`
+ 輸出文件 : `docs/convention/python-scale-function.md`
+ 標記內容 :
  - THRESHOLD : 邏輯行數小於等於 20 行時不因規模要求拆分，21 至 50 行時依職責判斷，大於 50 行時拆分；參數過多為 4 個以上，不計入 self 與 cls
  - METRIC : 邏輯行數為函式定義行至本體最後一行，排除空行、註解行與文件字串，巢狀函式計入外層函式
```
