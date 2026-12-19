# 建置清單

本文件為 `workkit-init-project` 執行時讀取的建置清單，定義各建置項目的參數、腳本、狀態判定與建置內容。

---

## 1. 項目格式

| 欄位 | 說明 |
|---|---|
| 代號 | 小寫英數與 `-`，清單內唯一 |
| 名稱 | 項目的中文名稱 |
| 參數 | 建置前詢問使用者的資訊與預設值；無須詢問時為 `無` |
| 腳本 | 腳本指令；腳本須位於 `{{INIT_SHELL_DIR}}`，依 SKILL.md 的 **腳本介面** 呼叫 |
| 狀態判定 | `exists`、`partial`、`missing` 的判定條件 |
| 建置內容 | 腳本建立或補齊的目錄與檔案 |
| 已存在處理 | 狀態為 `exists` 時的處理：`略過` 或 `詢問` ( 提供 **保留**、**覆寫** 選項 ) |

+ 新增項目時，於第 2 節加列，並於插件 `shell/` 目錄撰寫對應腳本。
+ 同名參數於各項目共用同一個值，於技能執行中只取得一次；例如 `readme` 與 `agents` 共用 `--summary`。
+ 項目依第 2 節的順序執行。

---

## 2. 內附清單

| 代號 | 名稱 | 參數 | 腳本 | 狀態判定 | 建置內容 | 已存在處理 |
|---|---|---|---|---|---|---|
| `gitattributes` | Git 屬性 | 無 | `bash "{{INIT_SHELL_DIR}}/init-project.sh" gitattributes` | 檔案存在 → `exists`；否則 `missing` | 專案根目錄 `.gitattributes`，最低限度為 `* text=auto eol=lf`、`*.bat text eol=crlf`、`*.sh text eol=lf` | 略過 |
| `gitignore` | Git 忽略規則 | 無 | `bash "{{INIT_SHELL_DIR}}/init-project.sh" gitignore` | 檔案存在 → `exists`；否則 `missing` | 專案根目錄 `.gitignore`，含作業系統產生檔 ( 如 `.DS_Store`、`Thumbs.db` ) 與編輯器設定 ( 如 `.idea/` ) 的規則 | 略過 |
| `cache` | 快取目錄忽略 | 無 | `bash "{{INIT_SHELL_DIR}}/init-project.sh" cache` | `.gitignore` 含 `cache/` 與 `.claude/cache/` 規則 → `exists`；含其中之一 → `partial`；皆無或 `.gitignore` 不存在 → `missing` | 於 `.gitignore` 附加缺少的 `cache/`、`.claude/cache/` 規則；`.gitignore` 不存在時建立 | 略過 |
| `readme` | 專案說明 | `--name` 專案名稱 ( 預設為專案目錄名稱 )、`--summary` 專案簡介 ( 預設為待辦標記 ) | `bash "{{INIT_SHELL_DIR}}/init-project.sh" readme` | 檔案存在 → `exists`；否則 `missing` | 專案根目錄 `README.md`，最低限度為專案名稱標題與專案簡介段落 | 略過 |
| `memory` | 專案記憶目錄 | 無 | `bash "{{INIT_SHELL_DIR}}/init-project.sh" memory` | 目錄與 5 個子目錄皆存在 → `exists`；部分存在 → `partial`；`.claude/memory/` 不存在 → `missing` | `.claude/memory/` 及 `infrastructure/`、`knowledge/`、`constitution/`、`guideline/`、`convention/` 子目錄，各含 `.gitkeep` | 略過 |
| `definition` | 記憶定義範本 | 無 | `bash "{{INIT_SHELL_DIR}}/init-project.sh" definition` | 6 份範本皆存在 → `exists`；部分存在 → `partial`；皆不存在 → `missing` | `.claude/memory/definition/` 及 `architecture.md`、`constitution.md`、`knowledge.md`、`guideline.md`、`convention.md`、`checks.md`；自插件內各技能目錄的 `definition.md` 複製並更名，憲章、知識、指南與規約定義的預存勾選清單依插件 `memory/catalog.md` 產生並依領域分組，待填寫處為待辦標記 | 略過 |
| `agents` | 代理人說明 | `--summary` 專案簡介 ( 預設為待辦標記 ) | `bash "{{INIT_SHELL_DIR}}/init-project.sh" agents` | 檔案存在 → `exists`；否則 `missing` | 專案根目錄 `AGENTS.md`，含專案簡介 ( 參數值，未提供時為待辦標記 )、專案架構 ( 架構記憶位置的待辦標記，生成架構記憶後更新 )、記憶位置與覆寫順序章節 | 詢問 |
| `claude` | Claude 入口 | 無 | `bash "{{INIT_SHELL_DIR}}/init-project.sh" claude` | 檔案含 `@AGENTS.md` → `exists`；檔案存在但不含 → `partial`；檔案不存在 → `missing` | 專案根目錄 `CLAUDE.md`，含 `@AGENTS.md` 引用；`partial` 時於檔尾附加引用 | 略過 |
