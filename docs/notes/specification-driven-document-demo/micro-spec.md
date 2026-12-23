# `gamma` Micro-Specification

> **狀態標籤**：`[Draft]`
> **版本**：v0.5.0
> **最後更新**：2026-08-26
> **負責人 (Owner)**：待指派

---

## Abstract（摘要）

**功能目標**：
> Gamma 模組基於 numpy 讀取 `attribute.json` 所提供之輸入參數，計算 Gamma 函數 Γ(z) 數值，並以標準化格式回傳成功或失敗結果。

**執行步驟（High-Level Flow）**：
1. 檢查 `attribute.json` 是否存在；若不存在，終止流程並印出 `沒有參數無法運行`。
2. 讀取 `attribute.json`，解析出 Gamma 函數所需輸入參數 `z`。
3. 呼叫 `gamma_function`，透過 numpy 與 Lanczos 近似演算法計算 Γ(z)。
4. 計算成功則回傳 `{status: 'success', ans: [計算結果]}`；計算過程發生錯誤（如輸入為極點、型別錯誤、JSON 格式錯誤等）則回傳 `{status: 'failed', reason: [失敗原因]}`。

---

## Dependencies（依賴套件）

| 套件名稱 | 版本 | 類型 | 用途說明 |
|---|---|---|---|
| `numpy` | `>=1.26.4` | 第三方 | 提供陣列與數值運算基礎，用於實作 Gamma 函數之 Lanczos 近似演算法 |
| `pytest` | `>=8.3.0` | 第三方 | 提供測試案例撰寫與執行框架，用於驗證 `GammaModule` 與 `gamma_function` 之正常與異常情境行為 |
| `attribute_flow_base` | `>=0.0.0` | 內部共用模組 | 模組路徑：`src/attribute_flow_base`；`GammaModule.run` 依賴其 `AttributeFlowRunner.run`（`required_keys=['z']`、攔截 `GammaPoleError`），取代原屬性讀取與流程包裝邏輯 |
| `result_base` | `>=0.0.0` | 內部共用模組 | 模組路徑：`src/result_base`；`GammaResult` 現為 `result_base.Result` 之別名（`from result_base import Result as GammaResult`），取代原 `gamma/gamma_result.py` 內重複定義之 frozen dataclass |

---

## Interface Design（介面定義）

```text
[Module] Gamma
 ├── [Class] GammaModule（執行 Gamma 函數計算流程；屬性讀取與流程包裝委由 attribute_flow_base 之 AttributeFlowRunner 處理）
 │    └── [Method] run（整合流程，回傳標準化結果）
 ├── [DataObject] GammaResult（回傳結果封裝：status / ans / reason；為 result_base.Result 之別名，委由 result_base 統一定義）
 └── [Pure Function] gamma_function（採用 Lanczos 近似演算法計算 Γ(z)，無狀態）
```

---

## Data Schema（資料結構）

`attribute.json`：

```json
{
  "z": {
    "type": "number | array<number>",
    "required": true,
    "description": "Gamma 函數輸入參數，可為單一實數或由多個實數組成之一維陣列；正整數時 Γ(z) = (z-1)!，非正整數（0, -1, -2, ...）為函數極點，無定義",
    "example": 5
  }
}
```

`GammaResult`（回傳結果；為 `result_base.Result` 之別名，欄位結構由 `result_base` 統一定義）：

```json
{
  "status": {
    "type": "string",
    "required": true,
    "description": "計算結果狀態，僅為 'success' 或 'failed' 其中之一",
    "example": "success"
  },
  "ans": {
    "type": "array<number>",
    "required": false,
    "description": "status 為 'success' 時提供，Γ(z) 計算結果陣列",
    "example": [24.0]
  },
  "reason": {
    "type": "string",
    "required": false,
    "description": "status 為 'failed' 時提供，說明失敗原因",
    "example": "z 為 Gamma 函數之極點，無定義"
  }
}
```

---

## Core Structures & Classes（核心資料結構與類別）

### GammaModule.run — `v0.2.0` `Stable`

**描述 (Description)**：
> 整合完整流程：建立 `AttributeFlowRunner`，傳入 Gamma 專屬之必要參數名稱、運算函式、領域例外對應表、結果類別、失敗訊息文字與屬性檔案路徑，委由其讀取 `attribute.json`、驗證參數存在與型別、呼叫 `gamma_function` 計算 Γ(z)、攔截極點例外，並將結果封裝為標準化格式回傳。

**輸入 / 參數 (Input/Parameters)**：

| 參數名稱 | 型別 | 必填 | 說明 |
|---|---|---|---|
| （無） | - | - | 模組執行入口，無外部輸入參數 |

**輸出 / 回傳值 (Output/Returns)**：

| 型別 | 說明 |
|---|---|
| `dict` | 成功：`{status: 'success', ans: [Γ(z) 計算結果]}`；失敗：`{status: 'failed', reason: [失敗原因]}` |

**依賴 (Dependencies)**：
- `AttributeFlowRunner.run`（`attribute_flow_base`）：`required_keys=['z']`、`compute_fn=gamma_function`、`domain_exceptions={GammaPoleError: 'z 為 Gamma 函數之極點，無定義'}`、`result_cls=GammaResult`（即 `result_base.Result`）、`missing_key_reason='attribute.json 格式錯誤或缺少必要參數 z'`、`invalid_type_reason='輸入參數 z 型別錯誤，須為數值或數值陣列'`、`attribute_path` 指向模組目錄下之 `attribute.json`
- `gamma_function`
- `GammaResult`（`result_base.Result` 之別名，統一定義於 `result_base`，取代原 `gamma/gamma_result.py` 內重複之 frozen dataclass 定義）

**約束與例外 (Constraints & Exceptions)**：
- 觸發條件：`z` 為非正整數極點（0, -1, -2, ...）— 回傳 `{status: 'failed', reason: 'z 為 Gamma 函數之極點，無定義'}`
- 觸發條件：`z` 型別錯誤（非數值或非數值陣列）— 回傳 `{status: 'failed', reason: '輸入參數 z 型別錯誤，須為數值或數值陣列'}`
- 觸發條件：`attribute.json` 不存在、格式錯誤或缺少欄位 `z` — 前者終止進程並印出 `沒有參數無法運行`；後兩者回傳 `{status: 'failed', reason: 'attribute.json 格式錯誤或缺少必要參數 z'}`（皆由 `AttributeFlowRunner.load_attributes`／`run` 之既有行為處理，`GammaModule` 不重複實作）

---

## Helper Functions / Utilities（輔助函數）

> 定義不具狀態的純邏輯處理函數。

### gamma_function — `v0.1.0`

**描述**：
> 純函數，採用 Lanczos 近似演算法並結合 numpy 陣列運算，計算輸入 `z`（單一數值或一維陣列）之 Gamma 函數值 Γ(z)；對正整數 `z`，計算結果等價於 `(z-1)!`。

**輸入**：
> `z`（`float | np.ndarray`）

**輸出**：
> `float | np.ndarray`（Γ(z) 計算結果；輸入為極點時拋出 `ValueError`）

---

## Testing & Exception Handling（測試案例與例外處理）

> 本章節所列測試案例須以 `pytest` 測試框架實作，測試函式依 pytest 慣例命名（如 `test_*`），並依 `GammaModule.run`、`gamma_function` 分別建立獨立測試檔案或測試類別。

### GammaModule.run

**正常情境（Happy Path）**：

| # | 輸入 | 預期輸出 |
|---|---|---|
| 1 | `attribute.json` 存在，`z=1` | `{status:'success', ans:[≈1.0]}` |
| 2 | `attribute.json` 存在，`z=5` | `{status:'success', ans:[≈24.0]}` |
| 3 | `attribute.json` 存在，`z=0.5` | `{status:'success', ans:[≈1.7724538509...]}`（√π） |
| 4 | `attribute.json` 存在，`z=[1,2,3,4,5]` | `{status:'success', ans:[≈1.0,≈1.0,≈2.0,≈6.0,≈24.0]}` |
| 5 | `attribute.json` 存在，`z=10`（較大正整數上限驗證） | `{status:'success', ans:[≈362880.0]}`（9!） |

**異常情境（Sad Path / Worst Cases）**：

| # | 輸入 / 情境 | 預期行為 |
|---|---|---|
| 1 | `attribute.json` 不存在 | 終止進程，印出 `沒有參數無法運行` |
| 2 | `attribute.json` 存在但非合法 JSON 格式 | `{status:'failed', reason:'attribute.json 格式錯誤或缺少必要參數 z'}` |
| 3 | `attribute.json` 存在但缺少欄位 `z` | `{status:'failed', reason:'attribute.json 格式錯誤或缺少必要參數 z'}` |
| 4 | `z=0`（極點） | `{status:'failed', reason:'z 為 Gamma 函數之極點，無定義'}` |
| 5 | `z=-3`（負整數極點） | `{status:'failed', reason:'z 為 Gamma 函數之極點，無定義'}` |
| 6 | `z="abc"`（字串型別） | `{status:'failed', reason:'輸入參數 z 型別錯誤，須為數值或數值陣列'}` |
| 7 | `z=true`（布林型別） | `{status:'failed', reason:'輸入參數 z 型別錯誤，須為數值或數值陣列'}` |

### gamma_function

**正常情境（Happy Path）**：

| # | 輸入 | 預期輸出 |
|---|---|---|
| 1 | `z=1` | `≈1.0` |
| 2 | `z=0.5` | `≈1.7724538509`（√π） |
| 3 | `z=np.array([1,2,3])` | `np.array([≈1.0,≈1.0,≈2.0])` |

**異常情境（Sad Path / Worst Cases）**：

| # | 輸入 / 情境 | 預期行為 |
|---|---|---|
| 1 | `z=0` | 拋出 `ValueError`（極點無定義） |
| 2 | `z=-2` | 拋出 `ValueError`（極點無定義） |

---

## Constraints ( 約束 )

**內容/行為限制**：
- 輸入參數 `z` 須為可轉換為浮點數之數值，或由數值組成之一維陣列；非數值型別視為失敗案例，不得拋出未攔截之例外中止程序。
- `z` 為非正整數（0, -1, -2, ...）時，屬 Gamma 函數之極點（無定義），須回傳失敗結果，不得回傳 `inf` 或 `nan` 作為成功結果。
- `attribute.json` 不存在時，程序須立即終止並印出固定文字 `沒有參數無法運行`，不得繼續執行後續計算流程。

**效能與容錯考量**：
- Gamma 函數之數值近似（Lanczos 演算法）應控制相對誤差於 `1e-10` 以內。
- 陣列輸入應以 numpy 向量化運算處理，避免逐筆迴圈計算導致效能低落。
- `attribute.json` 解析失敗（非合法 JSON 格式）須攔截並回傳 `{status:'failed', reason:...}`，不得使程序未預期中斷。

---

## 註釋 ( Notes )

**未來擴展方向**：
- 複數（Complex Number）輸入支援：現行 `attribute.json` 採用標準 JSON 格式，無法直接表示複數，未來可擴充自訂複數輸入格式（例如 `{"real": ..., "imag": ...}`），以完整支援 Gamma 函數延伸至複數之特性。
- 可選擇性引入 `scipy.special.gamma` 作為備援演算法，用以於單元測試中比對 Lanczos 近似之數值精度。

---

## Governance（文件治理）

本規格書之效力依循系統分析憲章（`.codekit/memory/constitution/system-analysis.md`）；規格內容與既有開發慣例牴觸時，以本文件為準。修正案（Amendment）須於變更日誌（Changelog）中載明版本號、變更原因與影響範圍，並經負責人（Owner）確認後方可生效。

**Version**: 0.5.0 | **Ratified**: 2026-08-18 | **Last Amended**: 2026-08-26

---

## Changelog（變更日誌）

```
* **[v0.5.0] - 2026-08-26**
  * Minor: `GammaResult` 改為 `result_base.Result` 之別名（`from result_base import Result as GammaResult`），移除 `gamma/gamma_result.py` 內原本重複定義之 frozen dataclass（欄位 `status`／`ans`／`reason` 與 `create_success_result`／`create_failure_result` 兩個類別方法）。新增 `result_base` 為內部共用模組依賴；Interface Design、Data Schema 與 Core Structures 章節同步標註 `GammaResult` 為別名關係。對外可觀察行為（`status`／`ans`／`reason` 欄位與所有失敗訊息文字）不變，測試（`test/gamma.py`，17 項）全數通過。

* **[v0.4.0] - 2026-08-26**
  * Minor: `GammaModule` 完成改採 `attribute_flow_base` 之 `AttributeFlowRunner`：移除 `GammaModule.load_attributes`（屬性讀取與流程包裝改由 `AttributeFlowRunner.run` 負責，經 `missing_key_reason`／`invalid_type_reason`／`attribute_path` 三參數保留原有之 z 專屬失敗訊息與屬性檔案位置），`GammaModule.run` 改為建立 `AttributeFlowRunner` 並傳入 Gamma 專屬設定。Interface Design 與 Core Structures 章節同步更新，解除與 Dependencies 章節間之矛盾；對外可觀察行為（輸入輸出、失敗訊息文字）不變。

* **[v0.3.2] - 2026-08-26**
  * Patch: 依使用者指示，將 Dependencies 章節之 `attribute_flow_base` 狀態由「規劃中依賴」調整為「依賴」。**注意**：本次僅修改規格文字，`src/gamma/gamma_module.py` 尚未實際變更，`GammaModule.run` 目前仍未呼叫 `AttributeFlowRunner`；本文件描述與現行程式碼暫不一致，待日後實際完成整合。

* **[v0.3.1] - 2026-08-26**
  * Patch: 依據 `doc/spec/attribute-flow-base/README.md` 最新之 Referenced By 章節，將 Dependencies 之 `attribute-flow-base` 條目更正為實際套件名稱 `attribute_flow_base`，並更新說明為模組已建立（`src/attribute_flow_base`）；`GammaModule.run` 仍尚未實際引用，功能邏輯與資料結構無變更。

* **[v0.3.0] - 2026-08-26**
  * Minor: 依據 `doc/spec/attribute-flow-base/README.md` 之 Referenced By 章節，於 Dependencies 章節新增 `attribute-flow-base` 為規劃中之內部共用模組依賴；`GammaModule.run` 尚未實際引用，功能邏輯與資料結構無變更。

* **[v0.2.0] - 2026-08-18**
  * Minor: 新增 `pytest` 為測試案例撰寫與執行之依賴套件，並於測試章節補充須以 pytest 框架實作測試案例之要求；功能邏輯與資料結構無變更。

* **[v0.1.1] - 2026-08-18**
  * Patch: 依據模組命名規則，將模組識別名稱正規化為全小寫（gamma），對應目錄調整為 doc/spec/gamma/；功能內容無變更。

* **[v0.1.0] - 2026-08-18**
  * Initial: 建立 Gamma 模組基礎規格，定義 attribute.json 參數讀取、Gamma 函數計算（Lanczos 近似）與標準化成功/失敗回傳結構。
```
