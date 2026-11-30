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
