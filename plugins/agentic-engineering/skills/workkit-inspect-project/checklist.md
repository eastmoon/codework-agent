# 專案建置檢核清單

+ 本清單為插件腳本 `shell/inspect.sh` 的判定規格，判定由腳本執行；修改檢核時須同步修改腳本。
+ 編號為 `C<分類>.<序號>`；新增分組時附加新的分類，既有分類與編號保持不變，例如日後加入文獻依賴時為 `C4`。
+ 每個階段皆如實判定；不執行哪些階段由使用者決定，檢核不提供略過。
+ 專案目錄為 `${CLAUDE_PROJECT_DIR}`，以下路徑皆相對於專案目錄。

## C1. 專案初始化

+ C1.1 建置清單的每個項目執行 `init-project.sh <代號> check` 的結果必須為 `exists`。
  - 位置為未通過的項目代號與狀態。
+ C1.2 `README.md` 與 `AGENTS.md` 必須不含專案簡介的待辦標記 `TODO(PROJECT_SUMMARY)`。
  - 位置為含待辦標記的檔案路徑與行號。
  - 兩個檔案皆不存在時為不適用，由 C1.1 判定；只有一個存在時，僅檢核存在的檔案。
  - 本項不作為後續階段的前置，未通過時不影響其他階段的建議動作。

## C2. 記憶定義

+ C2.1 架構定義 `.claude/memory/definition/architecture.md` 的狀態必須為 `filled`。
+ C2.2 憲章定義 `.claude/memory/definition/constitution.md` 的狀態必須為 `filled`。
+ C2.3 指南定義 `.claude/memory/definition/guideline.md` 的狀態必須為 `filled`。
+ C2.4 規約定義 `.claude/memory/definition/convention.md` 的狀態必須為 `filled`。
+ C2.5 檢查定義 `.claude/memory/definition/checks.md` 的狀態必須為 `filled`。
+ C2.6 知識定義 `.claude/memory/definition/knowledge.md` 的狀態必須為 `filled`；知識文件為選用，不使用時刪除範例章節即為 `filled`。
+ C2.2、C2.3、C2.4、C2.6 的狀態為 `sample` 時亦為通過：已勾選預存或有填寫完成的章節，其餘未編輯的範例章節予以忽略。
+ 狀態為 `empty` 時未通過：沒有勾選預存，範例章節也未編輯。
+ 狀態取自 `definition.sh status`；位置為定義路徑與行號。

## C3. 階段產出

+ C3.1 架構記憶檔案必須存在；路徑取自 `AGENTS.md` 的 `+ 架構記憶 :` 行，該行不存在或仍為待辦標記時為 `.claude/memory/infrastructure/architecture.md`；本項不使用定義。
+ C3.2 憲章定義中各章節的 **輸出文件**，以及勾選預存經 `memory.sh resolve` 解析的目標路徑，必須皆存在。
+ C3.3 指南定義中各章節的 **輸出文件**，以及勾選預存經 `memory.sh resolve` 解析的目標路徑，必須皆存在。
+ C3.4 規約定義中各章節的 **輸出文件**，以及勾選預存經 `memory.sh resolve` 解析的目標路徑，必須皆存在。
+ C3.5 檢查定義中各章節的輸出目錄 ( 未填寫時為 `.claude/checks/<規約檔名>` ) 必須皆含 `manifest.txt`。
+ C3.6 知識定義中各章節的 **輸出文件**，以及勾選預存經 `memory.sh resolve` 解析的目標路徑，必須皆存在；定義已填寫且未包含任何章節或勾選的預存時視為不使用知識文件，判定為通過。
+ 取得產出路徑的方式 :
  - **章節** 為定義中的一級標題章節；**輸出文件** 取自章節 `## 宣告` 的 `+ 輸出文件 :`，去除包住路徑的反引號。
  - 勾選預存為定義第一個一級標題之前的預存勾選區塊中，標示 `[x]` 或 `[X]` 的項目；代號取自項目末尾的括號內，加上定義的種類前綴 ( `constitution/`、`knowledge/`、`guideline/`、`convention/` ) 為識別交給 `memory.sh resolve`；目標路徑為其輸出的第 4 欄。
  - 規約檔名為章節 **規約文件** 路徑的檔名，不含副檔名；輸出目錄取自章節的 `+ 輸出目錄 :`。
+ 定義的狀態為 `sample` 時，不計入其列出的範例章節。
+ 定義未填寫時 ( C3.2 至 C3.6 ) : 列出下表的檔案名稱，有任一檔案即為通過，說明為「定義未記錄，依記憶目錄判定」；否則為未通過，說明為「定義未填寫，無法取得產出路徑」。

| 項目 | 列出的檔案 |
|---|---|
| C3.2 | `.claude/memory/constitution/*.md` |
| C3.3 | `.claude/memory/guideline/*.md` |
| C3.4 | `.claude/memory/convention/*.md` |
| C3.5 | `.claude/checks/*/manifest.txt` |
| C3.6 | `.claude/memory/knowledge/*.md` |
