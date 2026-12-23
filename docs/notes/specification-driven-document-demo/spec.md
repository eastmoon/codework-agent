# Feature Specification: IwaKey Login Authentication

**Feature Branch**: `001-iwakey-login-auth`

**Created**: 2026-05-30

**Status**: Draft

**Input**: User description: "login-20260530-1202.md"

## 問題陳述 ( Problem Statement ) *(mandatory)*

**受影響的使用者族群 ( Target User Segment )**：企業應用系統的所有終端使用者，包含 SI（System Integrator）使用者與一般使用者，以及需要管理系統存取安全的系統管理者。

**問題描述 ( Problem Description )**：現有登入機制缺乏多層次的安全驗證設計。當系統需要支援 IwaKey 金鑰輔助驗證、依使用者類型差異化導向，以及對未修改密碼之使用者強制執行密碼變更政策時，單純的帳密驗證流程無法滿足需求。此外，系統也缺乏針對暴力破解與連續登入失敗的防護機制，使帳號安全面臨風險。

**問題影響程度 ( Impact )**：若缺少此機制，系統面臨未授權存取風險；未強制密碼變更可能導致使用者以預設密碼長期使用，降低安全基線；無 IP 封鎖與 IwaKey 強制機制，則暴力破解攻擊無法被有效阻斷。

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 - 基礎帳密登入（Center 未啟用）(Priority: P1)

使用者在 Center 功能尚未啟用的情境下提交帳號與密碼。系統執行帳密驗證，通過後記錄成功事件並導向 Activate Center 流程，讓使用者完成中心啟用程序。

**Why this priority**: 此為系統最基礎的登入路徑，是所有其他驗證流程的前提，確保系統在未完全設定前仍可正常進入初始化流程。

**Independent Test**: 於 Center 未啟用狀態下，以正確帳密登入，驗證系統記錄 LOG01 並將使用者導向 Activate Center 頁面。

**Acceptance Scenarios**:

1. **Given** Center 功能尚未啟用，**When** 使用者提交正確帳號與密碼，**Then** 系統記錄 LOG01 並導向 Activate Center 流程
2. **Given** Center 功能尚未啟用，**When** 使用者提交錯誤帳號或密碼，**Then** 系統記錄 LOG02，登入失敗，流程結束

---

### User Story 2 - Center 啟用後依使用者類型差異化導向 (Priority: P1)

Center 已啟用時，系統在帳密驗證通過後依據登入者類型（SI 或一般使用者）及密碼修改狀態，將使用者導向對應頁面或強制密碼變更流程。

**Why this priority**: 此流程決定使用者進入系統後的核心路徑，錯誤的導向將直接影響使用者體驗與安全合規性。

**Independent Test**: 分別以 SI 帳號、已改密碼的一般帳號、從未改密碼的一般帳號登入，驗證各自導向 Area 頁面或 Change Password 頁面。

**Acceptance Scenarios**:

1. **Given** Center 已啟用，登入者為 SI 使用者，**When** 帳密驗證正確，**Then** 系統記錄 LOG01，導向 Area 頁面
2. **Given** Center 已啟用，登入者為一般使用者且曾修改密碼，**When** 帳密驗證正確，**Then** 系統記錄 LOG01，導向 Area 頁面
3. **Given** Center 已啟用，登入者為一般使用者且從未修改密碼，**When** 帳密驗證正確，**Then** 系統記錄 LOG01，強制導向 Change Password 頁面
4. **Given** Center 已啟用，**When** 帳密驗證錯誤，**Then** 系統記錄 LOG02，登入失敗
5. **Given** Center 已啟用，**When** 使用者無存取權限，**Then** 系統記錄 LOG03，登入失敗

---

### User Story 3 - IwaKey 啟用時的金鑰輔助驗證 (Priority: P1)

當 Application 啟用了 IwaKey 功能時，前端在發送 Token 請求時帶入 AES 加密金鑰字串，後端執行解密驗證。解密成功則完成登入，失敗則回傳驗證錯誤。

**Why this priority**: IwaKey 驗證是本系統的核心安全加強機制，其正確運作直接影響帳號安全性。

**Independent Test**: 以啟用 IwaKey 的 Application 設定，使用有效金鑰字串提交 Token 請求，驗證 AES 解密成功後登入完成；使用無效字串時回傳驗證失敗錯誤。

**Acceptance Scenarios**:

1. **Given** Application 已啟用 IwaKey（數量 ≥ 1），**When** 前端帶入有效 IwaKey 字串發送 Token 請求，後端執行 AES 解密成功，**Then** 登入完成
2. **Given** Application 已啟用 IwaKey，**When** 前端帶入 IwaKey 字串但解密失敗，**Then** 回傳 IwaKey 驗證失敗錯誤，登入未完成

---

### User Story 4 - IwaKey 未啟用時的 null 值處理與錯誤狀態 (Priority: P2)

當 Application 未啟用 IwaKey 時，前端發送 Token 請求時 IwaKey 欄位為 null。後端依據 IwaKey Status 狀態碼（-1、-99）及 Keys 是否符合系統定義進行多段錯誤判斷。

**Why this priority**: 此情境確保系統在 IwaKey 未啟用時仍有明確的錯誤處理路徑，防止非預期行為。

**Independent Test**: 以未啟用 IwaKey 的 Application 設定提交 Token 請求，分別驗證 Status -1、-99 及 Keys 不符情境下的對應錯誤回應。

**Acceptance Scenarios**:

1. **Given** Application 未啟用 IwaKey，取得回應 `{"Status": -1, "Keys": []}`，**When** 前端發送 Token 請求（IwaKey 為 null），**Then** 後端回傳 Status -1 對應錯誤，登入失敗
2. **Given** Application 未啟用 IwaKey，取得回應 `{"Status": -99, ...}`，**When** 前端發送 Token 請求（IwaKey 為 null），**Then** 後端回傳 Status -99 對應錯誤，登入失敗
3. **Given** IwaKey Keys 不符合系統定義金鑰，**When** 後端執行 Keys 比對，**Then** 登入失敗

---

### User Story 5 - 連續登入失敗觸發安全限制 (Priority: P2)

系統在偵測到單一帳號或 IP 位址的登入失敗次數超過設定閾值後，自動觸發對應的安全限制：強制要求改用 IwaKey 登入，或封鎖該 IP 的後續登入嘗試。

**Why this priority**: 防暴力破解是帳號安全的基本防線，在規格上必須明確定義觸發條件與對應行為。

**Independent Test**: 模擬同一帳號連續失敗登入超過閾值，驗證系統強制要求 IwaKey 登入；模擬同一 IP 連續失敗超過閾值，驗證 IP 封鎖生效。

**Acceptance Scenarios**:

1. **Given** 同一帳號的登入失敗次數超過系統設定閾值，**When** 觸發安全規則，**Then** 系統強制要求該帳號改用 IwaKey 登入方式
2. **Given** 同一 IP 位址的登入失敗次數超過系統設定閾值，**When** 觸發安全規則，**Then** 系統封鎖該 IP 的後續登入嘗試
3. **Given** 帳號不存在或 Email 輸入錯誤，**When** 使用者提交登入，**Then** 系統回傳帳號錯誤訊息

---

### User Story 6 - 金鑰狀態決定登入通過條件 (Priority: P2)

系統依據使用者的金鑰註冊狀態（有 / 無）與 Verify Key 結果，決定最終登入是否通過。無金鑰者必定登入失敗；有金鑰者即使 Verify Key 未通過，登入仍可繼續（容錯設計）。

**Why this priority**: 金鑰狀態矩陣是整個 IwaKey 機制的核心邏輯，必須在驗證流程中正確反映。

**Independent Test**: 分別以無金鑰帳號、有金鑰且 Verify 通過的帳號、有金鑰但 Verify 未通過的帳號嘗試登入，驗證各情境的登入結果。

**Acceptance Scenarios**:

1. **Given** 使用者未進行任何金鑰註冊（無金鑰），**When** 進入登入判斷，**Then** 登入結果為未通過，無任何繞過路徑
2. **Given** 使用者已持有金鑰且 Verify Key 通過，**When** 進入登入判斷，**Then** 登入結果為通過
3. **Given** 使用者已持有金鑰但 Verify Key 未通過，**When** 系統繼續執行登入判斷，**Then** 登入結果仍為通過，IwaKey 驗證失敗不作為強制阻斷條件

---

### Edge Cases

- 使用者在 Center 啟用後首次登入且從未修改密碼，Change Password 頁面是否允許使用者取消？
- IP 封鎖期間，原本有效的 IwaKey 是否仍能解除封鎖？
- 同一使用者同時從多個 IP 登入失敗，計數是否累計？
- IwaKey 數量為 0 是否等同於未啟用（與數量 1 以上的行為差異）？

---

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: 系統 MUST 在執行帳密驗證前，先判斷 Center 功能是否已啟用
- **FR-002**: 系統 MUST 驗證使用者提交的帳號與密碼組合是否正確
- **FR-003**: 系統 MUST 在帳密驗證成功時記錄登入成功事件 LOG01
- **FR-004**: 系統 MUST 在帳密驗證失敗時記錄登入失敗事件 LOG02
- **FR-005**: 系統 MUST 在使用者無存取權限時記錄登入失敗事件 LOG03
- **FR-006**: 系統 MUST 在 Center 未啟用且驗證成功時，將使用者導向 Activate Center 流程
- **FR-007**: 系統 MUST 在 Center 已啟用且登入者為 SI 使用者時，於驗證成功後直接導向 Area 頁面
- **FR-008**: 系統 MUST 在 Center 已啟用且一般使用者曾修改密碼時，於驗證成功後導向 Area 頁面
- **FR-009**: 系統 MUST 在 Center 已啟用且一般使用者從未修改密碼時，於驗證成功後強制導向 Change Password 頁面
- **FR-010**: 前端 MUST 於登入前偵測 Application 的 IwaKey 啟用狀態與數量
- **FR-011**: 前端 MUST 在 IwaKey 已啟用時，將有效的 IwaKey 字串帶入 Token 請求的 IwaKey 欄位
- **FR-012**: 前端 MUST 在 IwaKey 未啟用時，將 Token 請求的 IwaKey 欄位設為 null
- **FR-013**: 後端 MUST 在接收到非 null 的 IwaKey 值時，執行 AES 解密驗證
- **FR-014**: 後端 MUST 在 AES 解密成功時允許登入完成；解密失敗時回傳 IwaKey 驗證失敗錯誤
- **FR-015**: 後端 MUST 在 IwaKey 為 null 且 Status 為 -1 時，回傳對應的錯誤訊息並中止登入
- **FR-016**: 後端 MUST 在 IwaKey 為 null 且 Status 為 -99 時，回傳對應的錯誤訊息並中止登入
- **FR-017**: 後端 MUST 在 IwaKey Keys 不符合系統定義金鑰時，中止登入
- **FR-018**: 系統 MUST 在單一帳號登入失敗次數超過設定閾值時，強制要求該帳號改用 IwaKey 登入
- **FR-019**: 系統 MUST 在單一 IP 登入失敗次數超過設定閾值時，封鎖該 IP 的後續登入嘗試
- **FR-020**: 系統 MUST 在帳號不存在或 Email 錯誤時，回傳帳號錯誤訊息
- **FR-021**: 系統 MUST 允許持有金鑰但 Verify Key 未通過的使用者繼續完成登入（IwaKey 驗證失敗為非強制阻斷條件）
- **FR-022**: 系統 MUST 拒絕未進行金鑰註冊的使用者完成登入，且無任何繞過路徑

### Key Entities

- **使用者 (User)**: 系統端點使用者，具備帳號、密碼、使用者類型（SI / 一般）、密碼修改歷程及金鑰註冊狀態等屬性
- **IwaKey**: AES 加密的安全金鑰，與使用者帳號關聯；具備狀態碼（-1：未啟用、-99：異常、1：正常）及金鑰內容（Keys 陣列）
- **Center**: 全域功能旗標，控制系統中心功能的啟用狀態，影響登入後的導向邏輯
- **Application**: 系統配置實體，決定 IwaKey 是否啟用及金鑰數量
- **Token**: 登入驗證令牌請求，包含 IwaKey 欄位（有效字串或 null）
- **登入事件 (Login Event)**: 稽核紀錄，類型包含 LOG01（成功）、LOG02（帳密失敗）、LOG03（無權限）

---

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 使用者在正常網路環境下可於 5 秒內完成整個登入流程
- **SC-002**: 所有登入嘗試（無論成功或失敗）均有對應稽核紀錄，覆蓋率達 100%
- **SC-003**: 從未修改密碼的一般使用者在登入成功後，100% 被攔截至 Change Password 頁面，不得繞過
- **SC-004**: 連續登入失敗超過閾值後，安全限制在同次請求中自動觸發，無需人工介入
- **SC-005**: 持有金鑰但 Verify Key 未通過的使用者，登入成功率與金鑰驗證通過者相同（容錯機制有效）
- **SC-006**: 未進行金鑰註冊的使用者，登入成功率為 0%，且無任何例外路徑

---

## Assumptions

- AES 加解密金鑰為前後端預先共享配置，不透過登入流程傳遞
- 登入失敗次數閾值為系統可配置參數，非硬編碼定值
- IP 封鎖為時效性措施，封鎖期間過後自動解除（具體時效由系統設定決定）
- SI 使用者類型由帳號所屬角色決定，非使用者自行宣告
- IwaKey 數量 ≥ 1 視為「已啟用」，數量為 0 視為「未啟用」
- Center 啟用狀態為全域設定，非個別使用者設定
- 密碼修改歷程以使用者帳號層級追蹤，與裝置或 IP 無關
- Activate Center 流程的細節超出本功能規格範疇，由獨立規格定義
- Change Password 頁面的細節超出本功能規格範疇，由獨立規格定義
