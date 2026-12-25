## 指南生成工作流

使用 `/agentic-engineering:wf-guideline`，依據指南定義或指定的來源文件逐章生成多份指南，並可勾選複製或改寫預存指南；於專案建立或更新指南時使用。

```markdown
/agentic-engineering:wf-guideline [選填，來源文件]
```

技能使用注意事項：

+ 技能路徑需為根目錄開始的完整路徑。
+ **來源文件** 是指南生成描述檔案位置，為選填；未指定時讀取指南定義 `.claude/memory/definition/guideline.md`。依勾選與章節的填寫情況決定執行或停止：
  - 有勾選預存、範例章節未編輯：複製勾選的預存，忽略範例章節。
  - 章節填寫完成：生成章節；不論是否勾選預存，有勾選時一併複製。
  - 任一章節只填寫一部分：停止，逐項列出未填寫的行號、項目與原因。
  - 沒有勾選預存、範例章節也未編輯：停止，提示勾選或填寫。
  - 判定條件見插件說明的 [記憶定義](../../README.md#記憶定義)。
+ 此工作流僅能由使用者以指令叫用，模型不會自行觸發。
+ 執行前會列出各章節的輸出文件與動作 ( 新建或覆寫 )，經使用者確認後才開始生成。

## 來源文件格式

+ 每個章節以一級標題 `# [章節名稱]` 開始，至下一個一級標題之前為止；一個章節生成一份指南文件。
+ 章節內以二級標題區分段落，段落內容與 `/agentic-engineering:workkit-generate-guideline` 的輸入格式相同。
+ 第一個一級標題之前的內容不屬於任何章節，不予執行。

## 範例

```markdown
# Python 程式指南

## 宣告

+ 輸出文件 : `cache/guideline/python.md`
+ PROGRAM_LANGUAGE : Python

## 參考文件

+ 程式指南憲章 : `cache/constitution/coding-guideline.md`
  - 若程式指南憲章檔案不存在 -> 停止進程 -> 列印 `⛔ 程式指南憲章尚未建立。`

## 詮釋指南

+ 遵守 **程式指南憲章** 內容為條目。
+ 基於 **{{PROGRAM_LANGUAGE}} 程式語言** 增加條目內容的細節，使其符合程式語言的撰寫風格。
+ 不可出現違反 **{{PROGRAM_LANGUAGE}} 程式語言** 語法規則的原則細節。

# TypeScript 程式指南

## 宣告

+ 輸出文件 : `cache/guideline/typescript.md`
+ PROGRAM_LANGUAGE : TypeScript

## 參考文件

+ 程式指南憲章 : `cache/constitution/coding-guideline.md`
  - 若程式指南憲章檔案不存在 -> 停止進程 -> 列印 `⛔ 程式指南憲章尚未建立。`

## 詮釋指南

+ 遵守 **程式指南憲章** 內容為條目。
+ 基於 **{{PROGRAM_LANGUAGE}} 程式語言** 增加條目內容的細節，使其符合程式語言的撰寫風格。
```

+ 範例以憲章為條目來源，條目與要求由同一份憲章提供。
+ 以知識文件為條目來源時，須另行指名作為原則的憲章，寫法見 [指南生成工具](../workkit-generate-guideline/README.md) 的知識文件範例。

## 定義範本

+ 本技能目錄的 `definition.md` 為定義範本，由 `workkit-init-project` 複製為 `.claude/memory/definition/guideline.md`。
+ 調整範本格式時修改 `definition.md`，並與本技能的輸入格式保持一致。

## 預存指南

插件於 `memory/` 提供預存指南 ( 清單見插件 `memory/catalog.md` )，有兩種用法：

+ **原樣複製** : 於來源文件第一個一級標題之前的 `+ 預存指南 :` 區塊勾選項目，工作流連同其依賴的憲章與知識複製至 `.claude/memory/`；已存在的檔案略過。
+ **以預存為基礎改寫** : 於章節的宣告加入 `+ 基礎 : 預存 <代號>`，並於詮釋指南描述要修正的細節；工作流將預存指南加入參考文件並指名為條目來源，依詮釋修正細節，並於治理段落記錄基礎與版本。基礎依賴的憲章與知識一併複製至專案記憶。

```markdown
+ 預存指南 : ( 勾選需要的項目 )
  - [ ] Python 語言範式指南（標準） ( python-programming-paradigms-standard )

# Python 3.12 程式指南

## 宣告

+ 輸出文件 : `.claude/memory/guideline/python.md`
+ 基礎 : 預存 python-programming-paradigms-standard
+ PROGRAM_LANGUAGE : Python 3.12

## 詮釋指南

+ 依據 **{{PROGRAM_LANGUAGE}}** 修正語法與標準函式庫的細節，例如字串列舉使用 `enum.StrEnum`。
```

+ 只使用預存指南時，可刪除所有章節，僅保留勾選區塊。
+ 預存的複製由插件腳本 `shell/memory.sh` 處理，執行前列於執行計畫，經確認後才執行。
