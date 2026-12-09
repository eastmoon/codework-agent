## 預存生成工作流

本專案維護代理工程插件預存用的本地技能，不隨插件發佈；僅於本 repo 工作時可用。

使用 `/wf-preset-agentic-engineering-memory`，依據來源文件逐章生成代理工程插件的預存憲章、指南或知識，並重新彙整預存目錄；於本 repo 新增或更新預存時使用。

```markdown
/wf-preset-agentic-engineering-memory
+ 種類 : [憲章 / 指南 / 知識]
+ 來源文件 : [來源文件路徑]
```

技能使用注意事項：

+ 此工作流僅能由使用者以指令叫用，模型不會自行觸發。
+ 來源文件沿用 `wf-constitution`、`wf-guideline`、`wf-knowledge` 的章節格式；輸出文件須為 `plugins/agentic-engineering/memory/<種類>/<代號>.md`，種類目錄為 `constitution`、`guideline` 或 `knowledge`，檔名即為預存代號，位於其他位置時停止執行。
+ 預存指南的參考文件只能是預存憲章或預存知識，指向 `plugins/agentic-engineering/memory/constitution/<代號>.md` 或 `plugins/agentic-engineering/memory/knowledge/<代號>.md`；指向其他位置時停止執行。
+ 指南生成技能於一級標題後寫入 `+ 依據 :` 行，列出被指名的憲章與知識；後處理再以腳本依參考文件校正此行，憲章在前、知識在後，名稱有差異時於總結列出。
+ 預存知識須先生成，才能作為預存指南的依據；一次執行只處理一種種類。
+ 知識章節可逐字列出來源文件 ( 如原則字典 ) 供知識生成技能讀取；來源文件不是預存，不列為依據。
+ 知識描述中無法改寫為描述的要求不寫入預存知識，於總結列出，須另以種類 `憲章` 寫入預存憲章。
+ 執行前列出各章節的代號、輸出與動作，經確認後才生成；覆寫既有預存時須遞增文獻版本。
+ 生成後以 `.claude/scripts/preset.sh validate` 檢查格式，通過後依技能目錄的 `catalog-prompt.md` 彙整 `memory/catalog.md`。
+ 手動編輯預存而變更名稱或依據時，可單獨以 `catalog-prompt.md` 的內容作為提示詞重新彙整目錄。
+ 生成技能取自已安裝的 `agentic-engineering` 插件，生成前確認插件已更新至本 repo 的版本。
+ 完成後審閱內容，並遞增插件 `plugin.json` 的版本後再提交。

## 格式檢查掛勾

本專案 `.claude/settings.json` 設定 PostToolUse 掛勾：以 Write 或 Edit 寫入預存目錄的憲章、指南或知識時，執行 `.claude/scripts/preset.sh hook` 檢查一級標題、版本行與指南 `+ 依據 :` 所列憲章或知識；未通過時回饋問題給代理人修正。待辦標記不由掛勾檢查，須於審閱時人工補齊。

## 範例

預存知識，以種類 `知識` 執行：

```markdown
# 程式設計範式知識

## 宣告

+ 輸出文件 : `plugins/agentic-engineering/memory/knowledge/programming-paradigms.md`

## 知識

+ 收錄範圍 : 依據 **命令式、物件導向、函數式、響應式** 程式設計範式展開為條目，詮釋各範式的定義、核心機制與適用範圍。
+ 子條目 : 物件導向展開為封裝、繼承、多型；函數式展開為純函數、不可變資料、高階函數。
```

預存指南，以種類 `指南` 執行：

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

以預存知識為條目來源的預存指南，參考文件同時指名預存知識與作為原則的預存憲章；生成後的 `+ 依據 :` 行為 `單一職責原則憲章, 程式設計範式知識`：

```markdown
# Python 範式指南

## 宣告

+ 輸出文件 : `plugins/agentic-engineering/memory/guideline/python-paradigm.md`
+ PROGRAM_LANGUAGE : Python

## 參考文件

+ 程式設計範式知識 : `plugins/agentic-engineering/memory/knowledge/programming-paradigms.md`
+ 單一職責原則憲章 : `plugins/agentic-engineering/memory/constitution/single-responsibility.md`

## 詮釋指南

+ 以 **程式設計範式知識** 內容為條目。
+ 依據 **單一職責原則憲章** 撰寫各條目的要求與範例；**單一職責原則憲章** 不作為條目。
+ 基於 **{{PROGRAM_LANGUAGE}} 程式語言** 增加條目內容的細節，使其符合程式語言的撰寫風格。
```
