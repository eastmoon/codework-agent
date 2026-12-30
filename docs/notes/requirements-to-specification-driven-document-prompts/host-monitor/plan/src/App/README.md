# App

- `OverviewView`、`CpuView`、`MemoryView`、`DiskView`、`HistoryView`、`ProcessView`、`SettingsView`
- 曲線用 ScottPlot，資料點超過畫面寬度時先降取樣
- 收到 `Sample` 後以 `Dispatcher` 更新，一次更新在 16 ms 內完成
- 通知用 Windows App SDK 的 `AppNotificationManager`，點通知打開對應的內容頁
- 視窗隱藏時停止更新畫面，只保留系統匣圖示，節省 CPU

視窗的大小與位置記在設定檔，下次開啟時還原；如果該螢幕已不存在，放在主螢幕中央。
