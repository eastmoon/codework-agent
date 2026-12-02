## 預存生成工作流

本專案維護代理工程插件預存用的本地技能，不隨插件發佈；僅於本 repo 工作時可用。

使用 `/wf-preset-agentic-engineering-memory`，依據來源文件逐章生成代理工程插件的預存憲章或指南，並重新彙整預存目錄；於本 repo 新增或更新預存時使用。

```markdown
/wf-preset-agentic-engineering-memory
+ 種類 : [憲章 / 指南]
+ 來源文件 : [來源文件路徑]
```

技能使用注意事項：

+ 此工作流僅能由使用者以指令叫用，模型不會自行觸發。
+ 來源文件沿用 `wf-constitution`、`wf-guideline` 的章節格式；輸出文件須為 `plugins/agentic-engineering/memory/<種類>/<代號>.md`，檔名即為預存代號，位於其他位置時停止執行。
+ 指南以預存憲章為依據時，參考文件指向 `plugins/agentic-engineering/memory/constitution/<代號>.md`；生成後由腳本於指南一級標題後寫入 `+ 依據 :` 行。
+ 執行前列出各章節的代號、輸出與動作，經確認後才生成；覆寫既有預存時須遞增文獻版本。
+ 生成後以 `.claude/scripts/preset.sh validate` 檢查格式，通過後依技能目錄的 `catalog-prompt.md` 彙整 `memory/catalog.md`。
+ 手動編輯預存而變更名稱或依據時，可單獨以 `catalog-prompt.md` 的內容作為提示詞重新彙整目錄。
+ 生成技能取自已安裝的 `agentic-engineering` 插件，生成前確認插件已更新至本 repo 的版本。
+ 完成後審閱內容，並遞增插件 `plugin.json` 的版本後再提交。

## 格式檢查掛勾

本專案 `.claude/settings.json` 設定 PostToolUse 掛勾：以 Write 或 Edit 寫入預存目錄的憲章或指南時，執行 `.claude/scripts/preset.sh hook` 檢查一級標題、版本行與 `+ 依據 :` 所列憲章；未通過時回饋問題給代理人修正。待辦標記不由掛勾檢查，須於審閱時人工補齊。

## 範例

```markdown
# Python 程式指南

## 宣告

+ 輸出文件 : `plugins/agentic-engineering/memory/guideline/python.md`
+ PROGRAM_LANGUAGE : Python

## 參考文件

+ 單一職責原則憲章 : `plugins/agentic-engineering/memory/constitution/single-responsibility.md`

## 詮釋指南

+ 遵守 **單一職責原則憲章** 內容為條目。
+ 基於 **{{PROGRAM_LANGUAGE}} 程式語言** 增加條目內容的細節，使其符合程式語言的撰寫風格。
```
