# 建置階段清單

本文件為 `wf-init` 判定建置階段狀態時參考的階段清單；新增階段時修改本文件，不修改 SKILL.md。

---

## 1. 階段清單

| 順序 | 階段 | 叫用指令 | 定義 | 前置 | 完成判定 |
|---|---|---|---|---|---|
| 1 | 專案初始化 | `/agentic-engineering:workkit-init-project` | — | — | 建置清單的所有項目為 `exists` |
| 2 | 架構記憶 | `/agentic-engineering:workkit-generate-architecture` | `architecture` | 1 | 架構記憶檔案存在；路徑取自 `AGENTS.md` 的 `+ 架構記憶 :` 行，該行不存在或仍為待辦標記時為 `.claude/memory/infrastructure/architecture.md`；不使用定義 |
| 3 | 憲章 | `/agentic-engineering:wf-constitution` | `constitution` | 2 | 定義中各章節的 **輸出文件**，以及勾選預存經 `memory.sh resolve` 解析的目標路徑皆存在 |
| 4 | 指南 | `/agentic-engineering:wf-guideline` | `guideline` | 3 | 同憲章 |
| 5 | 規約 | `/agentic-engineering:wf-convention` | `convention` | 4 | 定義中各章節的 **輸出文件** 皆存在 |
| 6 | 規約檢查 | `/agentic-engineering:workkit-generate-checks` | `checks` | 5 | 定義中各章節的輸出目錄 ( 未填寫時為 `.claude/checks/<規約檔名>` ) 皆含 `manifest.txt` |

+ **階段** 欄的名稱即 **略過階段** 可用的名稱。
+ **定義** 欄為 `definition.sh` 的定義名稱，定義檔案為 `.claude/memory/definition/<定義名稱>.md`；`—` 表示該階段沒有定義。
+ **前置** 欄為須為已完成、已完成 ( 定義未記錄 ) 或略過的階段順序。
+ 完成判定中的 **章節** 為定義中的一級標題章節：
  - **輸出文件** 取自章節 `## 宣告` 的 `+ 輸出文件 :`，去除包住路徑的反引號。
  - 勾選預存為定義第一個一級標題之前的預存勾選區塊中，標示 `[x]` 或 `[X]` 的項目；代號取自項目末尾的括號內。
  - 目標路徑為 `memory.sh resolve` 輸出的第 4 欄，包含依賴的預存。
  - 規約檢查的 **規約檔名** 為章節 **規約文件** 路徑的檔名，不含副檔名；輸出目錄取自章節的 `+ 輸出目錄 :`。

---

## 2. 定義未記錄的判定

定義未填寫時，依下表列出檔案名稱；有任一檔案即為 **已完成 ( 定義未記錄 )**，表示產出可能以對話輸入生成。

| 階段 | 列出的檔案 |
|---|---|
| 憲章 | `.claude/memory/constitution/*.md` |
| 指南 | `.claude/memory/guideline/*.md` |
| 規約 | `.claude/memory/convention/*.md` |
| 規約檢查 | `.claude/checks/*/manifest.txt` |

+ 專案初始化與架構記憶不適用本節；架構記憶的完成判定不使用定義，依第 1 節處理。

---

## 3. 叫用指令

+ 叫用指令不帶參數，由各階段的技能讀取定義。
+ 架構記憶的定義未填寫時，該階段仍可執行；註明可於叫用時於對話中提供專案類型與架構描述，例如：

```markdown
/agentic-engineering:workkit-generate-architecture
+ 專案類型 : 後端
+ 架構描述 : Python 3.12 與 FastAPI
```

+ 重新導覽 : `/agentic-engineering:wf-init`
