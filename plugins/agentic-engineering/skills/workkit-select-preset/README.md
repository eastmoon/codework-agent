## 選用預存

使用 `/agentic-engineering:workkit-select-preset`，將選用的預存連同其依據複製至專案的 `.claude/memory/`，並於記憶定義勾選；更新插件後，不指定預存再次執行，即更新已收錄的預存。

```markdown
/agentic-engineering:workkit-select-preset
+ 預存 : [選填，識別、代號或名稱，以 , 分隔]
+ 模式 : [選填，只補缺少]
```

技能使用注意事項：

+ 須先以 `workkit-init-project` 建立記憶定義；定義不存在時停止。
+ **預存** 為選填：
  - 指定時：收錄指定的預存與其依據，並一併更新已收錄的預存。
  - 為空且已有收錄紀錄時：僅更新已收錄的預存。
  - 為空且沒有收錄紀錄時：列出可用的指南供選擇。
+ **模式** 為選填；指定 `只補缺少` 時，只新增指定的預存與其依據中專案沒有的檔案，不更新已收錄的預存，也不變更專案已有的檔案。此模式須指定 **預存**，適合其他技能於執行中補收錄文獻。
+ 代號於不同種類可重複；重複時以識別 `<種類>/<代號>` 指定，例如 `constitution/layout`。可用的預存見 [`memory/catalog.md`](../../memory/catalog.md)。
+ 執行前列出各文獻的動作與版本，經確認後才寫入。
+ 可由其他插件的技能叫用，例如 `software-design` 的 `workkit-init-memory`；叫用時以識別指定預存。

## 與工作流的分工

| 需求 | 使用 |
|---|---|
| 原樣使用預存，或更新已收錄的預存 | 本技能 |
| 以預存為基礎改寫，或生成自訂文獻 | `wf-constitution`、`wf-knowledge`、`wf-guideline`、`wf-convention` |

+ 工作流複製的預存同樣寫入收錄紀錄，由本技能更新；以預存為基礎改寫的文獻不列入。
+ 記憶定義勾選的項目包含依據的憲章與知識，使定義與專案記憶一致；舊專案的定義缺少新增的預存時，自動補上該項目。
+ 僅由收錄紀錄帶入的預存只更新檔案，不變更定義的勾選。

## 更新方式

腳本以收錄紀錄 `.claude/memory/preset.tsv` 判斷專案是否修改過文獻：

| 專案檔案 | 預存 | 處理 |
|---|---|---|
| 不存在 | — | 複製 |
| 與預存一致 | — | 略過 |
| 未修改 | 有新內容 | 更新 |
| 已修改 | 沒有變更 | 保留 |
| 已修改 | 有新內容 | 詢問保留或覆寫，預設保留 |
| 沒有收錄紀錄且內容不同 | — | 詢問保留或覆寫，預設保留 |
| 收錄的版本較新 | 較舊 | 保留，提醒更新插件 |

+ 選擇保留後，預存再次變更前不再詢問。
+ 收錄紀錄應隨 `.claude/memory/` 納入版本控制；遺失時，與預存不同的檔案會視為已修改並詢問。
+ 取消選用時，自行刪除檔案、取消定義的勾選，並移除收錄紀錄中對應的行；僅刪除檔案時，下次執行會重新複製。

## 範例

收錄兩份指南：

```
/agentic-engineering:workkit-select-preset
+ 預存 : guideline/restful-api-design, guideline/python-programming-paradigms-standard
```

只補上缺少的規約，不更新其他文獻：

```
/agentic-engineering:workkit-select-preset
+ 預存 : convention/specification-requirements-agile-bdd
+ 模式 : 只補缺少
```

更新插件後，更新已收錄的預存：

```
/agentic-engineering:workkit-select-preset
```
