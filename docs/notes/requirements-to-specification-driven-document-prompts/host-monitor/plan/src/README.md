# src

C#、.NET 8、WPF，MVVM 用 CommunityToolkit.Mvvm。以 MSIX 發布，從公司內部的下載頁安裝，沒有自動更新。

```mermaid
flowchart LR
    C[Collector] -->|Sample| A[Alerting]
    C -->|Sample| S[Storage]
    C -->|Sample| U[App]
    A -->|AlertEvent| S
    A -->|AlertEvent| U
    S -->|查詢| U
```

- 目前規劃為單一程序，各部分以 `System.Threading.Channels` 傳遞 `Sample`。如果改成服務與畫面分開，改用具名管道，`Sample` 的格式不變。
- `Collector` 不知道其他部分的存在。`Alerting` 和 `Storage` 不參考 WPF，才能在沒有畫面的環境測試。
- 記錄檔用 Serilog，保留 7 天，不含行程的命令列參數，因為可能有密碼。
- 設定存在 `%LOCALAPPDATA%\HostMonitor\settings.json`。
