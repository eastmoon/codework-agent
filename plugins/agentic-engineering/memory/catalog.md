# 預存記憶目錄

本目錄記錄代理工程插件提供的預存憲章、指南與知識，供三層文獻工作流依定義勾選複製至專案記憶，或作為改寫的基礎；預存知識作為預存指南的依賴一併複製。

+ 代號 : 小寫英數與 `-`，於同一種類內唯一；不同種類可使用相同代號。
+ 種類 : `constitution`、`guideline` 或 `knowledge`；複製至專案的 `.claude/memory/<種類>/`。
+ 識別 : `<種類>/<代號>`，即檔案路徑去除 `.md`；依賴欄與預存記憶腳本 `shell/memory.sh` 以識別指稱預存。
+ 檔案 : 相對於插件 `memory/` 目錄的路徑。
+ 依賴 : 以 `,` 分隔的識別；無依賴時為 `—`。取自預存指南一級標題後的 `+ 依據 : <名稱>, ...`，對應為名稱相同的預存憲章或預存知識；複製或改寫時，依賴的預存一併複製。
+ 版本 : 不記錄於本目錄，以預存文獻治理段落的 `**Version**` 為準。
+ 新增或更新預存時，於本 repo 以本地技能 `wf-preset-agentic-engineering-memory` 收錄已生成的文獻並重新彙整本目錄，使用方式見插件說明的 **收錄預存**。

| 代號 | 種類 | 名稱 | 檔案 | 依賴 | 說明 |
|---|---|---|---|---|---|
| `single-responsibility` | constitution | 單一職責原則憲章 | `constitution/single-responsibility.md` | — | 範例；職責界定、變更理由與拆分時機 |
| `python` | guideline | Python 程式指南 | `guideline/python.md` | `constitution/single-responsibility` | 範例；以單一職責原則展開的 Python 函式、類別與模組撰寫指南 |
