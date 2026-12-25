## 憲章生成工作流

使用 `/agentic-engineering:wf-constitution`，依據憲章定義或指定的來源文件逐章生成多份憲章，並可勾選複製或改寫預存憲章；於專案建立或更新憲章時使用。

```markdown
/agentic-engineering:wf-constitution [選填，來源文件]
```

技能使用注意事項：

+ 技能路徑需為根目錄開始的完整路徑。
+ **來源文件** 是憲章生成描述檔案位置，為選填；未指定時讀取憲章定義 `.claude/memory/definition/constitution.md`。依勾選與章節的填寫情況決定執行或停止：
  - 有勾選預存、範例章節未編輯：複製勾選的預存，忽略範例章節。
  - 章節填寫完成：生成章節；不論是否勾選預存，有勾選時一併複製。
  - 任一章節只填寫一部分：停止，逐項列出未填寫的行號、項目與原因。
  - 沒有勾選預存、範例章節也未編輯：停止，提示勾選或填寫。
  - 判定條件見插件說明的 [記憶定義](../../README.md#記憶定義)。
+ 此工作流僅能由使用者以指令叫用，模型不會自行觸發。
+ 執行前會列出各章節的輸出文件與動作 ( 新建或覆寫 )，經使用者確認後才開始生成。

## 來源文件格式

+ 每個章節以一級標題 `# [章節名稱]` 開始，至下一個一級標題之前為止；一個章節生成一份憲章文件。
+ 章節內以二級標題區分段落，段落內容與 `/agentic-engineering:workkit-generate-constitution` 的輸入格式相同。
+ 第一個一級標題之前的 `+ 預存憲章 :` 為預存勾選區塊，見 [預存憲章](#預存憲章)；其餘內容不屬於任何章節，不予執行。

## 範例

```markdown
# 軟體設計憲章

## 宣告

+ 輸出文件 : `cache/constitution/software-design.md`

## 原則

+ 核心原則 : 依據 **SOLID** 原則的條目展開為子章節，並詳細詮釋各條目內容。
+ 原則取捨 : 依據前述詮釋的內容，請解釋原則間衝突的取捨規範。

# 程式指南憲章

## 宣告

+ 輸出文件 : `cache/constitution/coding-guideline.md`

## 原則

+ 核心原則 : 依據 **Clean Code** 的命名、函式與註解規範展開為子章節，並詳細詮釋各條目內容。
```

## 定義範本

+ 本技能目錄的 `definition.md` 為定義範本，由 `workkit-init-project` 複製為 `.claude/memory/definition/constitution.md`。
+ 調整範本格式時修改 `definition.md`，並與本技能的輸入格式保持一致。

## 預存憲章

插件於 `memory/` 提供預存憲章 ( 清單見插件 `memory/catalog.md` )，有兩種用法：

+ **原樣複製** : 於來源文件第一個一級標題之前的 `+ 預存憲章 :` 區塊勾選項目，工作流連同其依賴複製至 `.claude/memory/constitution/`；已存在的檔案略過。
+ **以預存為基礎改寫** : 於章節的宣告加入 `+ 基礎 : 預存 <代號>`，並於原則描述要修正或補充的細節；工作流先將預存複製為該章節的輸出文件，再由憲章生成技能以其為舊版基礎改寫，並於治理段落記錄基礎與版本。

```markdown
+ 預存憲章 : ( 勾選需要的項目 )
  - 軟體分析領域
    - [ ] 問題空間與系統思維原理憲章 ( problem-space-and-systems-thinking )
  - 軟體設計領域
    - [x] 模組、元件與物件導向設計原理憲章 ( module-component-and-object-oriented-design )
    - [ ] 系統架構與巨觀結構原理憲章 ( system-architecture-and-macro-structure )

# 專案模組與元件設計憲章

## 宣告

+ 輸出文件 : `.claude/memory/constitution/project-module-and-component-design.md`
+ 基礎 : 預存 module-component-and-object-oriented-design

## 原則

+ 核心原則 : 補充前端元件的職責界定方式。
```

+ 勾選區塊由 `workkit-init-project` 依插件 `memory/catalog.md` 的領域欄分組產生；領域行 ( 如 `- 軟體設計領域` ) 不是項目，依職務涉及的領域勾選其下所需的項目。未標示領域的預存列於「未分類」之下；所有預存皆未標示領域時不分組。
+ 只使用預存憲章時，可刪除所有章節，僅保留勾選區塊。
+ 預存的複製與改寫基礎由插件腳本 `shell/memory.sh` 處理，執行前列於執行計畫，經確認後才執行。
