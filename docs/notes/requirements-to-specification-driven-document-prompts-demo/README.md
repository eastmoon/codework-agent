# 需求拆分為規格驅動文件提示詞 : 範例

本目錄提供四個專案的粗略規劃，作為 `speckit-sdd-prompt` 與後續技能的執行案例。設計概念見[需求拆分為規格驅動文件提示詞](../requirements-to-specification-driven-document-prompts.md)。

+ **規劃** : 各專案的 `plan/` 為範本，隨 repo 提供。
+ **執行結果** : 各專案的 `result/` 不隨 repo 提供，已列入 `.gitignore`。結果會因技能的版本、模型與使用者的回答而不同，請於本機執行後自行驗證。

---

## 01　範例

四份規劃刻意採用不同的陳述方式，用於檢查分類規則是否只適用於某一種寫法。

| 目錄 | 類型 | 規模 | 陳述方式 |
|---|---|---|---|
| [remote-login-cli](remote-login-cli/plan/README.md) | 本機服務，以命令列組成遠端登入指令並執行 | 小 | 單一文件，口語的筆記；沒有編號與狀態，例如「先抓 10 秒，之後再看」 |
| [account-portal](account-portal/plan/README.md) | 網路應用程式，提供登入與帳號管理 | 中小 | 四份文件，以表格與條列為主；寫明不一致時以哪一份為準；以第一期、第二期排程 |
| [host-monitor](host-monitor/plan/README.md) | 本機應用程式，顯示 CPU、RAM、HDD 的即時狀態 | 大 | 十一份文件；以 P0～P2 與「必須、應該、可以」表示強度；後來的決定寫於會議紀錄 |
| [repository-audit](repository-audit/plan/README.md) | 命令列批次，稽核程式碼託管平台的專案庫 | 大 | 兩份長文件；需求、假設、決定皆有編號與狀態 |

`repository-audit` 取自實際的規劃，名稱、網址與版本皆已替換，並移除執行紀錄與變更紀錄；其餘三份為虛構。

### 目錄結構

`result/` 於本機執行後產生，內容由不同的技能依序寫入：

```
<專案>/
  plan/                       原規劃，隨 repo 提供
  result/                     執行結果，只存在於本機
    notes/sdd-prompt/         名詞、規格、架構提示詞與對照表
    glossary.md               名詞字典
    NNN/                      單次變更的 spec.md 與 questions.md
    spec-overview.md          現行需求
    arch/                     架構總覽、子系統的架構與待確認清單
    adr/                      決策紀錄
```

| 順序 | 產出 | 技能 |
|---|---|---|
| 1 | `notes/sdd-prompt/` | `speckit-sdd-prompt` |
| 2 | `glossary.md` | `speckit-glossary` |
| 3 | `NNN/` | `speckit-spec` 產生草稿，`speckit-spec-clarify` 定稿 |
| 4 | `spec-overview.md` | `speckit-spec-clarify` |
| 5 | `arch/`、`adr/` | `speckit-architecture` 產生草稿，`speckit-architecture-clarify` 定稿 |

---

## 02　於本機執行

以 `remote-login-cli` 為例，於 repo 的根目錄執行：

```
/software-design:speckit-sdd-prompt
+ 說明文件 : docs/notes/requirements-to-specification-driven-document-prompts-demo/remote-login-cli/plan/README.md
+ 文件目錄 : docs/notes/requirements-to-specification-driven-document-prompts-demo/remote-login-cli/result
```

+ 說明文件不接受目錄；其他專案須逐一列出 `plan/` 內的檔案，以 `,` 分隔。
+ 執行後會列印名詞與規格技能的完整指令，依序執行；規格全部定稿後，複製 `architecture-prompt.md` 的全文執行架構技能。`speckit-spec` 與 `speckit-architecture` 需要專案已收錄對應的指南，沒有時先執行 `workkit-init-memory`。
+ 本機已有 `result/` 時，視為填補既有的提示詞；要從頭驗證時，先移除該專案的 `result/`，並另外保留其中的 `decisions.md`。
+ 原文尚未決定的項目，使用技能說明的[產出推薦決策](../../../plugins/software-design/skills/speckit-sdd-prompt/README.md#產出推薦決策)整理與確認；原規劃填該專案的 `plan/`，文件目錄填上列的路徑。
+ 要一次完成名詞、規格與架構文件時，使用技能說明的[自動執行後續技能](../../../plugins/software-design/skills/speckit-sdd-prompt/README.md#自動執行後續技能)；文件目錄填上列的路徑，插件目錄填 `plugins/software-design`。建議先以變更次數最少的 `remote-login-cli` 執行。

### 驗證的重點

+ 每次變更是否為一組可閉環運行的邏輯，沒有拆得過細。
+ 原規劃的待確認、假設與矛盾，是否於草稿仍維持未決定。
+ 已決定的命令與存放位置，是否於架構草稿直接採用。
+ 適用於多次變更的規則，是否於後續的規格引用，而不是重新詢問。

---

## 03　執行紀錄

下列為一次執行的紀錄，用於說明規則修正的原因，不是標準答案。該次以修正前的分類規則執行；以目前的 `speckit-sdd-prompt` 執行時，變更的切分與提示詞的內容會不同。

### 執行方式與限制

+ 分類與後續技能由不同的執行者進行，後者沒有讀取原規劃，因此產出只能來自提示詞。
+ `speckit-spec-clarify` 需要使用者回答，由模擬的答覆代替。部分執行者於名詞階段即讀取答覆，草稿是否沒有使用該內容，只能依其自述。
+ `remote-login-cli` 執行全部的變更；其餘三個專案各選三次變更定稿，另選一次內容很少的變更只產生草稿。
+ 架構只產生草稿，沒有執行 `speckit-architecture-clarify`；提案尚未經確認。

### 結果

| 專案 | 規格提示詞 | 定稿的變更 | 只有草稿的變更 | 對照表的列數 | 架構的提案 | 決策紀錄 |
|---|---|---|---|---|---|---|
| remote-login-cli | 4 | 001～004 | 無 | 74 | 7 | 7 |
| account-portal | 13 | 001～003 | 009 | 120 | 11 | 13 |
| host-monitor | 12 | 001、006、007 | 010 | 186 | 9 | 11 |
| repository-audit | 8 | 001～003 | 004 | 529 | 9 | 7 |

提示詞足以讓四個專案走到架構草稿，過程沒有技能因提示詞而停止；提示詞的「待確認」與「假設」於草稿階段皆沒有直接寫為已決定的規則。

### 跨專案的發現

對應的規則見[筆記](../requirements-to-specification-driven-document-prompts.md)的 03 與 04。

| 發現 | 出現的專案 | 實例 |
|---|---|---|
| 適用於多次變更的規則、目標與資料來源，只寫入其中一份提示詞 | 四個 | `account-portal` 的規劃寫明寄信失敗時由管理員重寄，提示詞只寫於 001；003 重新詢問，定稿為由使用者再次要求 |
| 名詞同時列為已定義與尚無定義，或原文已說明而仍列為沒有意義 | 四個 | `remote-login-cli` 的 ssh 未收錄於名詞字典，架構無法定稿 |
| 使用者可設定或觀察的數值，歸為架構 | 三個 | `repository-audit` 的逾時範圍只寫於架構提示詞，003 列為必答的問題 |
| 變更拆得過細 | 兩個 | `account-portal` 的 009 只有一個項目，草稿有 17 個待填欄位 |
| 已決定的檔案位置與命令沒有進入任何提示詞 | 一個有錯誤的結果 | `remote-login-cli` 的規劃指定 `~/.config/hop/hosts.yml`，架構提案為 `.hop/hosts.yaml` |
| 寫明不一致時以哪一份為準，處理的方式不同 | 兩個 | `repository-audit` 採用指定的文件；`account-portal` 仍列為矛盾 |
| 暫定的語氣，判定的狀態不同 | 兩個 | 「先抓 10 秒，之後再看」為待確認；「先這樣，如果還是太吵再調」為已決定 |

沒有被分類標示、而由後續技能發現的衝突，例如 `host-monitor` 於每天第一次啟動時清除資料，但又須連續執行 30 天，皆成為待確認的問題，不需由分類處理。
