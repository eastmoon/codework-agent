## 預存收錄工作流

本專案維護代理工程插件預存用的本地技能，不隨插件發佈；僅於本 repo 工作時可用。

使用 `/wf-preset-agentic-engineering-memory`，將已以技能生成並審閱的憲章、知識、指南與規約收錄至代理工程插件的預存記憶，並重新彙整預存目錄；於本 repo 新增或更新預存時使用。

```markdown
/wf-preset-agentic-engineering-memory
+ 收錄文獻 : [檔案或目錄路徑，可列出多個]
```

技能使用注意事項：

+ 此工作流僅能由使用者以指令叫用，模型不會自行觸發。
+ 本技能只收錄，不生成；預存內容先在本 repo 以 `wf-constitution`、`wf-knowledge`、`wf-guideline`、`wf-convention` 或對應的生成技能產出並審閱，再收錄。
+ 收錄文獻可為檔案或目錄：
  - `constitution`、`knowledge`、`guideline`、`convention` 目錄：收錄其中的 `.md`。
  - 其他目錄 ( 如 `.claude/memory` )：收錄其下這四個子目錄的 `.md`；`definition/`、`infrastructure/` 等目錄不收錄。
+ 種類取自文獻所在的目錄名稱，代號為檔名；代號於同一種類內唯一，識別 `<種類>/<代號>` 對應預存路徑 `plugins/agentic-engineering/memory/<識別>.md`。
+ 預存已存在時依版本處理：

| 來源與預存的版本 | 動作 |
|---|---|
| 預存不存在 | 新增 |
| 來源較新 | 覆寫 |
| 相同且內容一致 | 略過 |
| 相同但內容不同 | 停止，須遞增來源文獻的版本 |
| 來源較舊 | 停止 |

+ 指南與規約的依賴取自一級標題後的 `+ 依據 :` 行 ( 指南與規約生成技能寫入 )，所列名稱須對應到預存或本次收錄的文獻：指南對應憲章或知識，規約對應指南、憲章或知識；依據的文獻可一同收錄，腳本依憲章、知識、指南、規約的順序處理。
  - 未記錄依據的指南或規約於計畫中標示「未記錄」，收錄後不帶入依賴；可先以目前版本的生成技能重新生成，或收錄後以 `preset.sh annotate` 補寫再重新彙整目錄。
+ 領域不寫入文獻，取自生成預存所用的描述 `docs/constitution/*-domain.md`、`docs/knowledge/*-domain.md`：描述檔第一個一級標題之前的 `+ 領域 : <名稱>` 為該檔所有章節的領域 ( 工作流不執行一級標題之前的內容 )，依章節 `+ 輸出文件 :` 的上層目錄與檔名對應至識別；預存目錄的領域欄據此填寫，`workkit-init-project` 產生的定義範本依領域分組列出預存。
  - 未對應的文獻於計畫中標示「未對應」；彙整目錄時沿用既有的領域，新增的預存列為未分類 ( 如範例 `single-responsibility` 不來自描述，沿用目錄中的領域 )。
+ 文獻含待辦標記 `TODO(…)`、缺少一級標題或版本行時停止，須先補齊；版本行接受範本的 `**Version**` 與繁體中文寫法 `**版本**`。
+ 執行前列出各文獻的識別、版本、動作與依賴，經確認後才收錄。
+ 收錄後以 `.claude/scripts/preset.sh validate` 檢查格式，通過後依技能目錄的 `catalog-prompt.md` 彙整 `memory/catalog.md`。
+ 手動編輯預存而變更名稱或依據時，可單獨以 `catalog-prompt.md` 的內容作為提示詞重新彙整目錄。
+ 完成後審閱預存目錄新增列的說明，並遞增插件 `plugin.json` 的版本後再提交。

## 維護腳本

`.claude/scripts/preset.sh` 提供收錄與檢查，技能依序叫用 `plan`、`import`、`validate`：

| 動作 | 用途 |
|---|---|
| `plan <檔案或目錄>...` | 分析收錄文獻，列出動作、識別、名稱、來源、版本、依賴與領域；有問題時逐行列出並以結束代碼 1 結束 |
| `import <檔案或目錄>...` | 重新分析後複製新增與覆寫的文獻；任一問題即不複製 |
| `validate [--hook] <檔案>...` | 檢查預存文獻的路徑、代號、一級標題、版本行、指南與規約的依據，以及待辦標記 |
| `annotate <指南或規約檔案> <名稱>...` | 於預存指南或預存規約一級標題後寫入或取代 `+ 依據 :` 行 |
| `domains` | 列出領域參考源的識別與領域；描述檔有章節卻缺少領域、領域名稱不可用或同一識別對應到不同領域時停止 |
| `hook` | PostToolUse 掛勾入口 |

## 格式檢查掛勾

本專案 `.claude/settings.json` 設定 PostToolUse 掛勾：以 Write 或 Edit 寫入預存目錄的憲章、指南、規約或知識時，執行 `.claude/scripts/preset.sh hook` 檢查一級標題、版本行，以及指南與規約 `+ 依據 :` 所列的文獻；未通過時回饋問題給代理人修正。待辦標記不由掛勾檢查，須於審閱時人工補齊。收錄以腳本複製，不經掛勾，由技能的檢查步驟執行 `validate`。

## 範例

收錄專案記憶中全部的憲章與知識：

```markdown
/wf-preset-agentic-engineering-memory
+ 收錄文獻 : .claude/memory
```

只收錄指定的知識與指南：

```markdown
/wf-preset-agentic-engineering-memory
+ 收錄文獻 :
  - .claude/memory/knowledge/design-pattern-application.md
  - .claude/memory/guideline/python.md
```
