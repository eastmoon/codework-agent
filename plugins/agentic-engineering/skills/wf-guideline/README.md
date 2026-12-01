## 指南生成工作流

使用 `/agentic-engineering:wf-guideline` 技能，將指定文件內容逐一生成指南文件。

```markdown
/agentic-engineering:wf-guideline [選填，來源文件]
```

技能使用注意事項：

+ 技能路徑需為根目錄開始的完整路徑。
+ **來源文件** 是指南生成描述檔案位置，為選填；未指定時讀取指南定義 `.claude/memory/definition/guideline.md`，定義不存在或仍含待辦標記時停止並列出未填寫的位置。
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

## 定義範本

+ 本技能目錄的 `definition.md` 為定義範本，由 `workkit-init-project` 複製為 `.claude/memory/definition/guideline.md`。
+ 調整範本格式時修改 `definition.md`，並與本技能的輸入格式保持一致。
