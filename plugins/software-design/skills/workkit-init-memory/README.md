## 記憶初始化

使用 `/software-design:workkit-init-memory`，詢問專案採用的需求撰寫方法與架構風格，並叫用 `/agentic-engineering:workkit-select-preset` 取得對應的指南與其依據的憲章、知識；於專案開始撰寫需求與規格文件前，或變更採用的做法時使用。

```markdown
/software-design:workkit-init-memory
+ 指南 : [選填，選項名稱或識別，以 , 分隔]
```

技能使用注意事項：

+ 此技能僅能由使用者以指令叫用，模型不會自行觸發。
+ 須先執行 `/agentic-engineering:workkit-init-project` 建立記憶定義；定義不存在時停止，並列出可直接複製的初始化指令。
+ **指南** 為選填；為空時依 [`references/options.md`](references/options.md) 逐項詢問，指定時略過詢問。可填選項名稱，或任一預存指南的識別 `guideline/<代號>`。
+ 不詢問資料模型、介面風格與契約標準：是否需要、採用哪一種，由 `/software-design:speckit-architecture` 依需求提案，並於架構定稿後列出所需的指南與規約。已決定的做法，例如公司規定的資料庫或介面風格，請寫於該技能的 **架構描述**，不需先收錄指南。
+ 指南依據的憲章與知識自動帶入，不需指定。
+ 選擇的內容於確認後複製至 `.claude/memory/`，並於 `.claude/memory/definition/` 勾選。
+ 重新執行可加入其他做法；本技能不移除已收錄的文獻。
+ 插件更新後，以 `/agentic-engineering:workkit-select-preset` 更新已收錄的預存，不需重新詢問。

## 範例

逐項詢問：

```
/software-design:workkit-init-memory
```

直接指定：

```
/software-design:workkit-init-memory
+ 指南 : User Story / BDD, 模組化單體
```
