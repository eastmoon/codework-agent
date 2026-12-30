# 程式的規劃

```
src/
  web/      React + Vite，編譯成靜態檔案，由 nginx 提供
  api/      Fastify
    auth/       登入、登出、重設密碼、session
    accounts/   帳號與個人資料
    audit/      操作紀錄
```

- `api` 是同一個程式，內部分成三個模組。`auth` 與 `accounts` 透過 `audit` 提供的函式寫入紀錄，不直接寫 `audit_logs`；其他模組的資料表也不直接讀寫。
- 停用帳號與重設密碼要讓已登入的畫面失效，所以 session 存在伺服器端，不用 JWT。cookie 設 `HttpOnly`、`SameSite=Lax`。
- session 放 Redis 還是 PostgreSQL？傾向 PostgreSQL，少維護一個服務，50 人同時使用的量應該夠。還沒測。
- 密碼以 argon2id 雜湊。
- 寄信用公司的 SMTP 主機，只能從內部網路連。寄信失敗時重試 3 次，還是失敗就記錄下來，由管理員重寄。
- nginx 負責 HTTPS，憑證由資訊人員提供。
- 資料庫每天備份一次，由資訊人員既有的備份排程處理。
- 查詢條件用 zod 驗證，錯誤格式統一為 `{ code, message }`。

## 測試

- `failed_count` 到 5 時 `locked_until` 要等於現在加 15 分鐘
- 第 6 次輸入正確密碼，仍回 423
- 閒置 30 分鐘後呼叫任何 API 回 401
- 停用帳號 60 秒後，用原本的 cookie 呼叫 API 回 401
- `PASSWORD_MIN_LENGTH` 設 7 或 65 時，程式無法啟動並顯示原因
- 只剩一位管理員時，停用該帳號回 409

## 開發順序

auth → accounts → audit → web
