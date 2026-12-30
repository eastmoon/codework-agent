# Host Monitor

Windows 桌面應用程式，讓使用者隨時看到自己這台電腦的 CPU、RAM、HDD 狀態，電腦變慢時能找出原因，而不必開啟多個系統工具比對。

使用者是公司內的工程師與實驗室人員；實驗室的電腦常連續執行數天的測試，測試失敗後才發現是磁碟滿了或記憶體不足，卻已沒有當時的資料。

## Features

| ID | Feature | Priority | Detail |
|---|---|---|---|
| F1 | 即時總覽：CPU、RAM、HDD 各一張卡片，顯示目前數值與最近 60 秒的曲線 | P0 | docs/ui.md |
| F2 | CPU 內容：各核心使用率、時脈、溫度 | P0 | docs/metrics.md |
| F3 | RAM 內容：已使用、可用、快取、分頁檔 | P0 | docs/metrics.md |
| F4 | HDD 內容：各磁碟的容量、讀寫速率、健康狀態 | P0 | docs/metrics.md |
| F5 | 警示：超過門檻時通知 | P0 | docs/alerts.md |
| F6 | 歷史：查看過去的數值，找出某個時間點發生什麼事 | P1 | docs/history.md |
| F7 | 常駐系統匣：關閉視窗後繼續監看 | P0 | docs/ui.md |
| F8 | 行程排行：列出最耗 CPU、RAM 的行程 | P1 | docs/ui.md |
| F9 | 匯出：把一段期間的資料存成檔案 | P1 | docs/export-format.md |
| F10 | 設定 | P0 | docs/ui.md |
| F11 | GPU、網路流量 | P2 | |
| F12 | 監看其他電腦 | P2 | |

P0 沒有就不能發布，P1 盡量放進第一版，P2 以後再說。

## Non-goals

不清理磁碟、不結束行程、不調整系統設定；只看，不動手。資料不離開這台電腦。

## Targets

- 本身的 CPU 使用率平均低於 1%，記憶體低於 150 MB。監看工具拖慢電腦就失去意義了。
- 啟動後 3 秒內看到第一筆數值。
- 連續執行 30 天不需要重新啟動。
- Windows 10 22H2 與 Windows 11。

## Layout

```
docs/                 功能的說明
docs/meeting-notes.md 討論紀錄
src/Collector         讀取硬體數值
src/Alerting          判斷警示
src/Storage           歷史資料
src/App               畫面
```
