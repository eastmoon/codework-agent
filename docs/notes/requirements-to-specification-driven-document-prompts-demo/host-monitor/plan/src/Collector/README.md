# Collector

| 數值 | 來源 | 備註 |
|---|---|---|
| CPU 使用率、時脈 | PDH `\Processor Information(*)\% Processor Utility` | 與工作管理員的算法相同 |
| CPU 溫度 | LibreHardwareMonitorLib | 需要系統管理員權限才讀得到部分主機板 |
| 記憶體 | `GlobalMemoryStatusEx` | |
| 磁碟區容量 | `GetDiskFreeSpaceEx` | 30 秒一次 |
| 磁碟速率 | PDH `\PhysicalDisk(*)\Disk Read Bytes/sec` 等 | |
| SMART | `IOCTL_STORAGE_QUERY_PROPERTY` | 需要系統管理員權限 |
| 行程 | `NtQuerySystemInformation` | 每 5 秒一次 |

`ISampler.ReadAsync(CancellationToken)` 回傳 `Metric<T>`，失敗時 `Value` 為 `null`，`Error` 帶原因。每個 sampler 逾時 500 ms。

連續失敗 10 次的 sampler 改為每 60 秒試一次，恢復後回到原來的間隔。

測試時以 `FakeClock` 推進時間，不使用 `Thread.Sleep`。
