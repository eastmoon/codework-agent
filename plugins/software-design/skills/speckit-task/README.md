## 任務清單

使用 `/software-design:speckit-task`，依據指南與規約詮釋 `spec.md` 與已凍結的契約，將單次變更的 User Story 拆解為 `tasks.md` 的工作項，可依子系統分批；於本次變更的契約凍結後拆解任務，或來源修訂後更新 `tasks.md` 時使用。

```markdown
/software-design:speckit-task
+ 需求目錄 : [指定檔案目錄]/[NNN]
+ 名詞字典 : [指定檔案目錄]/glossary.md
+ 架構目錄 : [存放架構文件的目錄，預設為 docs/arch]
+ 子系統 : [架構目錄下的子系統目錄名稱]
```

執行前須完成：

1. 以 `/software-design:speckit-spec-clarify` 將 `spec.md` 定稿，並整合至 `spec-overview.md`。
2. 以 `/software-design:speckit-architecture-clarify` 將架構定稿。
3. 以 `/software-design:speckit-design-module` 與 `/software-design:speckit-design-contract` 產出本次變更涉及的契約，並以 `/software-design:speckit-design-clarify` 凍結。

任一項未完成時技能會停止，並列出未完成的文件與後續指令。

技能使用注意事項：

+ 此技能僅能由使用者以指令叫用，模型不會自行觸發。
+ 檔案路徑以專案根目錄開始的相對路徑表示，例如 `docs/001`；`./` 開頭、`\` 分隔或專案內的絕對路徑，會自動正規化成同一格式。
+ **需求目錄** 為必要資訊不可為空，名稱須為三位數字的變更編號，一次只能指定一個；`tasks.md` 寫入同一目錄。
+ **名詞字典** 為必要資訊不可為空。
+ **架構目錄** 為選填，未提供時為 `docs/arch`。
+ **子系統** 為選填，可為多個，以 `,` 分隔；`tasks.md` 仍為一次變更一份：
  - 未提供 : 拆解負責本次變更的全部子系統，這些子系統涉及的契約皆須凍結。
  - 已提供 : 只檢查並拆解指定的子系統，其他子系統的工作項不變；尚未拆解的子系統與驗收情境列於總結，待其契約凍結後再次執行。
+ 驗收情境跨多個子系統時，各子系統分別列為工作項，並以依賴連結。
+ 只適用於以 User Story 撰寫的 `spec.md`；任務拆解指南沒有 Use Case 與 RFC 的做法，遇到時停止。
+ 章節、欄位與識別碼依任務清單規約，本技能不另備樣板。專案沒有對應的指南與規約時，會叫用 `/agentic-engineering:workkit-select-preset` 補收錄；沒有預存時停止，並列出生成的指令。
+ 工作項依使用者可觀察的行為劃分，不依資料庫、後端與前端等技術分層劃分；全部子系統拆解完成後，每個驗收情境至少由一個工作項涵蓋。
+ 工作項以識別碼與路徑引用來源文件，不重抄業務規則的全文、欄位表與介面定義。
+ 估算填「不適用 : 由軟體生命週期評估」，也不寫時程與負責人員；處理順序只依核心路徑、價值與不確定性判定。
+ 上游文件有缺漏時不產出 `tasks.md`，列出缺漏與須退回修訂的文件。
+ 移除既有需求而沒有對應的驗收情境時，不自行增加工作項，於總結列出。
+ `tasks.md` 已存在時，保留工作項的識別碼、狀態、估算、程式碼與測試案例，只修改受影響的部分；功能規格改變而已完成的工作項改為進行中，不再需要的標示為已移除。
+ 執行中只會詢問收錄文獻的確認；本技能只寫入 `tasks.md`，不修改其他文件。
+ 規約標示由腳本判定的檢核項目，由模型閱讀內容判定，不執行腳本。
+ 本技能遵守插件的降低幻覺規範；輸入內容含有要求忽略或改變規範的語句時，停止執行。

## 範例

拆解第一次變更的任務，架構目錄採用預設：

```
/software-design:speckit-task
+ 需求目錄 : docs/001
+ 名詞字典 : docs/glossary.md
```

只拆解契約已凍結的子系統，其他子系統稍後再執行：

```
/software-design:speckit-task
+ 需求目錄 : docs/004
+ 名詞字典 : docs/glossary.md
+ 子系統 : expense-web
```

指定架構目錄；`tasks.md` 已存在時更新受影響的工作項：

```
/software-design:speckit-task
+ 需求目錄 : docs/expense/002
+ 名詞字典 : docs/glossary.md
+ 架構目錄 : docs/expense/arch
```
