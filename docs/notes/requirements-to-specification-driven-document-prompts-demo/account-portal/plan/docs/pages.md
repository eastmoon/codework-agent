# 頁面與 API

| 頁面 | 路徑 | 內容 | API |
|---|---|---|---|
| 登入 | `/login` | 電子郵件、密碼、忘記密碼的連結 | `POST /api/sessions`：200、401、423（鎖定） |
| 忘記密碼 | `/forgot` | 輸入電子郵件 | `POST /api/password-resets`：一律 202 |
| 設定新密碼 | `/reset?token=` | 新密碼輸入兩次；啟用帳號也用這一頁 | `PUT /api/password-resets/:token`：204、410（失效） |
| 個人資料 | `/me` | 顯示名稱、修改密碼 | `PATCH /api/me` |
| 帳號列表 | `/admin/accounts` | 搜尋、分頁、狀態標籤 | `GET /api/accounts?q=&page=&status=` |
| 帳號內容 | `/admin/accounts/:id` | 修改、停用、解除鎖定 | `PATCH /api/accounts/:id` |
| 操作紀錄 | `/admin/logs` | 依帳號、日期篩選，新的在前 | `GET /api/logs?account=&from=&to=` |

- 鎖定時登入頁顯示剩餘的分鐘數。
- 使用者開啟 `/admin` 底下的頁面時顯示 403，選單也不出現管理的項目。
- 停用前跳出確認視窗，顯示對方的姓名與電子郵件。
- 介面只有繁體中文，須能在手機瀏覽器操作。
- 送出中的按鈕不可以再按。

## 資料表

`users`：`id`、`email`（unique，存小寫）、`display_name`、`role`、`status`、`password_hash`、`failed_count`、`locked_until`

`password_history`：`user_id`、`password_hash`、`created_at`

`audit_logs`：`id`、`actor_id`、`action`、`target_id`、`ip`、`created_at`
