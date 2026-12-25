## 軟體設計插件

本插件提供撰寫需求與規格文件的技能，並引導專案選用需求、系統架構、契約與資料模型的指南。

本插件依賴 `agentic-engineering`：安裝本插件時自動一併安裝並啟用；`agentic-engineering` 缺少或停用時，本插件不會載入。

### 技能一覽

+ **記憶初始化** : [`workkit-init-memory`](skills/workkit-init-memory/README.md)，詢問專案採用的做法，取得對應的指南與其依據的憲章、知識。

### 使用順序

1. `/agentic-engineering:workkit-init-project` : 建立專案架構與記憶定義。
2. `/software-design:workkit-init-memory` : 選擇採用的做法，複製所需的文獻並勾選記憶定義。
3. 插件更新後，以 `/agentic-engineering:workkit-select-preset` 更新已收錄的文獻。

### 記憶

+ **不自帶記憶** : 憲章、知識與指南由 `agentic-engineering` 的預存提供；本插件僅於技能的 [`references/options.md`](skills/workkit-init-memory/references/options.md) 記錄選項對應的識別。
+ **專案記憶優先** : 技能參考專案的 `.claude/memory/`，不讀取插件內的預存；專案缺少所需的指南時停止，並提示執行 `/software-design:workkit-init-memory`。
+ **讀取順序** : 優先讀取指南；指南未涵蓋或條目需要仲裁時，才讀取其依據的憲章與知識。
