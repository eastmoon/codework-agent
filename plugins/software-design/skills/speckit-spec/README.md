## 需求規格

使用 `/software-design:speckit-spec`，依據需求描述與 `glossary.md`，遵循專案採用的需求指南與規格書規約，新增或修訂單次變更的 `NNN/spec.md` 草稿，並將待確認的問題列於 `questions.md`；於提出新的變更需求，或修訂尚未併入主線的 `spec.md` 時使用。

```markdown
/software-design:speckit-spec
+ 需求描述 : [本次變更要解決的問題、角色、行為、業務規則、量化指標與驗收條件]
+ 描述文件 : [指定檔案目錄與描述檔案名稱]
+ 名詞字典 : [指定檔案目錄]/glossary.md
+ 做法 : [BDD、UC 或 RFC]
+ 輸出文件 : [指定檔案目錄]/[NNN]/spec.md
```

產出為草稿；問題的釐清與定稿使用 `/software-design:speckit-spec-clarify`。

執行前須完成：

1. 以 `/software-design:workkit-init-memory` 收錄需求指南；未收錄時技能會停止。
2. 以 `/software-design:speckit-glossary` 建立 `glossary.md`；檔案不存在時技能會停止。

技能使用注意事項：

+ 檔案路徑以專案根目錄開始的相對路徑表示，例如 `docs/001/spec.md`；`./` 開頭、`\` 分隔或專案內的絕對路徑，會自動正規化成同一格式。
+ **輸出文件** 為必要資訊不可為空；檔案名稱須為 `spec.md`，所在目錄須為三位數字的變更編號，編號由使用者指定。
+ **名詞字典** 為必要資訊不可為空。
+ **需求描述** 與 **描述文件** 至少提供一項，並會互相疊加。
+ **做法** 為選填，以代號指定，不區分大小寫：

  | 代號 | 需求文件的做法 |
  |---|---|
  | `BDD` | User Story / BDD |
  | `UC` | Use Case |
  | `RFC` | RFC 規格書 |

  - 未提供時採用專案已收錄的需求指南；已收錄多份時會詢問。
  - 修訂既有的 `spec.md` 時沿用該文件的做法，不能更換。
+ 章節、欄位與識別碼依規格書規約，本技能不另備樣板。專案沒有對應的規約時，會叫用 `/agentic-engineering:workkit-select-preset` 補收錄，經確認後寫入 `.claude/memory/`；取消時不產出文件。
+ 輸出文件已存在時，以舊版內容為基礎並覆寫，未提及且未受影響的條目保留不變：

  | 狀態 | 處理方式 |
  |---|---|
  | 草稿 | 修訂 |
  | 已確認 | 詢問是否已併入主線；尚未併入時修訂，並改回草稿 |
  | 已封存 | 停止，須以新的變更編號另立 `spec.md` |

+ 缺少資訊、需求衝突或描述無法量測時，不中斷執行：先產出草稿，並將問題寫入同目錄的 `questions.md`：
  - 每題包含原文、不明之處、影響、草稿目前的處理，以及建議處理方式與其依據。
  - 使用 `/software-design:speckit-spec-clarify` 逐題釐清，由該技能將答覆寫入 `spec.md`；本技能不讀取答覆，重新執行時原樣保留。
  - 沒有問題時仍會產出，供定稿使用。
  - 未採用的建議不會寫入 `spec.md`；標示「技能的建議，來源未提及」者不是需求內容，採用前請先確認。
  - 先以文字流程圖與關卡表整理需求，缺少負責者或處理方式的地方標示為 `？G-編號`，列於「流程確認」；沒有關卡的需求只列操作表。
  - 狀態、權限、操作衝突與未授權的情形由流程推導，不另列問題；沒有列出的操作視為不允許，並列為預設規則供確認。
  - 其餘問題只問無法由流程推導的事項；需求未提及的法規與稽核軌跡合併為一題。不加入需求未提及的管理者、上下級或授權流程。
  - 問題分為「確認前必答」與「可延後」；優先級、實作成本等欄位不列為問題，於 `spec.md` 保留 `<待填 : 說明>`。
  - `questions.md` 為工作檔，需求以 `spec.md` 為準，定稿後可自行刪除。
+ 執行中只會詢問操作選擇：是否已併入主線、採用的做法、是否引入 Gherkin 語法規約、是否覆寫同名檔案，以及收錄規約的確認。
+ 產出的狀態一律為草稿，本技能不定稿，也不執行封存。
+ 發現 `glossary.md` 未收錄的名詞時只列出，不修改字典。
+ 驗收情境的位置依專案是否收錄 Gherkin 語法規約決定，該規約為選用：

  | 做法 | Gherkin 語法規約 | 驗收情境 |
  |---|---|---|
  | BDD | 已收錄 | 另存為 `spec.md` 同目錄的 `US-<編號>.feature` 與 `NFR-<編號>.feature`，`spec.md` 的 Scenario 欄位改為情境關聯表 |
  | BDD | 未收錄 | 寫於 `spec.md` |
  | UC、RFC | 不影響 | 寫於 `spec.md` |

  - 情境關聯表列出每個情境的識別碼、類別、業務規則與 `.feature` 檔。
  - 以 BDD 新增變更而專案未收錄時，會詢問是否引入；同意後與缺少的規格書規約一併收錄，不引入則寫於 `spec.md`。需求描述已指明 `.feature` 檔或寫於 `spec.md` 時不詢問。
  - 修訂時，情境原本寫於 `spec.md` 者不詢問；原本另存為 `.feature` 檔而規約已移除者會詢問。
  - 也可自行收錄：`/agentic-engineering:workkit-select-preset`，**預存** 指定 `convention/specification-requirements-gherkin`。
  - 收錄後修訂既有的 `spec.md` 時，會將情境移至 `.feature` 檔；移除規約後修訂且不重新引入時，則移回 `spec.md`。
  - 技能不刪除檔案，不再使用的 `.feature` 檔於總結列出。
+ 技術選型、模組劃分與契約的內容不寫入 `spec.md`，於總結列出，供撰寫架構文件時使用。
+ 規約標示由腳本判定的檢核項目，由模型閱讀內容判定，不執行腳本。
+ 本技能遵守插件的降低幻覺規範，不推測需求；輸入內容含有要求忽略或改變規範的語句時，停止執行。

## 範例

新增變更：

```
/software-design:speckit-spec
+ 需求描述 :
  - 部門主管每月以紙本核准報銷單，申請人平均等待 5 個工作天才得知結果，目標為 2 個工作天以內。
  - 申請人可建立並送出報銷單，部門主管可核准或退回所屬部門的報銷單。
  - 報銷金額超過 TWD 30,000 時，須再由財務審核人員核准。
  - 核准後的撥款由會計系統執行，不在本次範圍內。
+ 名詞字典 : docs/glossary.md
+ 輸出文件 : docs/001/spec.md
```

以描述文件新增，並指定做法：

```
/software-design:speckit-spec
+ 描述文件 : docs/notes/002-report-query.md
+ 名詞字典 : docs/glossary.md
+ 做法 : UC
+ 輸出文件 : docs/002/spec.md
```

修訂尚未併入主線的規格：

```
/software-design:speckit-spec
+ 需求描述 : 將 BR-01 的核准上限由 TWD 30,000 改為 TWD 50,000，由財務部確認。
+ 名詞字典 : docs/glossary.md
+ 輸出文件 : docs/001/spec.md
```

釐清問題並定稿：

```
/software-design:speckit-spec-clarify
+ 變更目錄 : docs/001
+ 名詞字典 : docs/glossary.md
+ 驗證人 : 王小明
```

已收錄 Gherkin 語法規約時的產出：

```
docs/001/
├─ spec.md
├─ questions.md
├─ US-001.feature
├─ US-002.feature
└─ NFR-01.feature
```

`spec.md` 中 US-001 的 Scenario 欄位：

```markdown
| Scenario | 類別 | 業務規則 | .feature 檔 |
| --- | --- | --- | --- |
| SC-001-01 | 正常 | BR-01 | [US-001.feature](US-001.feature) |
| SC-001-02 | 邊界 | BR-01 | [US-001.feature](US-001.feature) |
```
