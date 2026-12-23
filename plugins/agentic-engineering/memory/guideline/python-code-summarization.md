# Python 程式摘要指南

+ 依據 : 抽象層級提升原理憲章, 資料流、狀態變遷與副作用追蹤原理憲章, 控制流簡化與邊界條件捕捉原理憲章, 設計模式與程式慣用法還原原理憲章, 結構化表達與事實忠實度原理憲章, 設計模式應用原理知識

## 適用範圍

+ 本指南規範如何將既有的 Python 3.11 程式碼解讀並還原為邏輯描述，不規範程式碼的撰寫方式；辨識對象包含 3.11 新增的語法與標準函式庫，以及 3.11 仍支援的較早寫法。
+ 強度 : 標題加註（NON-NEGOTIABLE）的條目為必須，其餘條目為應；單項要求另有標示時，以該標示為準。
+ 合併的要求 : 同一事項由多個憲章條目規範時只寫於一處，並於該項要求標示所有條目編號。
+ 摘要標記 :
  - `〔副作用〕` : 其後的內容為外部狀態變更，見 SM-2.3。
  - `〔未確認〕` : 其後的內容無法從當前程式碼確認，並附原因，見 SM-5.4。
+ 範例的前提 :
  - 範例的程式碼是解讀對象，不是寫法示範；刻意包含的缺陷於範例註明。
  - 未列出定義的領域型別為欄位同名的 `@dataclass` 或 `enum` 成員，未自訂屬性存取；未列出定義的例外為直接繼承 `Exception` 的類別。

## 抽象層級

### SM-1.1 從「How（語法操作）」轉向「What & Why（業務意圖）」

+ 要求 :
  - 摘要應直接提煉程式碼的領域目的，以業務意圖陳述程式碼所做的事。
  - 摘要應避免描述宣告、遍歷、條件判斷與寫入容器等機械動作。
  - 提及具體的資料結構或語法元素時，應說明選用的目的。
+ 辨識與表述 :

  | Python 寫法 | 摘要的表述 |
  | --- | --- |
  | 推導式、`filter()`，或以 `for` 搭配 `append()` 累積清單 | 「篩選出……」「將……轉換為……」，不寫「建立空清單後逐一加入」 |
  | 以識別值為鍵的 `dict` 推導式或逐筆指派 | 「建立以……查詢……的索引」 |
  | `collections.defaultdict(list)`、`itertools.groupby()` | 「依……分組」 |
  | `collections.Counter`、`sum()`、`max(..., key=...)` | 「統計各……的次數」「加總……」「取……最大的……」 |
  | `sorted(..., key=...)` 搭配切片 | 「依……排序後取前 N 筆」 |
  | `any()`、`all()` | 「只要有一個……」「所有……皆……」 |
  | 解構指派、`enumerate()`、`:=` | 屬於語法操作，不單獨陳述 |

+ 理由 : 描述機械動作只是把語法換成文字，閱讀者仍要自行由動作還原目的。
+ 範例 :
  ```python
  def index_paid_orders(orders: list[Order]) -> dict[str, Order]:
      index = {}
      for order in orders:
          if order.status is OrderStatus.PAID:
              index[order.order_id] = order
      return index
  ```
  - 意圖 : 篩選出已付款的訂單，建立以訂單編號查詢訂單的索引。
  - 資料形態 : 訂單清單 `list[Order]` → 篩選已付款者 → 訂單編號對應訂單的 `dict[str, Order]`。
  - 副作用 : 無，純粹運算；索引內的訂單與輸入為同一批物件，未複製。
  - 邊界行為 : 訂單編號重複時，後一筆靜默覆蓋前一筆（依據：`index[order.order_id] = order`）。
+ 反例 : 「宣告空的 `dict`，以 `for` 遍歷 `orders`，若 `status` 為 `PAID` 則放入 `index`，最後回傳 `index`。」——逐行翻譯語法操作。

### SM-1.2 分層金字塔摘要（Hierarchical Pyramidal Summarization）

+ 要求 :
  - 摘要應依閱讀者需求提供不同粒度的抽象視圖；不要求每份摘要涵蓋全部四層。
  - 摘要應由外而內逐層展開，避免略過外層直接陳述內層細節。
  - 各層應限於陳述該層定義的內容，避免將內層細節混入外層。
+ 辨識與表述 :

  | 層 | 陳述內容 | Python 的資訊來源 |
  | --- | --- | --- |
  | 系統／模組層 | 模組的角色、外部相依與核心職責 | `import` 陳述式、`__all__`、模組層級的公開名稱、`if __name__ == "__main__"` 進入點 |
  | 介面／公開契約層 | 輸入參數、回傳值、前置與後置條件 | 函式簽章與型別註記、僅限關鍵字參數（`*` 之後）、預設值、`raise`、`Protocol` 與 `abc.ABC` 的抽象方法 |
  | 執行流程層 | 關鍵階段、決策分支與狀態轉換 | 函式本體的語意區塊、`if`／`match` 分支、`await` 點 |
  | 演算法與實作細節層 | 特殊資料結構、效能最佳化與變通寫法 | `functools.lru_cache`、`heapq`、`bisect`、`collections.deque`、`__slots__`、產生器的惰性求值 |

  - 前導底線的名稱（如 `_load_rates`）是慣例上的內部名稱，應於內層陳述，不列為公開契約；`__all__` 有列出時以 `__all__` 為準。
  - 型別註記於執行期不強制檢查，應陳述為「宣告的型別」；程式碼未以 `isinstance()` 等方式檢查時，不應寫成已驗證的前置條件。
  - `async def` 函式的契約應寫明呼叫後取得協程，須以 `await` 或排程才會執行；含 `yield` 的函式應寫明呼叫後取得產生器，迭代時才執行本體。
+ 理由 : 由外而內展開，使閱讀者先掌握角色與對外承諾，再進入流程與細節。
+ 範例 :
  ```python
  import csv
  from functools import lru_cache

  __all__ = ["shipping_fee"]


  @lru_cache(maxsize=None)
  def _load_rates(path: str) -> dict[str, int]:
      with open(path, newline="", encoding="utf-8") as file:
          return {row["zone"]: int(row["rate"]) for row in csv.DictReader(file)}


  def shipping_fee(zone: str, weight_kg: int, rates_path: str) -> int:
      if weight_kg <= 0:
          raise ValueError("weight_kg must be positive")
      return _load_rates(rates_path)[zone] * weight_kg
  ```
  - 系統／模組層 : 依地區費率計算運費的模組，只公開 `shipping_fee`；外部相依為檔案系統上的 CSV 費率檔。
  - 介面／公開契約層 :
    - 輸入地區代碼、重量（公斤）與費率檔路徑，回傳運費。〔未確認〕運費的幣別，程式碼未註明。
    - 前置條件 : 重量大於 0，否則拋出 `ValueError`。
    - 後置條件 : 回傳值為該地區費率乘以重量。〔副作用〕費率表不在快取時，讀取費率檔並將費率表寫入程序內的快取。
    - 失敗反應 : 降級處理：無；重試：無；補償：無；向上拋出：重量不大於 0 或費率無法轉為整數時為 `ValueError`，地區不在費率表或缺少欄位時為 `KeyError`，檔案無法開啟時為 `OSError`；其他例外同樣未攔截。
  - 執行流程層 : 拒絕執行的條件為重量不大於 0，此時拋出 `ValueError`。主流程：
    1. 取得費率表，由 CSV 各列轉為地區代碼對應費率的 `dict[str, int]`。
    2. 以地區費率乘以重量，得出運費。
  - 演算法與實作細節層 : 以 `lru_cache` 依檔案路徑保留費率表，避免重複讀檔；快取沒有失效機制，檔案更新後同一程序仍沿用已快取的費率。地區重複時採用後一列的費率。
+ 反例 : 摘要開頭即說明 `lru_cache` 與字典推導式，未交代模組的角色與 `shipping_fee` 的契約。

### SM-1.3 語意分塊（Semantic Chunking）

+ 要求 :
  - 摘要應依高內聚原則，將連續的程式碼行切分為具備獨立子目標的邏輯區塊，並以區塊為單位歸納，避免逐行對應。
  - 區塊名稱應陳述該區塊的子目標。
  - 切分應依據子目標的內聚程度，而非行數或語法結構；僅具單一子目標時，整段視為一個區塊。
+ 辨識與表述 :
  - `with`、`try`、`for` 的縮排範圍是語法結構，不必然等於一個區塊；一個 `with` 內可含多個子目標，一個子目標也可跨越多個 `with`。
  - 連續對同一變數重新指派（如 `text = text.strip()` 後接 `text = text.lower()`）應歸為同一區塊，以最終目的命名，如「正規化電子郵件」。
  - 巢狀函式、`lambda` 與推導式應併入使用它的區塊，不另立區塊。
  - 屬於前置驗證的區塊，其內容依 SM-3.1 歸納為拒絕執行的條件，不於主流程重複。
+ 理由 : 逐行對應使摘要的結構與程式碼行綁定；以子目標歸納，每一段才對應一個可理解的目的。
+ 範例 :
  ```python
  import hashlib
  import os


  def register(raw_email: str, password: str, users: dict[str, str]) -> str:
      email = raw_email.strip()
      email = email.lower()
      if "@" not in email:
          raise ValueError("invalid email")
      if email in users:
          raise ValueError("duplicate email")
      salt = os.urandom(16)
      digest = hashlib.pbkdf2_hmac("sha256", password.encode(), salt, 600_000)
      users[email] = f"{salt.hex()}:{digest.hex()}"
      return email
  ```
  - 拒絕執行的條件 : 電子郵件去除首尾空白並轉為小寫後，不含 `@` 或已登錄時，拋出 `ValueError`。
  - 主流程 :
    1. 密碼雜湊 : 以隨機鹽值與 PBKDF2-SHA256 將密碼 `str` 轉為雜湊值。
    2. 登錄使用者 : 將鹽值與雜湊值合併為字串，以正規化後的電子郵件登錄，並回傳該電子郵件。
  - 〔副作用〕就地修改傳入的使用者對照表 `users`，新增一筆登錄。
  - 失敗反應 : 降級處理：無；重試：無；補償：無；向上拋出：上述 `ValueError`；其他例外未攔截。
  - 隱含假設 : 密碼已由呼叫端檢查，空字串同樣會完成登錄（依據：未檢查 `password`）。
+ 反例 : 「第 1 行去除空白；第 2 行轉小寫；第 3 行檢查 `@`；……」——逐行對應，未歸納子目標。

## 資料流與副作用

### SM-2.1 輸入－轉換－輸出映射（IPO, Input-Process-Output Mapping）

+ 要求 :
  - 摘要應依序呈現核心資料結構的輸入形態、轉換步驟與輸出形態。
  - 輸入形態應標示資料的來源與進入函式時的結構；轉換步驟應標示改變形態或內容的處理，並依執行順序排列；輸出形態應標示回傳或交付的結構，形態未改變時寫明形態不變並說明內容的變化。
  - 摘要應以具體的型別或結構名稱指稱各階段的資料，避免僅以「資料」「結果」等泛稱帶過。
  - 摘要應優先追蹤核心資料結構，避免逐一羅列計數器、迴圈索引等輔助變數。
  - 函式僅委派給其他函式而未改變資料形態時，簡述委派對象即可。
+ 辨識與表述 :

  | Python 寫法 | 摘要的表述 |
  | --- | --- |
  | `json.loads()`、`csv.DictReader` | 輸入為 JSON 字串或 CSV 列，轉換為 `dict`／`list`；CSV 欄位值為字串 |
  | `tomllib.load()`、`tomllib.loads()` | 輸入分別為以二進位模式開啟的 TOML 檔案物件與 TOML 字串，轉換為 `dict`；日期時間轉為 `datetime` 模組的物件，小數預設轉為 `float` |
  | `TypedDict`、`@dataclass`、`NamedTuple` | 以該型別名稱指稱形態；`TypedDict` 於執行期為一般 `dict`，以 `NotRequired` 註記的鍵寫為「可省略的……」 |
  | `dataclasses.replace()`、`dict` 展開 `{**a, **b}`、`a \| b` | 「產生新的……，其中……改為……」；巢狀物件仍與原物件共用 |
  | 產生器函式、產生器運算式、`map()`、`filter()` | 輸出為惰性迭代器，只能走訪一次，走訪時才執行轉換 |
  | 參數為 `Iterator` 或檔案物件 | 標示輸入在函式內被消耗，呼叫後無法再次走訪 |
  | 回傳 `tuple` | 逐一說明各位置的意義 |
  | 沒有 `return` 或分支遺漏 `return` | 輸出為 `None`；只有部分分支遺漏時，寫明該分支 |
  | 未註記型別的參數 | 依使用到的屬性、鍵與運算描述結構，不自行指定型別 |

+ 理由 : 只描述步驟而不交代形態，讀者無法得知函式把什麼轉換成什麼。
+ 範例 :
  ```python
  import json
  from decimal import Decimal


  def to_invoice(payload: str) -> Invoice:
      raw = json.loads(payload)
      lines = [
          InvoiceLine(sku=item["sku"].upper(), amount=Decimal(item["price"]) * item["qty"])
          for item in raw["items"]
      ]
      return Invoice(lines=lines, total=sum((line.amount for line in lines), Decimal(0)))
  ```
  - 輸入 : 參數傳入的 JSON 字串，解析後的物件含品項清單 `items`，各品項有商品編號 `sku`、單價 `price` 與數量 `qty`。
  - 轉換 :
    1. 將每個品項轉為發票明細 `InvoiceLine`：商品編號轉大寫，金額為單價乘以數量，以 `Decimal` 計算。
    2. 加總各明細金額，得出發票總額。
  - 輸出 : 含明細清單與總額的 `Invoice`；品項清單為空時總額為 0。
  - 副作用 : 無，純粹運算。
  - 向上拋出 : JSON 格式錯誤時為 `json.JSONDecodeError`，缺少鍵時為 `KeyError`，單價字串無法解析時為 `decimal.InvalidOperation`；其他例外未攔截。
  - 隱含假設 : 單價以字串傳入；若為 JSON 小數，會先解析為 `float`，再以其二進位近似值轉為 `Decimal`，不會報錯（依據：`json.loads()` 未指定 `parse_float`）。
+ 反例 : 「解析輸入資料，處理品項後回傳結果。」——未標示輸入與輸出的具體形態，也未交代轉換步驟。

### SM-2.2 狀態變遷顯性化（Explicit State Transition Extraction）

+ 要求 :
  - 程式碼透過布林旗標、狀態欄位或計數欄位推進業務生命週期時，摘要應還原為狀態轉移表，每一則轉移包含起始狀態、觸發條件與目標狀態，伴隨動作時一併標示（合併 SM-2.2、SM-5.3）。
  - 條件成立時維持原狀態的情形，應與發生轉移的情形一併列出；達到上限、超時等終止條件，應標示其轉入的目標狀態。
  - 摘要應避免逐行複述旗標與欄位的賦值過程。
  - 程式碼未以列舉或常數定義狀態名稱時，應以旗標或欄位的組合描述狀態，避免自行命名程式碼中不存在的狀態。
  - 單一旗標僅控制一次性分支、未構成生命週期推進時，不適用本條目。
+ 辨識與表述 :

  | Python 寫法 | 摘要的表述 |
  | --- | --- |
  | 對 `self.status` 指派 `enum.Enum` 成員 | 以成員名稱作為狀態名稱 |
  | 多個 `bool` 屬性、`X \| None` 屬性（如 `paid_at`）的組合 | 以屬性值的組合作為狀態，如「`submitted=True` 且 `approved=False`」 |
  | `enum.Flag` 的 `\|=`、`&= ~` | 「加入……旗標」「移除……旗標」，並列出其餘旗標不變 |
  | `match self.status` 或 `(state, event)` 為鍵的 `dict` 轉移表 | 逐一列為轉移；沒有相符的 `case` 且無 `case _` 時，寫明維持原狀態且不報錯 |
  | `@property` 的 setter、`__setattr__` 內的狀態更新 | 指派屬性即觸發轉移，應列出 setter 內的條件與動作 |
  | 產生器或協程以 `yield`／`await` 保存進度 | 以暫停點描述狀態；程式碼未命名者不自行命名 |

+ 理由 : 分散的欄位更新使生命週期隱含在細節中；還原為轉移後才能檢視完整路徑與終止條件。
+ 範例 :
  ```python
  from dataclasses import dataclass


  @dataclass
  class Article:
      submitted: bool = False
      approved: bool = False
      reject_count: int = 0

      def review(self, passed: bool) -> None:
          if not self.submitted or self.approved:
              return
          if passed:
              self.approved = True
              return
          self.reject_count += 1
          if self.reject_count >= 3:
              self.submitted = False
  ```
  - 拒絕執行的條件 : 文章未送審或已核准時直接返回 `None`，不改變任何欄位。
  - 主流程 : 依審查結果推進文章的審查狀態。

    | 起始狀態 | 觸發條件 | 目標狀態 | 〔副作用〕就地修改文章物件 |
    | --- | --- | --- | --- |
    | `submitted=True` 且 `approved=False` | 審查通過 | `submitted=True` 且 `approved=True` | 更新 `approved` |
    | `submitted=True` 且 `approved=False` | 審查未通過，累計未通過少於 3 次 | 維持原狀態 | 未通過次數加 1 |
    | `submitted=True` 且 `approved=False` | 審查未通過，累計未通過達 3 次 | `submitted=False` 且 `approved=False` | 未通過次數加 1，更新 `submitted` |
    | `submitted=False` 或 `approved=True` | 任何審查結果 | 維持原狀態 | 無 |

  - 失敗反應 : 降級處理：無；重試：無；補償：無；向上拋出：無。拒絕執行與正常完成皆回傳 `None`，呼叫端無法由回傳值區分。
  - 邊界行為 : 未通過次數不會歸零，達 3 次後若重新送審，再一次未通過即退回 `submitted=False`（依據：`review()` 未重設 `reject_count`）。
+ 反例 : 「將 `reject_count` 加一，若大於等於 3 則把 `submitted` 設為 `False`。」——逐行複述賦值，未還原為狀態轉移。

### SM-2.3 副作用與純粹性隔離（Side-Effect Isolation）（NON-NEGOTIABLE）

+ 要求 :
  - 摘要必須嚴格區分純粹的記憶體運算與副作用；未產生外部狀態變更的運算，不得標註為副作用。
  - 所有外部狀態變更，包含名稱與註解未揭露的狀態修改，必須以 `〔副作用〕` 標記獨立列出，或標記於所屬的步驟與表格欄位；不得遺漏，也不得混入一般敘述而不加區辨（合併 SM-2.3、SM-5.1）。
  - 必須逐一辨識下列類別 :
    - 資料庫的寫入、更新或刪除，並須標示交易邊界。
    - 外部 API 呼叫、訊息佇列事件發布或檔案 I/O。
    - 全域變數、快取或傳入參考物件的就地修改。
  - 副作用經由被呼叫的函式間接發生時，同樣必須標註；無法確認被呼叫函式是否產生副作用時，必須標示 `〔未確認〕` 並寫明原因，不得標示為純粹運算（合併 SM-2.3、SM-5.4）。
  - 日誌、指標與追蹤等基礎設施程式碼產生的外部狀態變更，同樣必須標註；應與核心業務的副作用分開列出（合併 SM-2.3、SM-4.3）。
  - 不因副作用的規模或發生頻率而豁免。
+ 辨識與表述 : Python 的參數傳遞共用同一物件，函式內對可變物件的修改呼叫端可見；重新指派參數名稱則不影響呼叫端。

  | Python 寫法 | 摘要的表述 |
  | --- | --- |
  | 對參數呼叫 `append()`、`update()`、`sort()`、`pop()`、`setdefault()`、`clear()`，或 `param[k] = v`、`del param[k]`、`param.attr = v` | 〔副作用〕就地修改傳入的…… |
  | `param += [...]`、`param \|= {...}` | 參數為 `list`、`set`、`dict` 時為就地修改；為 `int`、`str`、`tuple` 時為重新指派，不是副作用 |
  | 修改 `self` 的屬性、`global`、`nonlocal`、類別屬性、模組層級的可變物件 | 〔副作用〕修改物件狀態、全域變數或外層變數；`__init__` 初始化新建物件自身的欄位屬於建構，不標註 |
  | 可變的預設參數（`def f(items=[])`）且函式內修改 | 〔副作用〕預設物件於函式定義時建立一次，修改跨呼叫累積 |
  | `functools.lru_cache`、`functools.cached_property` | 〔副作用〕寫入快取；命中快取時不執行函式本體，本體內的副作用也不發生 |
  | `sqlite3` 的 `with conn:` | 標示為交易邊界：正常離開時提交，發生例外時回滾，不關閉連線 |
  | `sqlite3` 執行寫入後未見 `commit()` | 寫明此範圍內未提交 |
  | `open()`、`Path.read_text()`、`Path.write_text()`、`shutil`、`os.remove()`、`print()` | 〔副作用〕檔案或標準輸出 I/O，標示讀取、覆寫（`"w"`）、附加（`"a"`）或刪除 |
  | `urllib.request`、`http.client`、`socket`、`smtplib`、`subprocess` | 〔副作用〕外部呼叫，標示對象與送出的內容 |
  | `os.environ[...] = ...`、`os.chdir()`、`sys.path` 的修改 | 〔副作用〕修改程序層級的狀態 |
  | `with contextlib.chdir(path):` | 〔副作用〕於區塊內變更整個程序的工作目錄，離開時還原，包含發生例外時 |
  | 模組層級直接執行的陳述式 | 〔副作用〕於首次匯入模組時發生 |
  | 產生器函式內的副作用 | 標示於迭代時發生，未走訪則不發生 |
  | `sorted()`、`reversed()`、`copy.deepcopy()`、推導式，以及對函式內新建物件的修改 | 純粹運算，不標註；其中的回呼或迭代來源另行判斷 |

+ 理由 : 外部狀態變更的影響超出函式本身；未標註時，讀者會誤判為可安全重複呼叫或任意調整順序。
+ 範例 :
  ```python
  import sqlite3


  def redeem(conn: sqlite3.Connection, member_id: int, cart: list[CartItem]) -> int:
      points = sum(item.points for item in cart)
      with conn:
          conn.execute(
              "UPDATE members SET points = points - ? WHERE id = ?", (points, member_id)
          )
          conn.execute(
              "INSERT INTO redemptions (member_id, points) VALUES (?, ?)", (member_id, points)
          )
      cart.clear()
      return points
  ```
  - 意圖 : 以會員點數兌換購物車內的品項。
  - 主流程 :
    1. 由購物車 `list[CartItem]` 加總兌換所需點數 `int`（純粹運算）。
    2. 〔副作用〕於同一交易內扣減 `members` 資料表的會員點數，並於 `redemptions` 資料表新增兌換紀錄；離開 `with conn:` 時提交。
    3. 〔副作用〕交易提交後，就地清空傳入的購物車 `cart`。
    4. 回傳本次扣除的點數。
  - 失敗反應 : 降級處理：無；重試：無；補償：`with conn:` 區塊內發生例外時回滾扣點與兌換紀錄；向上拋出：資料庫錯誤（`sqlite3.Error`）於回滾後繼續向上拋出，此時購物車未清空；其他例外未攔截。
  - 隱含假設 :
    - 會員點數足夠（依據：扣減前未檢查餘額）。
    - 會員存在；不存在時扣減影響 0 筆且不報錯，仍會新增兌換紀錄（依據：未檢查 `rowcount`）。〔未確認〕資料表是否有約束條件會拒絕上述兩種情形，結構定義不在此範圍。
    - 連線採用預設的 `isolation_level`，且進入時沒有未提交的變更；否則交易邊界不同（依據：函式未檢查連線狀態）。
+ 反例 : 「計算點數、更新資料庫後回傳點數。」——未標註副作用與交易邊界，並遺漏購物車被就地清空。

## 控制流與邊界條件

### SM-3.1 守衛條件與主路徑分離（Guard Clauses vs. Happy Path Separation）

+ 要求 :
  - 摘要函式時，應先將早返回與前置驗證歸納為「拒絕執行的條件」，再集中描述主流程；不應依巢狀分支層次逐層轉述。
  - 每一條拒絕執行的條件應寫出觸發條件與對應的結果（返回值、拋出的例外或直接結束）。
  - 以外層條件包覆主流程而未使用早返回時，應將外層條件反轉為拒絕執行的條件後再歸納。
  - 主流程應依執行順序以業務步驟陳述，不應夾帶已歸納的前置驗證。
  - 依業務狀態分派的分支屬於主流程，不應歸為拒絕執行的條件；函式不含前置驗證時，直接描述主流程。
+ 辨識與表述 :

  | Python 寫法 | 摘要的表述 |
  | --- | --- |
  | 函式開頭的 `if ...: return`、`if ...: raise` | 「……時返回……」「……時拋出……」；單獨的 `return` 寫為返回 `None` |
  | 迴圈內的 `if ...: continue` | 「略過……的項目」，屬於單一項目的拒絕條件，不寫成整個函式的拒絕條件 |
  | `if not x` | 依型別寫出涵蓋的值：`None`、`0`、空字串或空容器；不只寫「為空」 |
  | `assert` | 「以斷言檢查……」；以 `python -O` 執行時不生效，不應寫成必然執行的驗證 |
  | `try: value = int(text)` 搭配 `except ValueError: return` | 以例外表達的前置驗證，寫為「……無法轉為整數時返回……」 |
  | 包覆函式的裝飾器先行檢查 | 裝飾器的原始碼在範圍內時，列為拒絕執行的條件 |

+ 理由 : 拒絕執行的條件與主流程分開陳述後，「何時不執行」與「執行時做什麼」可分別閱讀。
+ 範例 :
  ```python
  def withdraw(account: Account | None, amount: int) -> int:
      if account is not None:
          if amount > 0:
              if account.balance >= amount:
                  account.balance -= amount
                  return account.balance
              raise InsufficientFundsError(account.account_id)
          raise ValueError("amount must be positive")
      return 0
  ```
  - 拒絕執行的條件，依檢查順序 :
    1. 帳戶為 `None` 時返回 0。
    2. 提款金額不大於 0 時拋出 `ValueError`。
    3. 帳戶餘額低於提款金額時拋出 `InsufficientFundsError`。
  - 主流程 : 〔副作用〕就地修改傳入的帳戶 `Account`，自餘額扣除提款金額；回傳扣款後的餘額 `int`。
  - 失敗反應 : 降級處理：帳戶為 `None` 時以 0 代替餘額，不報錯；重試：無；補償：無；向上拋出：上述 `ValueError` 與 `InsufficientFundsError`。
  - 邊界行為 : 返回 0 可能代表帳戶不存在，也可能代表提款後餘額為 0，呼叫端無法區分（依據：`return 0` 與 `return account.balance`）。
+ 反例 : 「若帳戶存在，則檢查金額是否大於 0；若大於 0，再檢查餘額是否足夠；若足夠則扣款，否則拋出錯誤……」——依巢狀層次逐層轉述。

### SM-3.2 布林邏輯正規化與業務規則還原（Boolean Predicate De-Morgan & Simplification）

+ 要求 :
  - 摘要條件式時，應將複雜、多重否定或位元運算的條件式還原為正面、符合直覺的業務規則描述，不應逐字轉述運算子。
  - 應先釐清結合關係，再以德摩根定律展開否定，最後轉寫為正面敘述。
  - 還原後的敘述應與原條件式邏輯等價，不應為求通順而省略或合併條件。
  - 條件式已是單一、正面的判斷時，依原意直述。
  - 旗標或常數的業務意義無法確認時，依 SM-5.4 處理。
+ 辨識與表述 : 結合順序由高至低為位元運算 `&`、`^`、`|`，比較運算（含 `in`、`is`），`not`，`and`，`or`。

  | Python 寫法 | 摘要的表述 |
  | --- | --- |
  | `not a == b`、`not x in y` | `not` 作用於整個比較，寫為「不等於」「不在……之中」 |
  | `low <= x < high` | 「介於 `low`（含）與 `high`（不含）之間」 |
  | `not any(...)`、`not all(...)` | 「沒有任何……」「至少有一個……不……」；空集合時 `any()` 為假、`all()` 為真 |
  | `flags & Permission.EDIT` | 「具備編輯權限」；遮罩含多個位元時，真值只代表具備其中任一位元 |
  | `flags & MASK == MASK` | `&` 先於比較結合，寫為「具備 `MASK` 的所有旗標」 |
  | `x or default`、`a and b` 作為值使用 | 結果是運算元本身；`x or default` 寫為「`x` 為 `None`、0 或空值時採用預設值」 |
  | `x is None` 與 `not x` | 前者只指 `None`，後者涵蓋所有假值，兩者不應互換描述 |

+ 理由 : 逐字轉述保留了閱讀障礙，也容易誤讀條件的結合關係。
+ 範例 :
  ```python
  def can_publish(user: User, post: Post) -> bool:
      return not (
          post.locked
          or not user.permissions & Permission.EDIT
          and user.user_id != post.author_id
      )
  ```
  - 規則 : 僅限文章未鎖定，且使用者具備編輯權限或為文章作者本人時，可以發布。
  - 資料形態 : 使用者 `User` 與文章 `Post` → 依上述規則判斷 → 布林值，可發布為 `True`。
  - 副作用 : 無，純粹運算。
+ 反例 :
  - 「當不是『文章鎖定，或沒有編輯權限且不是作者』時可以發布。」——逐字轉述運算子。
  - 「僅限文章未鎖定、具備編輯權限且為作者本人時可以發布。」——將「或」寫成「且」，與原條件式不等價。

### SM-3.3 異常路徑與容錯語意解讀（Exception & Fallback Semantics）（NON-NEGOTIABLE）

+ 要求 :
  - 摘要不得僅說明正常情況，必須逐一回答下列問題；不存在某類處理時，必須明確寫出「無」 :
    - 降級處理 : 哪些錯誤會被攔截並降級？須寫出錯誤類型，以及採用的預設值或替代行為；攔截後未做任何處理即繼續執行者，須寫明為靜默忽略。
    - 重試與補償 : 哪些錯誤會觸發重試或補償交易？須寫出觸發條件；程式碼有定義時，一併寫出次數、間隔，以及補償或回滾的範圍。
    - 向上拋出 : 哪些例外會中斷流程並向上拋出？須寫出例外類型，包含未被攔截而向上傳遞的例外。
  - 失敗時的反應須寫出具體行為，不得以「處理錯誤」「做例外處理」等籠統字眼帶過。
  - 適用於所有含失敗處理的程式碼，包含 `try`、`raise` 等例外機制，以及以回傳值表示失敗的寫法（`None`、`False`、錯誤碼或 `(value, error)`）。
  - 須以被摘要的範圍為準，範圍外的處理不得臆測。
+ 辨識與表述 :

  | Python 寫法 | 摘要的表述 |
  | --- | --- |
  | `except X: pass`、`contextlib.suppress(X)` | 靜默忽略 `X`；`suppress` 區塊內例外之後的陳述式不會執行 |
  | `except X: return default` | 降級處理：發生 `X` 時採用…… |
  | `dict.get(k, d)`、`getattr(o, n, d)`、`next(it, d)` | 降級處理：不存在時採用預設值，不拋出例外 |
  | `except Exception`、`except:` | 前者不攔截 `KeyboardInterrupt`、`SystemExit`、`asyncio.CancelledError`，但會攔截整個 `ExceptionGroup`；後者攔截所有例外，須寫明 |
  | `raise`、`raise Y from e` | 前者將原例外繼續向上拋出；後者轉換為 `Y` 並保留原因 |
  | `e.add_note(...)` 後接 `raise` | 向上拋出：為原例外附加說明文字，例外類型不變；未再拋出者仍依攔截後的行為描述 |
  | `raise ExceptionGroup(msg, errors)` | 向上拋出：將多個例外合併為一個群組，寫出群組內的例外類型；一般的 `except ValueError` 不會攔截群組內的 `ValueError` |
  | `except* X` | 只處理群組內屬於 `X` 的例外，寫出其降級行為；其餘例外仍以群組向上拋出。同一群組可依序觸發多個 `except*`；單獨拋出的 `X` 也會被攔截，並以群組形式綁定至 `as` 的名稱 |
  | `finally` | 無論成敗皆執行；其中有 `return`、`break` 或 `continue` 時，須寫明會丟棄進行中的例外 |
  | `try` 的 `else` | 僅於未發生例外時執行，其中的例外不受同一組 `except` 攔截 |
  | `__exit__()` 回傳真值 | 該上下文管理器吞下區塊內的例外，寫為靜默忽略或其降級行為 |
  | 迴圈包覆 `try`，搭配 `continue` 或 `time.sleep()` | 重試：寫出總嘗試次數、間隔與次數用盡後的行為 |
  | `with conn:`（`sqlite3`）、`conn.rollback()` | 補償：回滾的範圍；例外於回滾後仍向上拋出 |
  | `Executor.submit()`、`asyncio.create_task()`（不含 `TaskGroup.create_task()`） | 例外保存於 `Future`／`Task`；未取用結果時，須寫明例外不會傳遞至呼叫端 |
  | `asyncio.gather(..., return_exceptions=True)` | 例外成為結果清單的元素，不向上拋出；未指定時，第一個例外向上拋出，其餘工作不因此取消 |
  | `async with asyncio.TaskGroup()` | 任一工作以 `asyncio.CancelledError` 以外的例外失敗時，取消其餘未完成的工作並等待全部結束，再以 `ExceptionGroup` 向上拋出，即使只有一個工作失敗也是群組；含有非 `Exception` 子類別的例外時為 `BaseExceptionGroup`，`KeyboardInterrupt` 與 `SystemExit` 則直接拋出 |
  | `async with asyncio.timeout(s)` | 逾時時取消區塊內的執行，離開區塊時拋出 `TimeoutError`；只有區塊外的 `except TimeoutError` 能攔截。`s` 為 `None` 時不限時 |
  | `except TimeoutError` | `asyncio.TimeoutError`、`concurrent.futures.TimeoutError` 與 `socket.timeout` 皆為內建 `TimeoutError` 的別名，同樣被攔截；`TimeoutError` 是 `OSError` 的子類別，`except OSError` 也會攔截 |

+ 理由 : 例外處理往往隱藏關鍵的業務規則；只描述正常路徑，會使讀者誤判系統在失敗時的行為。
+ 範例 :
  ```python
  import json
  import time
  from pathlib import Path


  def load_settings(path: Path, attempts: int = 3) -> dict[str, object]:
      for _ in range(attempts):
          try:
              return json.loads(path.read_text(encoding="utf-8"))
          except FileNotFoundError:
              return {}
          except PermissionError:
              time.sleep(0.5)
      raise RuntimeError(f"cannot read {path}")
  ```
  - 正常路徑 : 〔副作用〕讀取指定路徑的 UTF-8 設定檔（檔案 I/O，讀取）；將 JSON 內容解析為設定 `dict` 後回傳。
  - 降級處理 : 檔案不存在（`FileNotFoundError`）時，回傳空設定 `{}`。
  - 重試 : 權限不足（`PermissionError`）時，等待 0.5 秒後再次讀取，總嘗試次數為 `attempts`，預設 3 次；最後一次失敗後也會等待 0.5 秒。
  - 補償 : 無。
  - 向上拋出 : 嘗試次數用盡時拋出 `RuntimeError`，不附帶原本的 `PermissionError`；JSON 格式錯誤（`json.JSONDecodeError`）、編碼錯誤（`UnicodeDecodeError`）與其他 `OSError` 未攔截，直接向上傳遞，不重試。
  - 隱含假設與邊界行為 :
    - 假設 JSON 最外層為物件；為陣列等其他型別時照樣回傳，與宣告的回傳型別不符（依據：未檢查 `json.loads()` 的結果）。
    - `attempts` 不大於 0 時不讀取檔案，直接拋出 `RuntimeError`（依據：`range(attempts)` 為空）。
+ 範例（例外群組） : `Channel.send()` 是定義於未提供模組的協程函式。
  ```python
  import asyncio


  async def notify_all(channels: list[Channel], text: str) -> bool:
      delivered = True
      try:
          async with asyncio.TaskGroup() as group:
              for channel in channels:
                  group.create_task(channel.send(text))
      except* ConnectionError:
          delivered = False
      return delivered
  ```
  - 正常路徑 : 透過 `asyncio.TaskGroup` 並行地將文字交給各通知管道傳送，等待全部結束後回傳 `True`；管道清單為空時同樣回傳 `True`。
  - 副作用 : 〔未確認〕`Channel.send()` 的副作用，原始碼不在此範圍；`notify_all` 本身只修改區域變數。
  - 降級處理 : 有傳送發生 `ConnectionError`（含其子類別）時，取消其餘未完成的傳送並等待全部結束；沒有其他類型的例外時回傳 `False`。
  - 重試 : 無。
  - 補償 : 無；此範圍內沒有撤回已完成傳送的處理。
  - 向上拋出 : 傳送發生 `ConnectionError` 以外的 `Exception` 子類別時，同樣取消其餘傳送，並以 `ExceptionGroup` 向上拋出，群組不含已被攔截的 `ConnectionError`；其他例外未攔截。〔未確認〕`Channel.send()` 實際拋出的例外類型，原始碼不在此範圍。
  - 邊界行為 : 回傳 `False` 時，其餘管道可能已完成傳送，也可能被取消，呼叫端無法由回傳值得知各管道的結果（依據：`except*` 區塊只設定 `delivered`）。
+ 反例 : 「讀取設定檔並回傳設定，失敗時會重試並處理錯誤。」——遺漏重試的條件與次數、檔案不存在時的降級結果，以及向上拋出的例外。

### SM-3.4 隱含假設與邊界行為識別（Implicit Assumptions & Edge Cases）

+ 要求 :
  - 摘要應從程式碼細節反向推導隱含的前提假設，以明確的敘述列出，並註明所依據的程式碼細節；找不到依據的推測不應列入。
  - 程式碼未檢查但依賴的條件列為隱含假設；以不報錯的方式改變結果者（靜默忽略、捨去、強制轉換）列為邊界行為；已檢查並拒絕的情形依 SM-3.1 歸納，不重複列出。
  - 應優先檢視輸入的順序或結構前提、空值的處理、數值運算的截斷與精度、時間與時區的轉換。
+ 辨識與表述 :

  | 類別 | Python 寫法 | 摘要應指出的行為 |
  | --- | --- | --- |
  | 順序與結構 | `bisect`、`heapq.heappop()` | 假設輸入已排序或已是堆積，不檢查 |
  | 順序與結構 | `itertools.groupby()` | 只合併相鄰的相同鍵，假設輸入已依該鍵排序 |
  | 順序與結構 | `zip()` | 長度不同時靜默捨棄較長者的多餘項目；`strict=True` 時拋出 `ValueError` |
  | 順序與結構 | `dict` 以重複的鍵建立、`set()` | 後者覆蓋前者；`set` 移除重複且不保證順序 |
  | 順序與結構 | `match` 沒有相符的 `case` | 不執行任何分支，也不報錯；以 `case _: assert_never(x)`（`typing`）收尾時，執行到該分支會拋出 `AssertionError`，不受 `python -O` 影響 |
  | 空值 | `items[0]`、`max(items)`、除以 `len(items)` | 假設不為空；為空時分別拋出 `IndexError`、`ValueError`、`ZeroDivisionError` |
  | 空值 | `if x:` 用於判斷是否有值 | `0`、空字串與空容器和 `None` 同樣視為無值 |
  | 數值 | `//`、`int()` | 前者向負無限大取整，後者向零捨去；負數時結果不同 |
  | 數值 | `round()` | 恰為中間值時取最接近的偶數 |
  | 數值 | `float` 運算、`Decimal(float)` | 二進位近似值的誤差；`Decimal(float)` 保留該近似值 |
  | 字串轉換 | `enum` 成員用於 `str()` 或 f-string | `StrEnum`、`IntEnum` 得到成員的值；`class X(str, Enum)` 未自訂 `__str__()`、`__format__()` 時得到 `X.MEMBER` 形式的名稱 |
  | 時間 | `datetime.now()`、`datetime.utcnow()` | 皆不帶時區資訊；前者為系統本地時間，後者為 UTC 時間；`datetime.now(UTC)` 則帶 UTC 時區（`datetime.UTC` 為 `timezone.utc` 的別名） |
  | 時間 | 對不帶時區的值呼叫 `astimezone()`、`timestamp()` | 假設該值為系統本地時間 |
  | 時間 | 帶時區與不帶時區的值相減或比較大小 | 拋出 `TypeError` |
  | 時間 | `datetime.fromisoformat()` | 接受多數 ISO 8601 格式，無法解析時拋出 `ValueError`；`Z` 結尾得到帶 UTC 時區的值，沒有時差標示時得到不帶時區的值，只有日期時補為當日 0 時 |

+ 理由 : 未寫出的假設，在輸入改變時成為不易察覺的錯誤來源。
+ 範例 : 程式碼包含待揭露的缺陷，未結束的項目不計入等待時間，卻計入平均的分母。
  ```python
  from datetime import datetime


  def average_wait(starts: list[str], ends: list[str | None]) -> int:
      seconds = 0
      for start, end in zip(starts, ends):
          if end is None:
              continue
          waited = datetime.fromisoformat(end) - datetime.fromisoformat(start)
          seconds += int(waited.total_seconds())
      return seconds // len(starts)
  ```
  - 意圖 : 由成對的開始與結束時間字串 `list[str]`，計算平均等待秒數 `int`。
  - 主流程 :
    1. 將各組時間字串轉為 `datetime`，相減得出等待秒數；略過結束時間為 `None` 的項目。
    2. 加總等待秒數，除以開始時間的筆數後回傳。
  - 副作用 : 無，純粹運算。
  - 向上拋出 : 時間格式不符時為 `ValueError`，同組時間只有一方帶時區時為 `TypeError`，開始時間清單為空時為 `ZeroDivisionError`；其他例外未攔截。
  - 隱含假設 :
    - 開始時間清單不為空（依據：未檢查 `len(starts)`）。
    - 結束時間不早於開始時間；否則以負的秒數計入（依據：未檢查相減結果）。
  - 邊界行為 :
    - 結束時間為 `None` 的項目被略過，但分母仍計入，平均值因此偏低（依據：`continue` 與 `len(starts)`）。
    - 兩清單長度不同時，多餘的項目不計算且不報錯；多餘的開始時間仍計入分母（依據：`zip()` 未指定 `strict`）。
    - 每筆等待時間向零捨去小數秒，平均值再向負無限大取整（依據：`int()` 與 `//`）。
+ 反例 : 「計算平均等待秒數。」——未指出略過的項目仍計入分母、長度不同時的捨棄，以及空清單時的例外。

## 模式與慣用法

### SM-4.1 設計模式反向識別（Reverse Design Pattern Mapping）

+ 要求 :
  - 識別出設計模式時，應以模式名稱摘要其結構，並列中文名稱與英文原名，其後接該結構在此處承擔的用途；避免只留下模式名稱。
  - 不應逐一展開每個子類別的呼叫細節；各實作的副作用與例外不屬於可省略的呼叫細節，仍必須依 SM-2.3 與 SM-3.3 寫出。
  - 模式的識別應依據程式碼呈現的結構，避免僅憑類別或檔案命名推定；不得僅憑函式名稱或註解推定（合併 SM-4.1、SM-5.1，後半依 SM-5.1 為 NON-NEGOTIABLE）。
  - 未識別出設計模式時，不應附會模式名稱。
+ 辨識與表述 : Python 的共同介面可由 `abc.ABC`、`typing.Protocol` 或只以相同方法名稱（鴨子型別）構成；函式與類別皆為一等物件，模式不一定以類別階層呈現。

  | Python 結構 | 摘要使用的名稱 |
  | --- | --- |
  | 可互換的函式或同介面物件，經參數或 `dict` 對照表於執行期選用 | 策略模式（Strategy Pattern） |
  | 物件持有狀態物件並委派行為，於內部依轉移規則替換該物件 | 狀態模式（State Pattern） |
  | 基底類別的具體方法依固定順序呼叫 `@abstractmethod` 或可覆寫的掛鉤 | 模板方法模式（Template Method Pattern） |
  | 基底類別呼叫由子類別覆寫的建立方法 | 工廠方法模式（Factory Method Pattern） |
  | 回傳 `cls(...)` 的 `@classmethod` 替代建構子 | 靜態工廠方法（Static Factory Method），不稱為工廠方法模式 |
  | 依參數自對照表或分支選出類別並建立實例 | 簡單工廠 |
  | 具名設定方法回傳 `self`，最後以 `build()` 產生物件 | 建造者模式（Builder Pattern） |
  | `__new__()` 保存並固定回傳同一實例 | 單例模式（Singleton Pattern）；`__init__()` 有定義時，每次呼叫類別仍會執行 |
  | 模組層級的實例，或以 `lru_cache` 快取的無參數建立函式 | 「程序內共用的實例」；類別本身未限制實例數量，不稱為單例模式 |
  | 持有同介面物件，於轉送前後增添行為 | 裝飾者模式（Decorator Pattern） |
  | 以 `@` 套用並回傳包裝函式的裝飾器語法 | 說明附加的行為；只有包裝後仍維持相同介面並轉送呼叫時，才稱為裝飾者模式；僅登錄或標記函式者不是 |
  | 以 `__getattr__()` 等方式轉送，並控制建立時機、權限或快取 | 代理模式（Proxy Pattern） |
  | 持有介面不同的物件，將呼叫轉譯為使用端所需的介面 | 轉接器模式（Adapter Pattern） |
  | 登錄回呼清單，狀態改變時逐一呼叫 | 觀察者模式（Observer Pattern） |
  | 將請求封裝為物件、閉包或 `functools.partial`，儲存後於其他時機執行 | 命令模式（Command Pattern） |

+ 理由 : 模式名稱是概括結構的精煉術語，可取代冗長的流程描述。
+ 範例 : `to_csv`、`to_json`、`to_xml` 定義於未提供的模組。
  ```python
  from collections.abc import Callable

  _EXPORTERS: dict[str, Callable[[Report], str]] = {
      "csv": to_csv,
      "json": to_json,
      "xml": to_xml,
  }


  def export(report: Report, fmt: str) -> str:
      return _EXPORTERS[fmt](report)
  ```
  - 結構 : 採用策略模式（Strategy Pattern），以函式作為策略，依格式代碼（`csv`、`json`、`xml`）於執行期選擇報表的匯出方式。
  - 資料形態 : 報表 `Report` 與格式代碼 → 經選定的匯出函式轉換 → 字串（依型別註記）。
  - 副作用 : `export` 本身無。〔未確認〕各匯出函式是否產生副作用及其輸出內容，原始碼不在此範圍。
  - 向上拋出 : 格式代碼不在對照表時為 `KeyError`；匯出函式的例外未攔截，直接向上傳遞，類型〔未確認〕，原始碼不在此範圍。
+ 反例 : 「格式為 `csv` 時呼叫 `to_csv`；為 `json` 時呼叫 `to_json`；為 `xml` 時呼叫 `to_xml`。」——逐一展開呼叫細節，未以模式名稱摘要結構。

### SM-4.2 語言慣用法與並發原語抽象（Language Idioms & Concurrency Primitives）

+ 要求 :
  - 遇到底層同步與資源管理語法時，應解讀為其所達成的工程目的，不應僅複述操作步驟。
  - 敘述應指出受保障的對象與所保障的性質，並保留原語名稱作為手段；語法所防止的後果能從程式碼判斷時，一併寫出。
  - 上下文無法支撐的目的不應寫入摘要；只陳述可確認的保障，並以 `〔未確認〕` 標示用途不明（合併 SM-4.2、SM-5.4）。
+ 辨識與表述 :

  | Python 寫法 | 摘要的表述 |
  | --- | --- |
  | `threading.Lock`、`threading.RLock` | 「透過互斥鎖確保……的原子性」，範圍限於同一程序的執行緒；`RLock` 允許同一執行緒重複取得 |
  | `multiprocessing.Lock` | 範圍為共用該鎖的多個程序 |
  | `asyncio.Lock` | 範圍為同一事件迴圈的協程，不保護多執行緒 |
  | `threading.Semaphore`、`asyncio.Semaphore` | 「將同時進行的……限制為 N 個」 |
  | `queue.Queue`、`asyncio.Queue` | 對應 Channel 傳遞：「以佇列在生產者與消費者之間傳遞……」；設有 `maxsize` 時，寫明佇列滿時生產者等待 |
  | `threading.Event`、`threading.Condition` | 「等待……成立後才繼續」 |
  | `threading.Barrier`、`asyncio.Barrier` | 「等待 N 個……皆到達後才一起繼續」；前者用於執行緒，後者用於同一事件迴圈的協程 |
  | 以鎖包覆「檢查後更新」 | 對應 CAS 的用途：Python 標準函式庫未提供 CAS 原語，以鎖保障檢查與更新不被插入 |
  | `with` 搭配檔案、連線或 `contextlib.contextmanager` | 對應 `try-with-resources`／RAII：「確保……於離開時釋放，包含發生例外時」 |
  | `try`／`finally` 釋放資源 | 同上，並寫出釋放的對象 |
  | `with ThreadPoolExecutor(...)` | 「以至多 N 個執行緒並行……，並於離開時等待全部完成」 |
  | `async with asyncio.TaskGroup()` | 「並行……，並確保離開區塊前所有工作皆已結束，任一失敗時取消其餘工作」；失敗的結果依 SM-3.3 寫出 |
  | `async with asyncio.timeout(s)` | 「將……的等待時間限制為 s 秒」；逾時的結果依 SM-3.3 寫出 |
  | 寫入暫存檔後 `os.replace()` | 「以替換方式更新檔案，避免讀取端看到寫入一半的內容」 |

  - 未使用鎖的「讀取、計算、寫回」（如 `self.count += 1`），不應以全域直譯器鎖（GIL）為由描述為具有原子性。
+ 理由 : 操作步驟只呈現程式如何執行，工程目的才呈現該語法在此處的作用。
+ 範例 :
  ```python
  import threading


  class SeatPool:
      def __init__(self, seats: int) -> None:
          self._seats = seats
          self._lock = threading.Lock()

      def reserve(self) -> bool:
          with self._lock:
              if self._seats == 0:
                  return False
              self._seats -= 1
              return True
  ```
  - 工程目的 : 透過互斥鎖 `threading.Lock` 確保同一程序的多執行緒環境下，剩餘座位檢查與扣減的原子性，防止多個執行緒重複取得最後一個座位。
  - 拒絕執行的條件 : 剩餘座位為 0 時返回 `False`。
  - 主流程 : 〔副作用〕就地修改座位池物件，將剩餘座位數減 1；回傳 `True` 表示保留成功。
  - 失敗反應 : 降級處理：無剩餘座位時以 `False` 表示失敗，不拋出例外；重試：無；補償：無；向上拋出：未主動拋出例外，也未攔截任何例外。
  - 隱含假設 : 初始座位數不為負；為負時每次保留皆會成功（依據：只檢查 `== 0`，建構時未驗證 `seats`）。
+ 反例 : 「先取得 `_lock`，檢查 `_seats`，減一後釋放鎖。」——僅複述操作步驟，未說明工程目的。

### SM-4.3 橫切關注點過濾（Cross-Cutting Concerns Filtering）

+ 要求 :
  - 摘要核心業務邏輯時，應將日誌、效能指標、分散式追蹤等非業務性基礎設施程式碼與核心業務規則區隔；核心規則的敘述中不應穿插這些步驟。
  - 需要提及時，應與核心業務規則分開陳述；其產生的副作用依 SM-2.3 標註，不因區隔而省略。
  - 摘要對象本身即是基礎設施時，這些程式碼即是主線，不在區隔範圍。
  - 底層同步與資源管理語法不屬於區隔對象，依 SM-4.2 解讀。
+ 辨識與表述 :

  | Python 寫法 | 摘要的處理 |
  | --- | --- |
  | `logging` 的呼叫、`warnings.warn()`、除錯用的 `print()` | 移出主線，另列於基礎設施 |
  | `time.perf_counter()`、`time.monotonic()` 只用於計算耗時 | 視為效能指標；用於判斷逾時者屬於主流程 |
  | `contextvars.ContextVar` 傳遞追蹤識別碼、`tracemalloc`、`cProfile` | 視為追蹤或剖析 |
  | 只負責記錄或計時的裝飾器與上下文管理器 | 移出主線；同時改變回傳值、重試或攔截例外者屬於主流程 |
  | `logger.exception()` 位於 `except` 區塊 | 記錄動作移出主線；該例外被吞下或再次拋出仍依 SM-3.3 寫出 |

+ 理由 : 避免基礎設施步驟干擾主線邏輯的閱讀。
+ 範例 :
  ```python
  import logging
  import time

  logger = logging.getLogger(__name__)


  def approve_loan(income: int, debt: int) -> bool:
      started = time.perf_counter()
      logger.info("evaluating loan")
      approved = debt * 10 <= income * 4
      logger.info("approved=%s elapsed=%.3f", approved, time.perf_counter() - started)
      return approved
  ```
  - 核心業務規則 : 由收入與負債（皆為 `int`）判斷貸款是否核准，負債不超過收入的 40% 時核准，回傳布林值；規則本身為純粹運算。〔未確認〕40% 的訂定依據，程式碼只有數值 10 與 4。
  - 基礎設施 : 〔副作用〕透過 `logging` 送出兩筆 INFO 日誌，內容為評估開始、核准結果與耗時。〔未確認〕日誌是否輸出及其目的地，由此範圍外的 `logging` 設定決定。
  - 隱含假設 : 收入與負債不為負；兩者皆為 0 時會核准（依據：未檢查輸入範圍，比較含等號）。
+ 反例 : 「記錄開始時間、寫入評估日誌、比較負債與收入、寫入結果與耗時日誌、回傳結果。」——基礎設施步驟與業務規則交織。

## 忠實度與表達

### SM-5.1 嚴格忠於實作（Code Grounding / No Hallucination）（NON-NEGOTIABLE）

+ 要求 :
  - 摘要必須 100% 基於程式碼實際行為。
  - 函式名稱或註解與實際邏輯不符時，必須如實揭露實際行為，並明確指出兩者的矛盾。
  - 不得僅憑函式名稱或註解推測功能；名稱與註解只能作為理解意圖的線索。
  - 隱藏的狀態修改必須寫入摘要，標註方式見 SM-2.3。
+ 辨識與表述 :

  | Python 的線索 | 須核對的實作 |
  | --- | --- |
  | docstring、`#` 註解 | 逐項與函式本體比對；不符時寫為「docstring 稱……，實際……」 |
  | 型別註記 | 執行期不強制；實際可能回傳註記以外的值時（如註記 `-> User` 卻有分支回傳 `None`），應指出 |
  | `get_`、`is_`、`find_` 等開頭的名稱 | 是否寫入、建立或刪除狀態 |
  | `@property` 與屬性存取 | 讀取屬性是否執行運算或修改狀態 |
  | 運算子與內建語法（`==`、`in`、`+=`、`with`） | 類別是否以 `__eq__()`、`__contains__()`、`__iadd__()`、`__exit__()` 等特殊方法改變其行為 |
  | 被裝飾的函式 | 實際行為為裝飾後的結果；裝飾器原始碼不在範圍內時依 SM-5.4 標註 |
  | 遮蔽內建名稱（如自訂 `open`、`sum`）與 `import ... as` | 以實際綁定的物件為準 |
  | `typing.Final`、全大寫常數、前導底線名稱 | 僅為慣例或型別檢查的標示，不得寫成執行期無法修改或存取 |
  | `typing.LiteralString` | 只供型別檢查，執行期不檢查字串來源；不得據此寫成已防止注入 |

+ 理由 : 名稱與註解可能與實作脫節；以其為依據，會把不符實作的內容當成事實傳給讀者。
+ 範例 : 程式碼包含待揭露的缺陷，名稱與 docstring 皆與行為不符。
  ```python
  def get_profile(profiles: dict[int, dict[str, int]], user_id: int) -> dict[str, int]:
      """唯讀查詢使用者資料。"""
      profile = profiles.setdefault(user_id, {"visits": 0})
      profile["visits"] += 1
      return profile
  ```
  - 實際行為 :
    1. 自使用者資料對照表 `dict` 取得指定使用者的資料；〔副作用〕使用者不存在時，於傳入的對照表 `profiles` 新增一筆造訪次數為 0 的資料。
    2. 〔副作用〕就地將該使用者的造訪次數加 1。
    3. 回傳該使用者的資料 `dict`，與對照表內的為同一物件，呼叫端修改時會影響對照表。
  - 矛盾 : 函式名稱 `get_profile` 與 docstring「唯讀查詢」只反映查詢，實際會新增使用者資料並修改造訪次數。
  - 失敗反應 : 降級處理：使用者不存在時以新增的預設資料代替，不報錯；重試：無；補償：無；向上拋出：既有資料缺少 `visits` 時為 `KeyError`；其他例外未攔截。
  - 隱含假設 : 既有資料皆含 `visits`（依據：直接以 `profile["visits"]` 存取）。
+ 反例 : 「唯讀查詢並回傳使用者資料。」——沿用名稱與 docstring，遺漏新增資料與造訪次數的修改。

### SM-5.2 通用語言對齊（Ubiquitous Language Alignment）

+ 要求 :
  - 摘要應將程式碼中的變數、資料表與欄位名稱映射回領域通用的業務術語，敘述時優先使用業務術語。
  - 映射所用的術語應與 SA-3.3「通用語言」的領域術語（Glossary）一致；不一致時以 SA-3.3 為準。
  - 避免堆砌未經解釋的縮寫變數名或資料庫欄位代碼；於業務術語後附註原始識別名稱，不視為堆砌。
  - 無法確認對應的術語時，依 SM-5.4 標註，不應自行杜撰。
+ 辨識與表述 :

  | Python 中的名稱來源 | 摘要的表述 |
  | --- | --- |
  | `snake_case` 變數、參數與屬性 | 轉為業務術語，首次出現時附註原名，如「顧客代碼（`cust_cd`）」 |
  | `dict` 的字串鍵、`TypedDict` 欄位、CSV 欄名 | 視為欄位名稱，同樣映射 |
  | SQL 字串內的資料表與欄位 | 同樣映射，並附註原名以供追溯 |
  | `Enum` 成員與其值、`Literal` 的值 | 使用成員名稱所代表的狀態；程式碼只有代碼值時，寫出該值；`StrEnum` 以 `auto()` 定義時，值為成員名稱的小寫 |
  | `NewType`、型別別名（`X: TypeAlias = ...`） | 以別名所表達的領域概念指稱，不只寫底層型別 |
  | 單字母迴圈變數、`_` | 不出現於摘要 |

+ 理由 : 以領域術語敘述，業務專家、分析師與工程師才能以同一套詞彙溝通。
+ 範例 :
  ```python
  def calc(tbl_inv: list[dict], cust_cd: str) -> int:
      return sum(r["amt"] for r in tbl_inv if r["cust_cd"] == cust_cd and r["sts"] == "V")
  ```
  - 意圖 : 加總指定顧客代碼（`cust_cd`）名下、狀態碼（`sts`）為 `"V"` 的紀錄金額（`amt`）。
  - 資料形態 : 紀錄清單 `list[dict]`（`tbl_inv`）→ 依顧客代碼與狀態碼篩選 → 金額總和，宣告為 `int`；沒有符合的紀錄時為 0。
  - 〔未確認〕`tbl_inv` 指發票或庫存，以及狀態碼 `"V"` 的業務意義；程式碼沒有對應的定義。
  - 副作用 : 無，純粹運算。
  - 向上拋出 : 紀錄缺少所需欄位時為 `KeyError`；其他例外未攔截。
+ 反例 :
  - 「對 `tbl_inv` 篩選 `cust_cd` 與 `sts` 後加總 `amt`。」——堆砌未經解釋的欄位代碼。
  - 「加總顧客的有效發票金額。」——將無法確認的 `tbl_inv` 與 `"V"` 杜撰為「發票」與「有效」。

### SM-5.3 多模態邏輯呈現（Structured Representation）

+ 要求 :
  - 摘要應依據邏輯特性選擇表達形式，避免將多分支、多狀態或跨元件的邏輯擠成一大段純文字。
  - 線性流程應使用編號步驟；多條件組合規則應使用決策表；跨元件互動應使用循序描述；生命週期演變的狀態轉移表見 SM-2.2。
  - 同一段邏輯具備多種特性時，應依各部分的特性分別選用形式；僅含單一行為、無分支的邏輯使用敘述句。
+ 辨識與表述 :

  | Python 寫法 | 表達形式 |
  | --- | --- |
  | 依序執行的陳述式、`with` 區塊內的連續操作 | 編號步驟 |
  | `match (a, b, c)`、多個條件組合的 `if`／`elif` 鏈、以 `tuple` 為鍵的 `dict` | 決策表；`case` 由上而下比對，表中的每一列應排除已由前面 `case` 處理的組合 |
  | `case ... if guard` | 決策表，將守衛條件列為獨立的條件欄 |
  | 單一 `return` 的布林運算式 | 可還原為一句規則時，依 SM-3.2 以敘述句陳述 |
  | 多個物件之間的方法呼叫、`queue.Queue` 的生產與消費、`await` 其他元件 | 循序描述，列出參與元件與傳遞的訊息 |
  | `asyncio.gather()`、`TaskGroup.create_task()`、`Executor.map()` | 循序描述，標示並行的部分；不應以編號步驟暗示其執行順序 |

+ 理由 : 以對應形式呈現，讀者可逐一核對步驟順序、條件組合與互動。
+ 範例 :
  ```python
  def delivery_fee(is_member: bool, amount: int, is_remote_area: bool) -> int:
      match (is_member, amount >= 1000, is_remote_area):
          case (True, _, False) | (_, True, False):
              return 0
          case (True, True, True):
              return 50
          case (_, _, True):
              return 120
          case _:
              return 80
  ```
  - 意圖 : 依會員身分、訂單金額（`amount`）與是否為偏遠地區，決定配送費 `int`。

    | 會員 | 訂單金額 | 偏遠地區 | 配送費 |
    | --- | --- | --- | --- |
    | 是 | 不限 | 否 | 0 |
    | 否 | 1000 以上（含） | 否 | 0 |
    | 否 | 未滿 1000 | 否 | 80 |
    | 是 | 1000 以上（含） | 是 | 50 |
    | 是 | 未滿 1000 | 是 | 120 |
    | 否 | 不限 | 是 | 120 |

  - 〔未確認〕金額的幣別，程式碼未註明。
  - 副作用 : 無，純粹運算。
  - 隱含假設 : 會員與偏遠地區以 `True`／`False` 傳入；傳入 1 等其他真值時不會符合 `True` 的條件，可能落入費率 80（依據：`match` 對 `True`、`False` 以 `is` 比對）。
+ 反例 : 「會員非偏遠免運，非會員滿 1000 且非偏遠也免運，會員滿 1000 偏遠 50，其他偏遠 120，其餘 80。」——多條件組合擠成一段文字，難以核對是否涵蓋所有組合。

### SM-5.4 不確定性顯性標註（Explicit Ambiguity Flagging）

+ 要求 :
  - 部分行為無法從當前上下文完全確認時，摘要應以 `〔未確認〕` 標註推測邊界，區分已確認與推測的行為，並指出無法確認的原因。
  - 避免對無法從程式碼驗證的外部行為給予過度武斷的保證。
  - 旗標、常數、魔術數字或識別名稱的業務意義無法確認時，應保留原名稱或數值並標註意義未明，不應臆測業務名稱（合併 SM-3.2、SM-5.2、SM-5.4）。
  - 可由程式碼確認的行為仍必須依 SM-5.1 描述，不得以推測標註取代。
+ 辨識與表述 :

  | Python 寫法 | 摘要標註的內容 |
  | --- | --- |
  | 呼叫未提供原始碼的套件，或 C 擴充模組 | 寫出傳入的參數與對回傳值的處理，標註內部行為無法確認 |
  | `getattr(obj, name)`、`importlib.import_module()`、`globals()[name]` | 實際對象於執行期依名稱決定；寫出名稱的來源 |
  | `eval()`、`exec()`、`pickle.loads()` | 執行內容由輸入決定，行為與副作用無法確認 |
  | `*args`、`**kwargs` 原樣轉送 | 接受的參數由被呼叫端決定 |
  | 自訂的 `__getattr__()`、猴子補丁（執行期替換屬性） | 屬性的來源無法由類別定義確認 |
  | `os.environ`、設定檔的值 | 實際值由執行環境決定；程式碼有預設值時寫出 |
  | 未命名的數值或字串常值 | 如實寫出該值，標註業務意義未明 |

  - 有公開規格的語言語法與標準函式庫，其行為依規格視為可確認，不標註 `〔未確認〕`；受執行環境影響的部分仍應標註。
+ 理由 : 以確定語氣陳述無法確認的行為，讀者無法分辨事實與推測。
+ 範例 :
  ```python
  import importlib


  def run_plugin(name: str, payload: bytes) -> int:
      plugin = importlib.import_module(f"plugins.{name}")
      code = plugin.handle(payload)
      return 0 if code == 7 else 1
  ```
  - 意圖 : 依名稱執行外掛，並將外掛的回傳碼轉換為 0 或 1。
  - 主流程 :
    1. 〔副作用〕匯入 `plugins` 套件下的指定模組；首次匯入時執行其模組層級的程式碼，並登錄於程序的模組快取（`sys.modules`）。
    2. 將內容 `bytes` 交給外掛的 `handle`，取得回傳碼。
    3. 回傳碼等於 7 時回傳 0，否則回傳 1。
  - 〔未確認〕 :
    - 外掛的行為與副作用；模組於執行期依參數 `name` 決定，原始碼不在此範圍。
    - 回傳碼 7 的業務意義；程式碼只有數值，沒有具名常數或說明。
  - 向上拋出 : 模組不存在時為 `ModuleNotFoundError`，模組沒有 `handle` 時為 `AttributeError`；匯入與執行外掛時發生的例外未攔截，直接向上傳遞，類型〔未確認〕，原因同上。
  - 隱含假設 : `name` 為可信任的外掛名稱（依據：未檢查即用於匯入並執行模組）。
+ 反例 : 「執行外掛，成功時回傳 0，失敗時回傳 1。」——將意義未明的回傳碼 7 斷言為成功，也未標註外掛行為無法確認。

## Governance

+ 效力 : 同一事項由憲章、指南與規約規範時，以較細的一層為準；規約未規範的事項，先依本指南，再依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目與要求不適用「以較細的一層為準」，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離本指南強度為應的條目時，須於規約設計時說明衝突與理由，並於規約中制定規範。
+ 修訂程序 : 修訂須經開發人員確認；來源憲章或知識文件修訂，或 Python 目標版本變更時，重新生成本指南，並重跑依本指南展開的規約與其後的工作。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其展開未經說明不偏離本指南；審查摘要時，對照原始程式碼逐條核對，`NON-NEGOTIABLE` 條目須逐項確認。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄 SM-1.1～SM-5.4 共 17 個條目。
  - 1.1.0 : 目標版本由 Python 3.10 改為 3.11，條目未增減；增補具體指引，故為次要版本：
    - 新增 3.11 的辨識對象 : 例外群組與 `except*`、`add_note()`、`asyncio.TaskGroup`、`asyncio.timeout()`、`asyncio.Barrier`、`StrEnum`、`tomllib`、`NotRequired`、`LiteralString`、`assert_never()`、`contextlib.chdir()`、`datetime.UTC`；SM-3.3 增加例外群組範例。
    - 更正隨版本改變的行為 : `TimeoutError` 的別名關係、`datetime.fromisoformat()` 接受的格式。
    - 強制範圍對齊憲章原文 : SM-2.3 日誌副作用的分列、SM-4.1 依類別或檔案命名的識別、SM-5.1 型別註記不符的指出，改為應；SM-5.1 的矛盾揭露限於函式名稱與註解。

**Version**: 1.1.0 | **Ratified**: 2026-12-22 | **Last Amended**: 2026-12-23
