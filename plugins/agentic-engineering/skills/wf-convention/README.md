## 規約生成工作流

使用 `/agentic-engineering:wf-convention`，依據規約定義或指定的來源文件逐章生成多份規約；於專案建立或更新規約時使用。

```markdown
/agentic-engineering:wf-convention [選填，來源文件]
```

技能使用注意事項：

+ 技能路徑需為根目錄開始的完整路徑。
+ **來源文件** 是規約生成描述檔案位置，為選填；未指定時讀取規約定義 `.claude/memory/definition/convention.md`，定義不存在、仍含待辦標記，或殘留範本提示文字 ( 只刪除 `TODO(<代號>): ` 前綴 ) 時停止並列出未填寫的位置。
+ 此工作流僅能由使用者以指令叫用，模型不會自行觸發。
+ 執行前會列出各章節的輸出文件與動作 ( 新建或覆寫 )，經使用者確認後才開始生成。

## 來源文件格式

+ 每個章節以一級標題 `# [章節名稱]` 開始，至下一個一級標題之前為止；一個章節生成一份規約文件。
+ 章節內以二級標題區分段落，段落內容與 `/agentic-engineering:workkit-generate-convention` 的輸入格式相同。
+ 第一個一級標題之前的內容不屬於任何章節，不予執行。

## 範例

```markdown
# Python 程式碼可讀性規約

## 宣告

+ 輸出文件 : `cache/convention/python-readability.md`

## 參考文件

+ Python 程式指南 : `cache/guideline/python.md`
  - 若 Python 程式指南檔案不存在 -> 停止進程 -> 列印 `⛔ Python 程式指南尚未建立。`

## 詮釋規約

+ 基於 **Python 程式指南**，調整指南使用時機，以避免短程式過度碎片化。
  - 若程式邏輯小於等於 50 行，僅依循重複程式碼拆分
  - 若程式邏輯大於 100 行，遵守所有拆分規則
  - 程式邏輯行數以單一函式為計算範圍
  - 程式邏輯行數計算應排除空行與註解行

# Python 模組規約

## 宣告

+ 輸出文件 : `cache/convention/python-module.md`

## 參考文件

+ Python 程式指南 : `cache/guideline/python.md`
  - 若 Python 程式指南檔案不存在 -> 停止進程 -> 列印 `⛔ Python 程式指南尚未建立。`

## 詮釋規約

+ 基於 **Python 程式指南**，逐項詮釋模組的檔案結構、匯入順序與公開介面規約。
```

## 定義範本

+ 本技能目錄的 `definition.md` 為定義範本，由 `workkit-init-project` 複製為 `.claude/memory/definition/convention.md`。
+ 調整範本格式時修改 `definition.md`，並與本技能的輸入格式保持一致。
