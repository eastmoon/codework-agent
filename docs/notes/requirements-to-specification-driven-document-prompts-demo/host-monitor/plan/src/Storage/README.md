# Storage

SQLite，WAL 模式，檔案在 `%LOCALAPPDATA%\HostMonitor\history.db`。

- `samples_raw`：原始資料，保留 24 小時
- `samples_1m`：每分鐘的平均與最大值，保留 30 天
- `top_processes`：每分鐘前 5 名
- `alerts`：觸發與恢復的時間

每 10 秒批次寫入一次，程式當掉最多損失 10 秒的資料。每天第一次啟動時清除過期的資料。

30 天的曲線用每分鐘的最大值畫，不用平均，否則短暫的滿載會看不到。

資料庫損毀時改名保留，另建新檔，不要讓程式打不開。
