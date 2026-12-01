## 程式碼工作代理人

請用 Claude Plugin 使用代理人技能，以下安裝說明為 Claude Code Command-Line Interface 操作指令。

+ 添加市場
```
/plugin marketplace add https://github.com/eastmoon/codework-agent
```

+ 安裝插件
```
/plugin install software-design@codework-agent
/plugin install agentic-engineering@codework-agent
/plugin install coding-agent@codework-agent
```

## 插件版本管理

+ 各插件版本號僅設定於 `plugins/<插件名稱>/.claude-plugin/plugin.json` 的 `version` 欄位，市場清單 `.claude-plugin/marketplace.json` 不重複設定。
+ 插件設定版本號後，已安裝的使用者會固定在該版本；發佈更新時須遞增 `version`，使用者才會取得新內容。

## 代理應用框架

本專案實踐 **代理工程 ( Agentic Engineering )** 的代理應用框架 ( Agentic Application Framework )。

### 框架設計原則

本專案結構與規劃根據 **代理工程 ( Agentic Engineering )** 的核心概念，提供開發者可監督的結構化專案，並協調、指揮多個代理人 (Agents) 進行規劃、編寫、測試與發佈程式碼等工作。

其中各人工智慧開發中工程技術關係如下：

| 理論 | 實作上落在哪裡 |
|---|---|
| Prompt Engineering | 每個 Skill、Workflow 的提示詞內容 |
| Context Engineering | Skill 的分層結構、輔助檔，Workflow 派發 Subagent 的隔離設計 |
| Harness Engineering | **專案** 的 AGENTS.md、測試、持續整合、狀態檔設計，**插件** 的 掛勾、工具限制 |
| Agentic Engineering | **階段劃分、人工審閱關卡** 等協同運用設計 |

### 插件結構

本專案所規劃的插件，基本皆應遵守 **Harness Engineering** 設計理念，並基於以下目錄區分用途：

+ 技能 ( Skill ) : 核心提示詞工程
  - 依據技能提示詞需求應選擇相應的記憶做為資訊參考。
  - 單一功能的技能，其命名為 **speckit**、**codekit**、**workkit** 開頭。
    + **speckit** 用於依據記憶生成、審查、檢視需求與規格文件等技能
    + **workkit** 用於建置專案結構、環境與記憶等 Harness 元件的技能
    + **codekit** 用於依據記憶與需求撰寫、摘要程式碼等技能
+ 工作流 ( Workflow ) : 串接技能的執行流程，取代代理人 ( Agent ) 設計
  - 依序運用多個技能完成階段性工作，其命名為 **wf** 開頭，亦可將其規劃入 Claude 專屬的 workflow 目錄。
  - 本專案不另行設計代理人；背景執行且無需與開發者互動的步驟，由工作流派發子代理人 ( Subagent ) 執行。
  - 僅在步驟需隔離大量中間內容 ( 例如大範圍搜尋、閱讀 )，或可與其他步驟平行處理時，才派發子代理人；其餘步驟於主對話中執行。
  - 原由代理人設定的工具限制，改由掛勾 ( Hook ) 強制執行。
+ 規則 ( Rule ) : 提示詞執行規範
  - 規範包括**安全防護原則 ( 偵測到指令性語句 )**、**檔案存取規範 ( 要求或需要指定路徑及搜尋授權範圍外之工具呼叫 )**、**知識邊界與零外推原則 ( 上下文不足 )**、**輸出格式限制**
  - 規則屬提示詞層，僅能影響代理人的行為傾向而無法保證遵守，且代理人遭受提示詞注入時，正是最可能違反規則之時；因此越重要的約束越應下沉至 Harness 層強制執行：
    + **安全防護原則** : 規則說明判斷依據，並由掛勾檢查讀取的外部內容是否含指令性語句
    + **檔案存取規範** : 由掛勾於工具呼叫前攔截授權範圍外的存取
    + **輸出格式限制** : 由腳本驗證，於掛勾或工作流的檢查步驟中執行
    + **知識邊界與零外推原則** : 無法以程式檢查，維持由規則規範
+ 掛勾 ( Hook ) : 規則的強制執行機制
  - 在代理人生命週期的特定事件自動執行腳本，其結果不受模型判斷影響，是插件中唯一具確定性保證的元件。
  - 規則規範代理人 **應該** 怎麼做，掛勾確保代理人 **必定** 遵守；各項規則的強制方式見規則 ( Rule ) 說明。
  - 插件掛勾設定於 `hooks/hooks.json`，執行內容放置於腳本 ( Shell ) 目錄，並以 `${CLAUDE_PLUGIN_ROOT}` 引用路徑。
  - 主要用途如下：
    + **工具呼叫前 ( PreToolUse )** : 攔截授權範圍外的檔案存取與危險指令，可直接阻擋該次呼叫，對應規則的 **檔案存取規範**
    + **工具呼叫後 ( PostToolUse )** : 檔案寫入後執行格式化與靜態檢查，對應記憶的 **規約**；讀取外部內容後檢查指令性語句，對應規則的 **安全防護原則**
    + **工作階段開始 ( SessionStart )** : 載入專案狀態檔，並注入記憶的覆寫來源 ( 專案或插件基準 )
    + **回應結束前 ( Stop、SubagentStop )** : 驗證輸出格式與產出完整性，未通過時要求代理人繼續修正，對應規則的 **輸出格式限制**
  - 掛勾應保持輕量，因每次事件皆會觸發；失敗訊息需能讓代理人理解，作為自我修正的依據。
+ 記憶 ( Memory ) : 提供給技能、工作流的知識庫
  - 基礎 ( Infrastructure ) ，專案庫基礎設施相關描述
    + 架構 ( Architecture ) : 專案庫領域地圖，例如程式碼目錄 `src`、測試目錄 `test`、頁面 `src/page`、模組 `src/modules`
    + 沙盒 ( Sandbox ) : 執行環境規範，以容器服務為核心，除環境詮釋使用提示詞外，實際執行需搭配腳本運作
  - 憲章 ( constitution )，核心知識原則，例如無瑕程式碼
  - 指南 ( guideline )，基於憲章編寫的特定操作與撰寫指南，例如 Python 編寫、摘要指南
  - 規約 ( convention )，基於指南編寫的特定執行規範，例如 Python 模組撰寫規約
+ 腳本 ( Shell ) : 提供給技能、工作流、掛勾的可執行腳本 ( 例如生成目錄、預設檔案、下載安裝包 )

目錄中的 **記憶** 內容會在插件內生成一份供插件參考的基準，但倘若專案內有提供 ( 例如 `.claude/memory` )，則應優先使用，以符合專案本身的需求。
