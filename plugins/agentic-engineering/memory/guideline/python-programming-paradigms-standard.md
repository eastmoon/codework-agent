# Python 語言範式指南（標準）

+ 依據 : 模組、元件與物件導向設計原理憲章, 函式、控制流與局部結構原理憲章, 整潔程式碼與可讀性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 軟體設計原則與程式設計範式知識

## 適用等級

### 等級與用途

+ 等級 : 標準。
+ 用途 : 用於一般工具與內部服務，要求行為穩定且易於局部理解與修改。
+ 語言版本 : Python 3.11；本指南的語法與標準函式庫以此版本可用者為限。
+ 選用 : 同一次產出只指定一個等級，不同時指定其他等級的 Python 語言範式指南；專案可存放多個等級。

### 不採用的條目

+ 下列條目在本等級不作為要求 :
  - SD-2.1 高內聚、低耦合
  - SD-2.2 SRP（單一職責原則）
  - SD-2.3 OCP（開放封閉原則）
  - SD-2.5 ISP（介面隔離原則）
  - SD-2.6 DIP（依賴反轉原則）
  - SD-2.10 組合優於繼承
  - SD-2.11 最小知識原則 / 迪米特法則
  - CW-3.4 模式選用準則
+ 理由 : 規模與變動頻率尚不足以回收抽象與解耦的成本。
+ 界線 : 標示 `NON-NEGOTIABLE` 的條目與細則一律適用，不在不採用之列。

### 條目的閱讀方式

+ 帶有「強度」與「鐵律」的條目為要求，強度沿用憲章；標題加註（NON-NEGOTIABLE）者為必須。
+ 「適用條目」列出已於其他位置寫明的要求編號，該要求在此同樣適用，內容不重述。
+ 「實踐」為 Python 的慣用寫法說明，不是要求。

## 範式

### 命令式（Imperative）

#### 可變狀態：CW-2.3 最小化狀態與變數生命週期

+ 強度 : 應
+ 鐵律 :
  - 應預設使用不可變宣告，僅在確實需要變更時才使用可變變數。
  - 變數應宣告在最接近首次使用的位置，縮小作用域。
  - 修改資料結構或值物件時，應回傳新實例，不應直接修改既有實例。
+ Python 寫法 :
  - 模組常數與類別常數以 `typing.Final` 標註；`Final` 只由型別檢查器檢查，執行期不阻擋重新指派。
  - 區域變數沒有不可變宣告的語法，以「一個名稱只指派一次」落實；需要新值時使用新名稱。
  - 資料類別使用 `@dataclass(frozen=True, slots=True)`；固定集合使用 `tuple`、`frozenset`。`frozen=True` 只阻擋欄位重新指派，欄位型別也應選用不可變型別。
  - 不修改的參數以 `collections.abc` 的 `Sequence`、`Mapping` 標註，不標註為 `list`、`dict`。
  - 更新資料類別使用 `dataclasses.replace()`；更新字典使用 `{**original, key: value}` 或 `original | changes`。
  - 累加與篩選優先使用推導式、`sum()`、`any()`、`all()`；確實需要可變累加變數時，限縮於單一函式內，不以 `global` 或 `nonlocal` 改寫外層變數。
  - 不應以 `[]`、`{}` 等可變物件作為參數預設值，該物件會由所有呼叫共用；改用 `()`、`None`，資料類別欄位使用 `field(default_factory=...)`；3.11 起，不可雜湊的預設值會在定義類別時拋出 `ValueError`。
  - `if`、`for`、`with` 區塊不建立新作用域，區塊內指派的名稱在函式其餘部分仍可見；需要縮小作用域時抽出函式。
+ 理由 : 降低意外修改的風險。
+ 範例 :
  ```python
  from collections.abc import Sequence
  from dataclasses import dataclass, replace
  from decimal import Decimal


  @dataclass(frozen=True, slots=True)
  class Order:
      order_id: str
      amount: Decimal
      is_paid: bool


  @dataclass(frozen=True, slots=True)
  class PaidSummary:
      count: int
      total: Decimal


  def summarize_paid_orders(orders: Sequence[Order]) -> PaidSummary:
      paid_orders = tuple(order for order in orders if order.is_paid)
      total = sum((order.amount for order in paid_orders), start=Decimal("0"))
      return PaidSummary(count=len(paid_orders), total=total)


  def mark_as_paid(order: Order) -> Order:
      return replace(order, is_paid=True)
  ```
+ 反例 :
  ```python
  def collect_paid_orders(orders, paid_orders=[]):  # 預設串列由所有呼叫共用
      for order in orders:
          if order.is_paid:
              order.is_archived = True  # 直接修改既有實例
              paid_orders.append(order)
      return paid_orders
  ```

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）：可變狀態」 × 函式、控制流與局部結構原理憲章「CW-2.3 最小化狀態與變數生命週期」

#### 控制流程：CW-2.4 消除魔術數字與字串

+ 強度 : 應
+ 鐵律 :
  - 所有具備業務含義的常數、狀態碼或閾值，皆應定義為具名的常數或列舉。
  - 同一業務值於多處使用時，應引用同一具名常數或列舉。
+ Python 寫法 :
  - 單一數值或閾值定義為模組層級的 `UPPER_SNAKE_CASE` 常數，並以 `Final` 標註。
  - 一組互斥的狀態碼定義為 `enum.Enum`，加上 `@unique` 防止重複值；需要與字串直接比較或序列化時繼承 `enum.StrEnum`（3.11）。不以 `(str, Enum)` 替代，其成員在 f-string 中自 3.11 起輸出 `OrderStatus.SHIPPED` 形式的名稱，而非底層的值。
  - 列舉成員以 `is` 或 `match` 比較，不與其底層字面值比較。
  - `match` 的 `case` 引用常數時使用帶點的名稱（如 `OrderStatus.SHIPPED`）；單獨的名稱（如 `case MAX_ATTEMPTS:`）是擷取樣式，會匹配任何值。
+ 適用邊界 : 不具業務含義的字面值（如起始索引 `0`、空字串）不在約束範圍。
+ 理由 : 確保單一修改點與語意清晰。
+ 實踐 : `for` 直接走訪元素，需要索引時搭配 `enumerate()`，平行走訪使用 `zip(..., strict=True)` 以在長度不一致時拋出 `ValueError`；`match` 用於依值或結構分派，兩三個簡單條件以 `if`／`elif` 表達。`match` 不在執行期檢查窮盡性，結尾以 `case _` 呼叫 `typing.assert_never()`（3.11），型別檢查器會指出未處理的成員，執行到該處時拋出 `AssertionError`。
+ 範例 :
  ```python
  from enum import Enum, unique
  from typing import Final, assert_never

  MAX_LOGIN_ATTEMPTS: Final = 5


  @unique
  class OrderStatus(Enum):
      PENDING = "PENDING"
      SHIPPED = "SHIPPED"


  def is_login_locked(attempt_count: int) -> bool:
      return attempt_count >= MAX_LOGIN_ATTEMPTS


  def describe_status(status: OrderStatus) -> str:
      match status:
          case OrderStatus.PENDING:
              return "待出貨"
          case OrderStatus.SHIPPED:
              return "已出貨"
          case _:
              assert_never(status)
  ```
+ 反例 :
  ```python
  if attempt_count >= 5:  # 閾值未具名
      lock_account()
  if order.status == "SHIPPED":  # 狀態碼以字面值散落各處
      notify_shipment(order)
  ```

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）：控制流程」 × 函式、控制流與局部結構原理憲章「CW-2.4 消除魔術數字與字串」

#### 程序抽象：CW-2.1 短小且單一職責的函式

+ 強度 : 應
+ 鐵律 :
  - 每個函式應只完成一件事。
+ 細則 :
  - 參數數量（可選手法） : 函式的參數數量盡量控制在 0～3 個以內。
  - 參數物件（強度：應） : 參數過多時，應將參數封裝為參數物件，以單一參數傳入。「參數過多」的門檻，以及 `self`、`cls` 是否計入，由規約決定。
  - 布林旗標參數（強度：應） : 避免使用布林旗標參數切換執行路徑，應拆分為兩個語意明確的函式。
+ Python 寫法 :
  - 函式以模組層級的 `def` 定義；不需要實例狀態的步驟不必放入類別。
  - 參數物件使用 `@dataclass(frozen=True, slots=True, kw_only=True)`；`kw_only=True` 使呼叫端以具名欄位建立。
  - 不以 `**kwargs` 或 `dict` 充當參數物件，欄位名稱與型別無法由簽章得知。
  - 將布林參數改為僅限關鍵字（`*, is_print: bool`）只改善呼叫端的可讀性，函式仍切換兩條路徑，仍應拆分。
+ 適用邊界 : 串接流程的函式將各步驟委派給單一職責的函式、本身不實作步驟細節時，視為完成一件事。
+ 理由 : 函式只完成一件事時，閱讀者僅需檢視該函式本身即可掌握其行為；參數以具名欄位傳入時，呼叫端不需依賴位置辨識引數的意義。
+ 範例 :
  ```python
  from collections.abc import Sequence
  from dataclasses import dataclass
  from decimal import Decimal


  @dataclass(frozen=True, slots=True)
  class OrderItem:
      unit_price: Decimal
      quantity: int


  @dataclass(frozen=True, slots=True, kw_only=True)
  class CreateOrderParams:
      customer_id: str
      items: tuple[OrderItem, ...]
      shipping_address: str
      billing_address: str


  @dataclass(frozen=True, slots=True, kw_only=True)
  class Order:
      customer_id: str
      total: Decimal
      shipping_address: str
      billing_address: str


  def calculate_total(items: Sequence[OrderItem]) -> Decimal:
      return sum((item.unit_price * item.quantity for item in items), start=Decimal("0"))


  def create_order(params: CreateOrderParams) -> Order:
      return Order(
          customer_id=params.customer_id,
          total=calculate_total(params.items),
          shipping_address=params.shipping_address,
          billing_address=params.billing_address,
      )


  def render_for_print(order: Order) -> str:
      return f"客戶：{order.customer_id}\n總額：{order.total}\n寄送：{order.shipping_address}"


  def render_for_screen(order: Order) -> str:
      return f"{order.customer_id}｜{order.total}"
  ```
+ 反例 :
  ```python
  def render(order, is_print):  # 布林旗標切換兩條執行路徑
      if is_print:
          return f"客戶：{order.customer_id}\n總額：{order.total}"
      return f"{order.customer_id}｜{order.total}"


  render(order, True)  # 呼叫端無法得知 True 的語意
  ```

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）：程序抽象」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」

#### 程序抽象：CW-2.2 副作用隔離與純函式優先

+ 強度 : 應
+ 鐵律 :
  - 核心業務計算應寫成純函式：相同輸入永遠產生相同輸出，且不修改外部狀態。
  - 資料庫讀寫、網路請求、系統時間讀取與檔案 I/O 應集中推移至程式邊界（Functional Core, Imperative Shell）。
+ Python 寫法 :
  - 核心計算為模組層級函式，所需的時間、資料與亂數結果皆由參數傳入；函式內不呼叫 `datetime.now()`、`time.time()`、`random`、`open()`，也不讀取 `os.environ`。
  - 不修改傳入的 `list`、`dict` 或物件屬性；`list.sort()`、`list.append()` 等就地操作不用於參數，改用 `sorted()` 或建立新集合。
  - 核心計算以 `Sequence` 而非 `Iterator` 接收集合；迭代器走訪後即耗盡，等同修改呼叫端持有的狀態。
  - 模組匯入時只定義名稱，不執行 I/O；程式進入點置於 `if __name__ == "__main__":` 之下。
+ 適用邊界 : 程式邊界的外殼層負責執行副作用，不要求寫成純函式。
+ 理由 : 純函式的結果僅取決於輸入，閱讀與驗證時不需追蹤外部狀態。
+ 範例 :
  ```python
  from dataclasses import dataclass
  from datetime import datetime, timezone
  from decimal import Decimal
  from pathlib import Path
  from typing import Final

  NO_DISCOUNT: Final = Decimal("0")


  @dataclass(frozen=True, slots=True)
  class Promotion:
      rate: Decimal
      expires_at: datetime


  # 核心：純函式
  def calculate_discount(total: Decimal, promotion: Promotion, now: datetime) -> Decimal:
      if now >= promotion.expires_at:
          return NO_DISCOUNT
      return total * promotion.rate


  # 邊界：集中執行副作用
  def write_discount(total: Decimal, promotion: Promotion, output_path: Path) -> None:
      now = datetime.now(timezone.utc)
      discount = calculate_discount(total, promotion, now)
      output_path.write_text(str(discount), encoding="utf-8")
  ```
+ 反例 :
  ```python
  def calculate_discount(order):
      now = datetime.now(timezone.utc)  # 核心計算內讀取系統時間
      rate = Decimal(Path("rate.txt").read_text(encoding="utf-8"))  # 核心計算內讀取檔案
      order.discount = order.total * rate if now < order.expires_at else Decimal("0")  # 修改外部狀態
      return order.discount
  ```

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）：程序抽象」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

#### 記憶體配置

+ 實踐 : Python 不提供直接控制記憶體位置的語法；需要緊湊的數值或位元組資料時，以 `array.array`、`bytearray` 與 `memoryview` 替代。

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）」

### 物件導向（Object-Oriented Programming, OOP）

+ 適用條目 : CW-2.1、CW-2.2、CW-2.3、CW-2.4，要求見命令式各條目；方法同樣視為函式。

#### 封裝

+ 實踐 :
  - Python 沒有強制的私有成員；內部屬性與方法以單底線前綴（`_failure_count`）表達非公開，雙底線前綴觸發名稱改寫（Name Mangling），用途是防止子類別名稱衝突，而非存取控制。
  - 屬性先以公開欄位呈現；需要唯讀或驗證時改為 `@property`，呼叫端的語法不變，因此不預先撰寫 `get_x()`／`set_x()`。
  - 不變條件由 `__init__` 或資料類別的 `__post_init__` 建立，並由公開方法維持；內部集合對外回傳 `tuple` 等不可變副本，外部無法繞過方法改動狀態。
  - 只有資料、沒有不變條件的結構以資料類別表達；只有行為、沒有狀態的邏輯以模組函式表達。
+ 範例 :
  ```python
  from typing import Final

  MAX_FAILURES: Final = 5


  class LoginAttemptTracker:
      def __init__(self) -> None:
          self._failure_count = 0

      @property
      def is_locked(self) -> bool:
          return self._failure_count >= MAX_FAILURES

      def record_failure(self) -> None:
          self._failure_count += 1

      def reset(self) -> None:
          self._failure_count = 0
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向（Object-Oriented Programming, OOP）：封裝（Encapsulation）」

#### 繼承：SD-2.4 LSP（里氏替換原則）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 鐵律 :
  - 子型別必須能夠完全替換其父型別，且不得破壞程式原有的行為語意。
  - 子類別不得加嚴父類別的前置條件、不得放寬父類別的後置條件，亦不得拋出父類別契約未涵蓋的異常。
+ Python 寫法 :
  - 契約包含簽章、回傳值意義與可能拋出的異常；Python 的簽章不宣告異常，父類別方法須以 docstring 寫明。
  - 覆寫方法的參數型別只能相同或更寬、回傳型別只能相同或更窄；新增的參數必須具有預設值。
  - 覆寫時不得更改可用關鍵字傳入的參數名稱，否則以關鍵字呼叫父型別的程式會失敗。
  - 不得以 `async def` 覆寫 `def` 方法，或反向覆寫；兩者的回傳值不同。
  - 不得以 `raise NotImplementedError` 覆寫父類別已承諾的行為；尚未實作的抽象方法使用 `abc.ABC` 與 `@abstractmethod`，使未完成的子類別無法建立實例。
  - 子類別內部的異常若不在父類別契約內，必須轉換為契約涵蓋的異常。
  - 子類別改以 `asyncio.TaskGroup` 實作時，失敗會以 `ExceptionGroup` 拋出，原本捕捉契約異常的 `except` 攔不到；父類別契約未列出 `ExceptionGroup` 時，必須在方法內轉換。
  - 本條同樣約束以 `typing.Protocol` 達成的結構子型別：型別檢查器只核對簽章，行為語意由實作者維持。
+ 理由 : 呼叫端依父型別的契約撰寫；子型別違反該契約時，呼叫端會在不知情的情況下取得錯誤的行為。
+ 實踐 : 子類別的 `__init__` 以 `super().__init__()` 完成父類別初始化；多重繼承依方法解析順序（MRO）決定呼叫次序，常見用途限於不帶狀態的 mixin。
+ 範例 :
  ```python
  from abc import ABC, abstractmethod
  from collections.abc import Mapping
  from pathlib import Path


  class ReportStoreError(Exception):
      """報表儲存媒介無法讀取。"""


  class ReportStore(ABC):
      @abstractmethod
      def load(self, report_id: str) -> str | None:
          """查無報表時回傳 None；儲存媒介無法讀取時拋出 ReportStoreError。"""


  class MemoryReportStore(ReportStore):
      def __init__(self, reports: Mapping[str, str]) -> None:
          self._reports = dict(reports)

      def load(self, report_id: str) -> str | None:
          return self._reports.get(report_id)


  class FileReportStore(ReportStore):
      def __init__(self, report_paths: Mapping[str, Path]) -> None:
          self._report_paths = dict(report_paths)

      def load(self, report_id: str) -> str | None:
          report_path = self._report_paths.get(report_id)
          if report_path is None:
              return None
          try:
              return report_path.read_text(encoding="utf-8")
          except (OSError, UnicodeDecodeError) as error:
              raise ReportStoreError(f"報表讀取失敗：{report_id}") from error
  ```
+ 反例 :
  ```python
  class StrictReportStore(ReportStore):
      def load(self, report_id):
          if not report_id.startswith("R-"):
              raise ValueError(report_id)  # 加嚴前置條件，且拋出契約未涵蓋的異常
          return ""  # 查無報表時不回傳 None，違反後置條件
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向（Object-Oriented Programming, OOP）：繼承（Inheritance）」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

#### 多型

+ 適用條目 : SD-2.4（NON-NEGOTIABLE），要求見「繼承」。
+ 實踐 :
  - 子型別多型 : Python 於執行期依物件的實際型別查找方法（鴨子型別）。共用實作時以 `ABC` 建立名義子型別；只約定方法形狀時以 `typing.Protocol` 描述，實作類別不需要繼承它。
  - 參數多型 : 3.11 以 `TypeVar` 搭配 `Generic[T]` 撰寫；`class Box[T]` 與 `def first[T]` 語法自 Python 3.12 起提供，不可用。方法回傳自身型別的實例時標註 `typing.Self`（3.11）。型別標註不影響執行。
  - 特設多型 : Python 不支援同名函式依簽章多載，後定義者取代先定義者。替代寫法為 `functools.singledispatch`（依第一個引數的型別分派，方法使用 `singledispatchmethod`）；`typing.overload` 只向型別檢查器描述多組簽章，執行期仍是單一實作。
  - 運算子多型 : 以 `__eq__`、`__lt__`、`__add__` 等特殊方法實作，遇到不支援的型別回傳 `NotImplemented`；定義 `__eq__` 而未定義 `__hash__` 的類別不可雜湊。
+ 範例 :
  ```python
  from collections.abc import Sequence
  from datetime import date
  from decimal import Decimal
  from functools import singledispatch
  from typing import Protocol


  class RowExporter(Protocol):
      def export(self, rows: Sequence[str]) -> str: ...


  class LineExporter:
      def export(self, rows: Sequence[str]) -> str:
          return "\n".join(rows)


  def export_report(exporter: RowExporter, rows: Sequence[str]) -> str:
      return exporter.export(rows)


  @singledispatch
  def format_value(value: object) -> str:
      raise TypeError(f"不支援的型別：{type(value).__name__}")


  @format_value.register
  def _format_decimal(value: Decimal) -> str:
      return f"{value:.2f}"


  @format_value.register
  def _format_date(value: date) -> str:
      return value.isoformat()
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向（Object-Oriented Programming, OOP）：多型（Polymorphism）」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

#### 類別與原型

+ 實踐 :
  - 實例欄位於 `__init__` 或資料類別欄位中建立；寫在類別主體的可變物件由所有實例共用，類別層級的固定值以 `ClassVar` 或 `Final` 標註。
  - 替代建構方式以 `@classmethod` 命名（如 `Order.from_row()`），與 `__init__` 的欄位指派分開。
  - Python 以類別建立實例，沒有原型鏈。由既有物件產生新物件時，以 `dataclasses.replace()` 或 `copy.deepcopy()` 替代；需要委派給既有物件時，以 `__getattr__` 將找不到的屬性轉交給內部物件；需要沿後備來源查找值時，以 `collections.ChainMap` 替代。
+ 範例 :
  ```python
  from collections import ChainMap
  from collections.abc import Mapping
  from dataclasses import dataclass, replace
  from typing import Final


  @dataclass(frozen=True, slots=True)
  class ReportStyle:
      font_name: str
      font_size: int


  BASE_STYLE: Final = ReportStyle(font_name="Noto Sans", font_size=12)
  HEADING_STYLE: Final = replace(BASE_STYLE, font_size=20)


  def layer_settings(overrides: Mapping[str, str], defaults: Mapping[str, str]) -> Mapping[str, str]:
      return ChainMap(dict(overrides), dict(defaults))
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向（Object-Oriented Programming, OOP）：類別與原型」

### 函數式（Functional Programming, FP）

+ 適用條目 : CW-2.1、CW-2.4，要求見命令式各條目。

#### 純函數

+ 適用條目 : CW-2.2，要求見命令式「程序抽象：CW-2.2 副作用隔離與純函式優先」。
+ 實踐 :
  - Python 不標示也不檢查函式的純度；純函式以完整的型別標註與只讀參數型別表達意圖。
  - 參照透明的函式可加上 `functools.cache` 或 `functools.lru_cache` 重用結果；引數需可雜湊，因此搭配 `tuple` 與凍結的資料類別。
  - Python 沒有尾呼叫最佳化，且遞迴深度有上限；深度隨資料量成長的遞迴改寫為迴圈或 `functools.reduce()`。
+ 範例 :
  ```python
  from functools import cache


  @cache
  def count_grid_paths(row_count: int, column_count: int) -> int:
      if row_count == 1 or column_count == 1:
          return 1
      paths_from_above = count_grid_paths(row_count - 1, column_count)
      paths_from_left = count_grid_paths(row_count, column_count - 1)
      return paths_from_above + paths_from_left
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式（Functional Programming, FP）：純函數（Pure Function）」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

#### 不可變性

+ 適用條目 : CW-2.3，要求見命令式「可變狀態：CW-2.3 最小化狀態與變數生命週期」。
+ 實踐 :
  - 巢狀的凍結資料類別由內而外以 `replace()` 逐層產生新值，未變動的部分由新舊值共用。
  - 標準函式庫沒有不可變字典；`types.MappingProxyType` 提供唯讀視圖，底層字典被改動時視圖隨之改變，因此以新建的字典包裝。
+ 範例 :
  ```python
  from collections.abc import Mapping
  from dataclasses import dataclass, replace
  from types import MappingProxyType


  @dataclass(frozen=True, slots=True)
  class Address:
      city: str
      street: str


  @dataclass(frozen=True, slots=True)
  class Customer:
      name: str
      address: Address


  def relocate(customer: Customer, city: str) -> Customer:
      return replace(customer, address=replace(customer.address, city=city))


  def freeze_labels(labels: Mapping[str, str]) -> Mapping[str, str]:
      return MappingProxyType(dict(labels))
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式（Functional Programming, FP）：不可變性（Immutability）」 × 函式、控制流與局部結構原理憲章「CW-2.3 最小化狀態與變數生命週期」

#### 高階函數

+ 實踐 :
  - 函式是一級物件，參數與回傳值以 `collections.abc.Callable` 標註；裝飾器以 `functools.wraps` 保留被包裝函式的名稱與 docstring，並以 `ParamSpec` 保留簽章。
  - map 與 filter 的轉換以推導式表達；資料量大或只走訪一次時使用生成器運算式，取得惰性求值。已有具名函式時，`map(parse_row, rows)` 同樣清楚。
  - `lambda` 只容納單一運算式，用於 `sorted(key=...)` 等就地使用的短函式；需要名稱時使用 `def`。
  - Python 沒有內建的柯里化與函式組合運算子；部分套用的替代寫法為 `functools.partial`，組合的替代寫法為具名函式中的依序呼叫。
  - 閉包以參照擷取外層變數，迴圈中建立的 `lambda` 都取得最後一次的值；`functools.partial` 於建立時綁定目前的值。
+ 範例 :
  ```python
  from collections.abc import Callable, Iterable
  from decimal import Decimal
  from functools import partial
  from typing import Final

  TAX_FACTOR: Final = Decimal("1.05")


  def multiply_amount(factor: Decimal, amount: Decimal) -> Decimal:
      return factor * amount


  def convert_amounts(
      amounts: Iterable[Decimal],
      convert: Callable[[Decimal], Decimal],
  ) -> tuple[Decimal, ...]:
      return tuple(convert(amount) for amount in amounts)


  add_tax = partial(multiply_amount, TAX_FACTOR)
  taxed_amounts = convert_amounts((Decimal("100"), Decimal("250")), add_tax)
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式（Functional Programming, FP）：高階函數（Higher-Order Function）」

#### 無副作用

+ 適用條目 : CW-2.2，要求見命令式「程序抽象：CW-2.2 副作用隔離與純函式優先」。
+ 實踐 :
  - 核心計算回傳「要做什麼」的資料，由邊界函式執行；測試核心時只比對回傳值。
  - Python 標準函式庫沒有單子型別；可能缺值以 `T | None` 表達，可能失敗以凍結資料類別的聯集搭配 `match` 表達，寫法見通用寫法「CW-5.3 不使用異常控制正常流程」。
  - 生成器函式於走訪時才執行，其中的副作用也隨之延後；副作用留在邊界時，惰性求值不影響結果的次序。
+ 範例 :
  ```python
  from collections.abc import Sequence
  from dataclasses import dataclass
  from pathlib import Path


  @dataclass(frozen=True, slots=True)
  class RenamePlan:
      source: Path
      target: Path


  def plan_lowercase_names(paths: Sequence[Path]) -> tuple[RenamePlan, ...]:
      return tuple(
          RenamePlan(source=path, target=path.with_name(path.name.lower()))
          for path in paths
          if path.name != path.name.lower()
      )


  def execute_rename_plans(plans: Sequence[RenamePlan]) -> None:
      for plan in plans:
          plan.source.rename(plan.target)
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式（Functional Programming, FP）：無副作用（Side-Effect Free）」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

### 響應式（Reactive）

+ 適用條目 : CW-2.1、CW-2.2、CW-2.3、CW-2.4，要求見命令式各條目；協程與非同步生成器同樣視為函式。
+ 語言支援 : Python 標準函式庫沒有可觀察序列，也沒有依相依關係自動重算的機制；下列條目以 `asyncio` 與非同步迭代作為替代寫法。

#### 資料流

+ 實踐 :
  - 隨時間發出元素的序列以非同步生成器（`async def` 搭配 `yield`）產生，型別標註為 `collections.abc.AsyncIterator`，以 `async for` 消費。
  - 每次呼叫非同步生成器函式都建立獨立的序列，每個序列走訪一次後即耗盡。
  - 提前結束走訪時，以 `contextlib.aclosing()` 包覆非同步生成器，使其 `finally` 區塊在離開 `async with` 時執行。
+ 範例 :
  ```python
  import asyncio
  from collections.abc import AsyncIterator
  from contextlib import aclosing


  async def tick(interval_seconds: float) -> AsyncIterator[int]:
      sequence_number = 0
      while True:
          yield sequence_number
          sequence_number += 1
          await asyncio.sleep(interval_seconds)


  async def wait_for_tick(target_number: int, interval_seconds: float) -> None:
      async with aclosing(tick(interval_seconds)) as ticks:
          async for sequence_number in ticks:
              if sequence_number >= target_number:
                  return
  ```

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）：資料流（Data Stream）」

#### 訂閱與推送

+ 實踐 :
  - 推送的替代寫法為 `asyncio.Queue`：來源以 `await queue.put()` 送出，訂閱者以 `await queue.get()` 等待，不以輪詢檢查。
  - 元素與完成訊號各以一個凍結資料類別表達，訂閱端以 `match` 分派；`asyncio.Queue` 在 Python 3.11 沒有關閉方法，完成訊號由來源放入佇列。
  - 錯誤由 `asyncio.TaskGroup` 傳遞，見「非同步事件傳播」；來源與訂閱端不在同一個 `TaskGroup` 時，錯誤訊號同樣以凍結資料類別放入佇列。
  - 多個訂閱者各持有一個佇列，來源逐一放入；共用同一佇列時，每個元素只會由其中一個訂閱者取得。
  - 相依值的自動重算沒有語言機制，替代寫法為訂閱來源後在收到元素時呼叫純函式重新計算。
+ 範例 : 見「背壓」。

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）：訂閱與推送」

#### 運算子組合

+ 實踐 :
  - 標準函式庫沒有非同步資料流運算子；每個運算子寫成接收 `AsyncIterator`、回傳 `AsyncIterator` 的非同步生成器函式，以巢狀呼叫或具名中間變數組成管線。
  - 單純的 map 與 filter 以非同步生成器運算式表達（`(convert(item) async for item in items)`）。
  - merge 的替代寫法為多個來源任務寫入同一佇列；debounce 的替代寫法為以 `asyncio.wait({task}, timeout=...)` 等待下一個元素，逾時由回傳的集合判斷，不產生異常，此時才送出最後一個元素。
+ 範例 : 篩選運算子見「背壓」的 `select_overheated()`。

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）：運算子組合」

#### 非同步事件傳播

+ 實踐 :
  - 事件迴圈由進入點的 `asyncio.run()` 建立；協程只在 `await` 處讓出執行權。
  - 阻塞式 I/O 會停住整個事件迴圈，以 `asyncio.to_thread()` 移至執行緒，取消等待不會中止已在執行緒中執行的函式；運算密集的工作以 `loop.run_in_executor()` 搭配 `ProcessPoolExecutor` 移至其他行程。
  - 事件迴圈只保留任務的弱參照，`asyncio.create_task()` 的回傳值由呼叫端保存並等待，或改由 `asyncio.TaskGroup` 建立任務。
  - 多個任務以 `asyncio.TaskGroup`（3.11）一起執行，離開 `async with` 區塊前會等待所有任務；任一任務失敗時取消其餘任務，並以 `ExceptionGroup` 拋出異常，以 `except*` 依類別處理。`asyncio.gather()` 拋出第一個異常時，其餘任務繼續執行，由呼叫端取消。
  - 以 `async with asyncio.timeout(seconds):`（3.11）限制一段等待的時間，逾時時在區塊外得到 `TimeoutError`。
+ 範例 :
  ```python
  import asyncio
  from collections.abc import Sequence
  from pathlib import Path


  def read_text(path: Path) -> str:
      return path.read_text(encoding="utf-8")


  async def read_all_texts(paths: Sequence[Path]) -> tuple[str, ...]:
      """任一檔案讀取失敗時拋出 ExceptionGroup。"""
      async with asyncio.TaskGroup() as group:
          tasks = tuple(group.create_task(asyncio.to_thread(read_text, path)) for path in paths)
      return tuple(task.result() for task in tasks)
  ```

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）：非同步事件傳播」

#### 背壓

+ 實踐 :
  - `asyncio.Queue(maxsize=...)` 設定容量後，佇列已滿時 `await queue.put()` 暫停來源，形成背壓；`maxsize` 的預設值 `0` 代表無上限，沒有背壓效果。
  - 直接以 `async for` 走訪非同步生成器時，消費者要求下一個元素才繼續產生，本身即具備背壓。
  - 允許捨棄元素的來源使用 `put_nowait()`，並處理 `asyncio.QueueFull`。
+ 範例 :
  ```python
  import asyncio
  from collections.abc import AsyncIterator
  from dataclasses import dataclass
  from typing import Final, TypeAlias, assert_never

  QUEUE_CAPACITY: Final = 100
  OVERHEAT_CELSIUS: Final = 80.0


  class ReadingStreamError(Exception):
      """感測資料流中斷。"""


  @dataclass(frozen=True, slots=True)
  class Reading:
      sensor_id: str
      celsius: float


  @dataclass(frozen=True, slots=True)
  class StreamCompleted:
      """完成訊號。"""


  ReadingQueue: TypeAlias = asyncio.Queue[Reading | StreamCompleted]


  async def publish_readings(source: AsyncIterator[Reading], queue: ReadingQueue) -> None:
      async for reading in source:
          await queue.put(reading)
      await queue.put(StreamCompleted())


  async def subscribe_readings(queue: ReadingQueue) -> AsyncIterator[Reading]:
      while True:
          signal = await queue.get()
          match signal:
              case Reading():
                  yield signal
              case StreamCompleted():
                  return
              case _:
                  assert_never(signal)


  async def select_overheated(readings: AsyncIterator[Reading]) -> AsyncIterator[Reading]:
      async for reading in readings:
          if reading.celsius >= OVERHEAT_CELSIUS:
              yield reading


  async def collect_overheated(source: AsyncIterator[Reading]) -> tuple[Reading, ...]:
      """資料流中斷時拋出 ReadingStreamError。"""
      queue: ReadingQueue = asyncio.Queue(maxsize=QUEUE_CAPACITY)
      try:
          async with asyncio.TaskGroup() as group:
              group.create_task(publish_readings(source, queue))
              overheated = [
                  reading async for reading in select_overheated(subscribe_readings(queue))
              ]
      except ExceptionGroup as error:
          raise ReadingStreamError("感測資料流中斷") from error
      return tuple(overheated)
  ```

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）：背壓（Backpressure）」

## 通用寫法

### CW-1.1 意圖導向命名

+ 強度 : 應
+ 鐵律 :
  - 變數、函式與類別的名稱應直接說明「它代表什麼」與「它做什麼」，不應依賴註解解釋。
  - 類別與型別應使用名詞；函式應使用動詞或動詞片語；布林值應以 `is`、`has`、`can` 開頭。
+ Python 寫法 :
  - 類別、型別別名與異常使用 `PascalCase`；函式、方法、變數與模組使用 `snake_case`；常數使用 `UPPER_SNAKE_CASE`；非公開名稱加單底線前綴。
  - 布林變數、布林欄位與回傳布林的函式使用 `is_`、`has_`、`can_` 前綴。
  - `@property` 以屬性方式讀取，使用名詞命名；布林屬性使用上述前綴。
  - 單位寫入名稱（如 `timeout_seconds`），型別由標註表達，不寫入名稱。
  - 推導式的變數同樣使用具意義的名稱；單字母僅用於極短迴圈的索引（如 `i`、`j`）。
+ 理由 : 名稱直接說明意圖時，讀者無需另查註解即可理解程式碼。
+ 範例 :
  ```python
  from dataclasses import dataclass
  from datetime import date


  @dataclass(frozen=True, slots=True)
  class Invoice:
      invoice_id: str
      due_date: date
      is_paid: bool


  def find_overdue_invoices(invoices: tuple[Invoice, ...], today: date) -> tuple[Invoice, ...]:
      return tuple(
          invoice for invoice in invoices if not invoice.is_paid and invoice.due_date < today
      )
  ```
+ 反例 : `def data(l, d): ...`、`flag = True`、`temp = get_info()`。

### CW-1.3 早返回／衛語句

+ 強度 : 應
+ 鐵律 :
  - 函式應在開頭先檢查無效條件，並直接 `return` 或拋出異常。
  - 避免以層層巢狀的條件分支包覆主要流程。
+ Python 寫法 :
  - 缺值以 `if value is None:` 檢查；`if not value:` 會同時攔下 `0`、空字串與空集合，僅在這些值同屬無效時使用。
  - 衛語句以 `return` 或 `raise` 結束後，其後不再接 `else`。
  - 迴圈內以 `continue` 略過不處理的元素，不以巢狀 `if` 包覆迴圈主體。
  - 選擇 `return` 或 `raise` 依 CW-5.3：可預期的業務分支回傳結果，違反前置條件則拋出異常。
+ 理由 : 無效條件在開頭處理完畢後，讀者閱讀主要流程時無需記住外層的條件分支。
+ 範例 :
  ```python
  from collections.abc import Sequence


  def calculate_average(scores: Sequence[float] | None) -> float | None:
      """未提供分數時回傳 None；分數為空序列時拋出 ValueError。"""
      if scores is None:
          return None
      if len(scores) == 0:
          raise ValueError("scores 不可為空序列")

      return sum(scores) / len(scores)
  ```
+ 反例 :
  ```python
  def calculate_average(scores):
      if scores is not None:
          if len(scores) > 0:
              return sum(scores) / len(scores)
          else:
              raise ValueError("scores 不可為空序列")
      else:
          return None
  ```

### CW-1.4 單一抽象層級原則（SLAP）

+ 強度 : 應
+ 鐵律 :
  - 同一個函式內的所有敘述應處於相同的業務或技術抽象層級。
+ Python 寫法 :
  - 切片、位元運算、正規表示式、`struct` 解包與多層推導式等技術細節，抽為以單底線開頭的模組函式，業務流程函式只呼叫其名稱。
  - 重複的前後置處理抽為 `@contextmanager` 或裝飾器，不散置於業務流程中。
  - 進入點 `main()` 只串接步驟，不混寫參數解析與計算細節。
+ 理由 : 讀者無需在業務流程與實作細節之間來回切換。
+ 範例 :
  ```python
  from pathlib import Path
  from typing import Final

  TRACKING_MASK: Final = 0x5A


  def _encode_tracking_code(order_id: str) -> str:
      return bytes(byte ^ TRACKING_MASK for byte in order_id.encode("utf-8")).hex()


  def _save_tracking_code(tracking_code: str, output_path: Path) -> None:
      output_path.write_text(tracking_code, encoding="utf-8")


  def register_shipment(order_id: str, output_path: Path) -> None:
      tracking_code = _encode_tracking_code(order_id)
      _save_tracking_code(tracking_code, output_path)
  ```
+ 反例 :
  ```python
  def register_shipment(order_id, output_path):
      masked = bytes(byte ^ 0x5A for byte in order_id.encode("utf-8"))  # 位元操作混入業務流程
      _save_tracking_code(masked.hex(), output_path)
  ```

### CW-1.5 解釋性變數

+ 強度 : 應
+ 鐵律 :
  - 複雜的布林條件或數學運算式應拆解為具明確語意的區域變數，讓條件判斷讀起來像自然語言。
+ Python 寫法 :
  - 布林區域變數使用 `is_`、`has_`、`can_` 前綴，再以 `and`、`or` 組合。
  - 拆解後各運算式會立即求值，失去 `and`、`or` 的短路效果；依賴短路保護的條件（如 `user is not None and user.is_active`）先以衛語句排除缺值，再拆解其餘條件。
  - 區間判斷使用鏈式比較（`MIN_AGE <= age <= MAX_AGE`）。
  - 推導式的篩選條件含多個判斷時，抽為回傳布林的具名函式。
+ 理由 : 以具語意的變數名稱承載運算式的意圖，讀者無需逐項解讀運算式即可理解判斷。
+ 範例 :
  ```python
  from dataclasses import dataclass
  from decimal import Decimal
  from typing import Final

  SENIOR_AGE: Final = 65
  LOYAL_MEMBER_YEARS: Final = 3
  LARGE_ORDER_TOTAL: Final = Decimal("1000")


  @dataclass(frozen=True, slots=True)
  class Customer:
      age: int
      member_years: int


  def is_eligible_for_discount(customer: Customer, order_total: Decimal) -> bool:
      is_senior = customer.age >= SENIOR_AGE
      is_loyal_member = customer.member_years > LOYAL_MEMBER_YEARS
      is_large_order = order_total > LARGE_ORDER_TOTAL
      return is_senior and is_loyal_member and is_large_order
  ```
+ 反例 : `if c.age >= 65 and c.member_years > 3 and total > 1000: ...`。

### CW-1.6 自我文件化與有效註解

+ 強度 : 應
+ 鐵律 :
  - 註解應用於解釋 Why：背後的業務規則、演算法取捨、規避外部 Bug 的原因。
  - 註解不應重複描述 What，即程式碼表面正在做的事；What 由程式碼本身表達。
+ Python 寫法 :
  - 參數與回傳型別以型別標註表達，docstring 不重複列出型別，也不改寫函式名稱。
  - docstring 寫明簽章無法表達的契約：`None` 的意義、單位、可能拋出的異常。
  - `# type: ignore[...]`、`# noqa: ...` 等停用檢查的註解附上原因。
  - 停用的程式碼直接刪除，不以註解保留。
+ 理由 : 過時或與程式碼矛盾的註解比沒有註解更具誤導性。
+ 範例 :
  ```python
  from decimal import Decimal
  from typing import Final

  FREE_ORDER_TOTAL: Final = Decimal("0")


  def requires_payment(order_total: Decimal) -> bool:
      # 外部金流 API 收到金額為 0 的請求時會回傳錯誤，故 0 元訂單不送出付款請求
      return order_total != FREE_ORDER_TOTAL
  ```
+ 反例 :
  ```python
  retry_count += 1  # 將 retry_count 加 1
  ```

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 強度 : 必須
+ 鐵律 :
  - 所有來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式。
  - 一旦發現輸入違反前置條件，必須立即中止執行並回報明確錯誤。
  - 未通過邊界驗證的輸入不得進入內部狀態。
  - 寬容僅限可安全忽略的未知擴充欄位；已知欄位違反型別、範圍或格式時，一律快速失敗，不得做猜測式修正（AR-1）。
+ Python 寫法 :
  - 型別標註不在執行期檢查；`json.loads()`、`input()`、`os.environ`、`sys.argv` 與 `csv` 的結果須以執行期檢查驗證，不得以 `typing.cast()` 代替。
  - 邊界函式將原始資料解析為凍結資料類別，內部函式只接收該型別，不接收原始 `dict`。
  - 驗證不得使用 `assert`；以 `-O` 執行時 `assert` 會被移除。改以 `if` 檢查並拋出具名異常。
  - `bool` 是 `int` 的子類別，驗證整數時須另行排除 `bool`；驗證浮點數時須以 `math.isfinite()` 排除 `nan` 與 `inf`；`json.loads()` 預設接受 `NaN` 與 `Infinity`，`tomllib` 也接受 `nan` 與 `inf`。
  - 格式以 `re.fullmatch()` 驗證；`re.match()` 只比對開頭。
  - 設定檔解析 : TOML 以標準函式庫的 `tomllib`（3.11）讀取，`tomllib.load()` 須傳入以 `"rb"` 開啟的檔案；解析成功只代表語法正確，欄位仍須逐一驗證。
  - 錯誤訊息指出欄位名稱與實際值；不得以 `value or default` 將不合法的值換成預設值。
+ 理由 : 避免髒資料污染內部狀態。
+ 範例 :
  ```python
  import json
  import re
  from dataclasses import dataclass
  from typing import Final

  SERVICE_NAME_KEY: Final = "service_name"
  SERVICE_NAME_PATTERN: Final = re.compile(r"[a-z][a-z0-9-]*")
  MAX_SERVICE_NAME_LENGTH: Final = 40
  TIMEOUT_KEY: Final = "timeout_seconds"
  MIN_TIMEOUT_SECONDS: Final = 1
  MAX_TIMEOUT_SECONDS: Final = 60


  class ConfigError(Exception):
      """設定內容不符合前置條件。"""


  @dataclass(frozen=True, slots=True)
  class ServiceConfig:
      service_name: str
      timeout_seconds: int


  def _parse_service_name(value: object) -> str:
      if not isinstance(value, str):
          raise ConfigError(f"{SERVICE_NAME_KEY} 須為字串，實際值：{value!r}")
      if len(value) > MAX_SERVICE_NAME_LENGTH:
          raise ConfigError(f"{SERVICE_NAME_KEY} 超過長度上限，實際值：{value!r}")
      if SERVICE_NAME_PATTERN.fullmatch(value) is None:
          raise ConfigError(f"{SERVICE_NAME_KEY} 格式錯誤，實際值：{value!r}")
      return value


  def _parse_timeout_seconds(value: object) -> int:
      if isinstance(value, bool) or not isinstance(value, int):
          raise ConfigError(f"{TIMEOUT_KEY} 須為整數，實際值：{value!r}")
      if not MIN_TIMEOUT_SECONDS <= value <= MAX_TIMEOUT_SECONDS:
          raise ConfigError(f"{TIMEOUT_KEY} 超出允許範圍，實際值：{value!r}")
      return value


  def parse_service_config(config_text: str) -> ServiceConfig:
      """設定內容不符合前置條件時拋出 ConfigError。"""
      try:
          raw_config = json.loads(config_text)
      except json.JSONDecodeError as error:
          raise ConfigError("設定檔不是有效的 JSON") from error
      if not isinstance(raw_config, dict):
          raise ConfigError("設定檔的最外層須為物件")

      return ServiceConfig(
          service_name=_parse_service_name(raw_config.get(SERVICE_NAME_KEY)),
          timeout_seconds=_parse_timeout_seconds(raw_config.get(TIMEOUT_KEY)),
      )
  ```
+ 反例 :
  ```python
  raw_config = json.loads(config_text)
  assert "timeout_seconds" in raw_config  # 以 -O 執行時不檢查
  timeout_seconds = max(raw_config["timeout_seconds"], 1)  # 猜測式修正不合法的值
  ```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 強度 : 必須
+ 鐵律 :
  - 絕不撰寫空的異常處理區塊。
  - 捕捉異常後，至少須記錄完整上下文日誌，或轉換為具備業務語意的領域異常向上傳遞。
+ Python 寫法 :
  - 不得撰寫 `except ...: pass` 或 `except* ...: pass`；`contextlib.suppress()` 的效果相同，同樣不得使用。
  - 不得使用裸 `except:`，亦不得捕捉 `BaseException` 後不重新拋出；兩者會攔下 `KeyboardInterrupt`、`SystemExit` 與 `asyncio.CancelledError`。`asyncio.TaskGroup` 與 `asyncio.timeout()` 依靠取消運作，吞沒 `CancelledError` 會使其無法正確運作。
  - 只捕捉能處理的具體異常型別，`try` 區塊只包含可能拋出該異常的敘述。
  - 轉換異常時須使用 `raise DomainError(...) from error` 保留原因；不得使用 `from None` 捨棄原因，除非已記錄原異常。
  - `error.add_note()`（3.11）可為異常附加識別碼等上下文，但不得替代上述的記錄或轉換。
  - 異常群組 : `except*` 只處理符合類別的異常，其餘自動向上傳遞；每個 `except*` 區塊同樣須記錄或轉換。
  - 在 `except*` 區塊中拋出的異常，在仍有未處理的異常或多個區塊都拋出異常時，會被包成 `ExceptionGroup`；只拋出一個且群組已全部處理時，3.11.4 起不再包裝。呼叫端因此無法依賴固定的型別；要轉換為單一領域異常時，須使用 `except ExceptionGroup as error:` 搭配 `raise DomainError(...) from error`。
  - 記錄時於 `except` 區塊內使用 `logger.exception()`，訊息包含操作名稱與相關識別碼；`logger.error(str(error))` 不含追蹤堆疊，不得作為唯一紀錄。
  - `finally` 區塊不得包含 `return`、`break` 或 `continue`，這些敘述會捨棄傳遞中的異常。
  - `asyncio.gather(..., return_exceptions=True)` 的結果、`Future` 與 `Task` 的異常須逐一檢查，或改由 `asyncio.TaskGroup` 建立任務；未讀取的異常等同被吞沒。異常已由其他途徑向上傳遞者除外。
+ 理由 : 異常被吞沒後，錯誤狀況不再可見，程式在錯誤狀態下繼續執行，無法維持正確性與穩定性。
+ 範例 :
  ```python
  import logging
  from pathlib import Path

  logger = logging.getLogger(__name__)


  class TemplateLoadError(Exception):
      """範本無法載入。"""


  def load_template(template_path: Path) -> str:
      """範本無法讀取時拋出 TemplateLoadError。"""
      try:
          return template_path.read_text(encoding="utf-8")
      except (OSError, UnicodeDecodeError) as error:
          raise TemplateLoadError(f"範本載入失敗：{template_path}") from error


  def refresh_template(template_path: Path, current_template: str) -> str:
      try:
          return load_template(template_path)
      except TemplateLoadError:
          logger.exception("範本更新失敗，沿用現行範本：template_path=%s", template_path)
          return current_template
  ```
+ 反例 :
  ```python
  try:
      template = template_path.read_text(encoding="utf-8")
  except Exception:
      template = None  # 既無日誌也未向上傳遞
  ```

### CW-5.3 不使用異常控制正常流程

+ 強度 : 應
+ 鐵律 :
  - 異常機制應僅用於非預期的錯誤狀況。
  - 可預期的業務分支（如查無資料、餘額不足）應透過明確的回傳型別表達。
  - 不應以拋出與捕捉異常實作可預期的業務分支。
+ Python 寫法 :
  - 單一的「查無資料」回傳 `T | None`，函式名稱使用 `find_` 等動詞。
  - 多種結果各定義一個凍結資料類別，回傳型別為其聯集（`Withdrawn | InsufficientBalance`），呼叫端以 `match` 分派。
  - 不以 `-1`、空字串或 `tuple[bool, str]` 代表失敗，型別檢查器無法要求呼叫端處理。
  - 可預期的缺值使用不拋出異常的查詢，如 `dict.get()`、`next(items, None)`、`str.find()`，不以 `except KeyError` 或 `except StopIteration` 處理。
  - 迭代器協定的 `StopIteration` 由 `for` 處理，屬語言機制，不在此限。
+ 理由 : 可預期的分支由回傳型別明確表達，異常的出現即代表非預期的錯誤狀況。
+ 範例 :
  ```python
  from dataclasses import dataclass
  from decimal import Decimal
  from typing import assert_never


  @dataclass(frozen=True, slots=True)
  class Withdrawn:
      balance: Decimal


  @dataclass(frozen=True, slots=True)
  class InsufficientBalance:
      shortage: Decimal


  def withdraw(balance: Decimal, amount: Decimal) -> Withdrawn | InsufficientBalance:
      if amount > balance:
          return InsufficientBalance(shortage=amount - balance)
      return Withdrawn(balance=balance - amount)


  def describe_withdrawal(result: Withdrawn | InsufficientBalance) -> str:
      match result:
          case Withdrawn(balance=balance):
              return f"扣款完成，餘額 {balance}"
          case InsufficientBalance(shortage=shortage):
              return f"餘額不足，差額 {shortage}"
          case _:
              assert_never(result)
  ```
+ 反例 :
  ```python
  try:
      user = users[user_id]
  except KeyError:  # 以異常實作「查無資料則建立」的正常分支
      user = create_user(user_id)
  ```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 強度 : 必須
+ 鐵律 :
  - 檔案控制代碼、資料庫連線、網路 Socket 與互斥鎖等非記憶體資源，必須透過語言提供的自動釋放機制管理。
  - 資源釋放必須在發生異常時仍獲得保證。
+ Python 寫法 :
  - 取得資源須使用 `with`，非同步資源須使用 `async with`；不得依賴垃圾回收或 `__del__` 釋放。
  - 只有 `close()` 而未支援 `with` 的物件，須以 `contextlib.closing()` 包覆。
  - `sqlite3.Connection` 的 `with` 只提交或回復交易，不關閉連線，須另以 `closing()` 關閉。
  - 鎖須以 `with lock:` 取得，不得分別呼叫 `acquire()` 與 `release()`。
  - 自訂資源以 `@contextmanager` 實作時，`yield` 須置於 `try` 內，釋放動作置於 `finally`。
  - 類別長期持有資源時，須實作 `__enter__` 與 `__exit__`，由使用端以 `with` 管理；數量不定的資源使用 `contextlib.ExitStack`。
  - `ThreadPoolExecutor`、`ProcessPoolExecutor` 與 `tempfile` 的暫存資源同樣以 `with` 管理。
+ 理由 : 若釋放動作只存在於正常執行路徑，異常發生時釋放即被跳過，資源持續被佔用。
+ 範例 :
  ```python
  import sqlite3
  from contextlib import closing
  from decimal import Decimal
  from pathlib import Path
  from typing import Final

  UPDATE_ORDER_TOTAL_SQL: Final = "UPDATE orders SET total = ? WHERE order_id = ?"


  def save_order_total(database_path: Path, order_id: str, total: Decimal) -> None:
      with closing(sqlite3.connect(database_path)) as connection:
          with connection:  # 提交或回復交易；關閉由 closing() 負責
              connection.execute(UPDATE_ORDER_TOTAL_SQL, (str(total), order_id))
  ```
+ 反例 :
  ```python
  connection = sqlite3.connect(database_path)
  connection.execute(UPDATE_ORDER_TOTAL_SQL, (str(total), order_id))
  connection.commit()
  connection.close()  # 前述任一處拋出異常即跳過釋放
  ```

### CW-5.5 併發安全與執行緒紀律

+ 強度 : 應；細則「持有鎖期間的 I/O」為必須
+ 鐵律 :
  - 避免多執行緒共享可變狀態。
+ Python 寫法 :
  - 各執行緒以參數取得輸入、以回傳值交付結果，由 `ThreadPoolExecutor.map()` 或 `submit()` 的呼叫端彙整。
  - 執行緒間傳遞資料使用 `queue.Queue`，傳遞的物件為不可變型別。
  - 全域直譯器鎖（GIL）不保證複合操作的不可分割性；`count += 1` 與「先檢查再寫入」在多執行緒下仍會產生競爭。
  - `asyncio` 的協程在每個 `await` 處可能切換；跨越 `await` 的「先讀取再寫入」同樣以不共享狀態處理，必須共享時使用 `asyncio.Lock`。
  - 協程內不以 `threading.Lock` 協調，等待該鎖會停住事件迴圈。
+ 理由 : 共享可變狀態是併發競爭的來源；不共享即無須以鎖協調。
+ 適用邊界 : 優先避免共享可變狀態；必須共享時，依下列三項細則處理。鎖的釋放依 CW-5.4。

#### 鎖的取得順序

+ 強度 : 應
+ 鐵律 :
  - 若必須共享可變狀態，應確保鎖的取得順序一致，以預防死鎖。
+ Python 寫法 : 需要多把鎖時，以單一敘述 `with accounts_lock, ledger_lock:` 依固定次序取得，所有路徑使用相同次序；`threading.Lock` 不可重入，持有鎖的方法不再呼叫取得同一把鎖的方法。

#### 臨界區範圍

+ 強度 : 應
+ 鐵律 :
  - 應將鎖定的臨界區範圍縮小至最低限度。
+ Python 寫法 : `with lock:` 區塊只包含讀寫共享狀態的敘述；計算、格式化與日誌移至區塊外。

#### 持有鎖期間的 I/O（NON-NEGOTIABLE）

+ 強度 : 必須
+ 鐵律 :
  - 絕不在持有鎖的期間執行耗時的外部網路 I/O。
+ Python 寫法 : `with lock:` 與 `async with lock:` 區塊內不得呼叫 `urllib.request`、`socket`、`http.client` 等網路操作，亦不得 `await` 網路呼叫；先於鎖外取得結果，再進入區塊更新共享狀態。
+ 理由 : 避免其他等待同一把鎖的執行緒因外部回應時間而停滯。
+ 範例 :
  ```python
  import threading
  from collections.abc import Callable, Sequence
  from concurrent.futures import ThreadPoolExecutor
  from decimal import Decimal


  class ExchangeRateCache:
      """fetch_rate 於鎖外呼叫，可包含網路 I/O。"""

      def __init__(self, fetch_rate: Callable[[str], Decimal]) -> None:
          self._fetch_rate = fetch_rate
          self._lock = threading.Lock()
          self._rates: dict[str, Decimal] = {}

      def refresh(self, currency: str) -> None:
          rate = self._fetch_rate(currency)
          with self._lock:
              self._rates[currency] = rate

      def find_rate(self, currency: str) -> Decimal | None:
          """尚未取得該幣別的匯率時回傳 None。"""
          with self._lock:
              return self._rates.get(currency)


  def count_words(text: str) -> int:
      return len(text.split())


  def count_all_words(texts: Sequence[str]) -> int:
      with ThreadPoolExecutor() as executor:
          return sum(executor.map(count_words, texts))
  ```
+ 反例 :
  ```python
  with self._lock:
      self._rates[currency] = self._fetch_rate(currency)  # 持有鎖時等待外部回應
  ```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 強度 : 必須
+ 鐵律 :
  - 進行任何結構重構前，必須先確保具備自動化單元測試保護網。
  - 重構必須以小步提交進行，並持續驗證。
+ Python 寫法 :
  - 目標函式缺少測試時，須先以測試固定現有的回傳值與拋出的異常，確認通過後才開始重構。
  - 每次提交只包含一項結構變更（如抽出函式、改名、`dict` 改為資料類別），提交前執行專案的測試指令；使用標準函式庫時為 `python -m unittest`。
  - Python 在執行期才發現名稱與屬性錯誤；改名或移動後，須以測試涵蓋受影響的呼叫路徑，並檢查以字串引用的名稱（如 `getattr()`、`unittest.mock.patch()`）。
  - 改變公開函式的參數名稱、回傳值或異常型別屬於改變外部可觀察行為，不屬於重構。
+ 理由 : 自動化單元測試保護網是驗證外部可觀察行為未改變的依據，小步提交使每一步的驗證範圍可控。
+ 範例 : 重構 `normalize_sku()` 之前，先以測試固定其行為。
  ```python
  import unittest


  def normalize_sku(raw_sku: str) -> str:
      return raw_sku.strip().upper().replace(" ", "-")


  class NormalizeSkuTest(unittest.TestCase):
      def test_surrounding_spaces_are_removed(self) -> None:
          normalized_sku = normalize_sku("  ab 12 ")

          self.assertEqual(normalized_sku, "AB-12")

      def test_empty_input_stays_empty(self) -> None:
          normalized_sku = normalize_sku("")

          self.assertEqual(normalized_sku, "")
  ```
+ 反例 : 在沒有測試的模組上，以單一提交同時拆分函式、改名並將 `dict` 改為類別。

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

+ 強度 : 必須
+ 鐵律 :
  - 撰寫程式時必須落實安全編碼，包含輸出編碼與注入防禦。
  - 輸出編碼 : 資料輸出至其他直譯情境前，須依該情境編碼。
  - 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
+ Python 寫法 :
  - SQL : 外部資料須以 DB-API 的參數傳入（`sqlite3` 使用 `?` 或 `:name`），不得以 f-string、`%`、`+` 或 `str.format()` 組成敘述。資料表與欄位名稱無法參數化，須由外部值對應到程式內固定的敘述。接收敘述的函式參數可標註 `typing.LiteralString`（3.11），由型別檢查器找出非字面值組成的敘述；執行時不檢查，不能替代參數化查詢。
  - 作業系統指令 : `subprocess.run()` 須傳入引數序列，外部資料不得搭配 `shell=True` 或 `os.system()`；外部資料可能以 `-` 開頭時，於目標指令支援的情況下以 `--` 分隔選項與引數。
  - 動態執行 : 外部資料不得傳入 `eval()`、`exec()`、`compile()` 或 `importlib.import_module()`。
  - 反序列化 : 外部資料不得以 `pickle`、`marshal` 或 `shelve` 載入，載入過程可執行任意程式碼；改用 `json` 並依 CW-5.1 驗證。
  - 格式樣板 : 外部字串不得作為 `str.format()` 的樣板，樣板可存取物件屬性；外部資料只能作為代入值。
  - 輸出編碼 : HTML 文字與加引號的屬性值使用 `html.escape()`；URL 使用 `urllib.parse.quote()` 或 `urlencode()`；JSON 使用 `json.dumps()`；代入正規表示式使用 `re.escape()`。
  - 通過 CW-5.1 驗證的資料用於查詢、指令或輸出時，仍受本條約束。
+ 理由 : 未編碼的輸出與未隔離的外部資料會被當成程式碼或指令執行，造成注入與跨站腳本等漏洞。
+ 範例 :
  ```python
  import html
  import sqlite3
  import subprocess
  from pathlib import Path
  from typing import Final

  FIND_CUSTOMER_NAME_SQL: Final = "SELECT name FROM customers WHERE email = ?"


  def find_customer_name(connection: sqlite3.Connection, email: str) -> str | None:
      """查無客戶時回傳 None。"""
      row = connection.execute(FIND_CUSTOMER_NAME_SQL, (email,)).fetchone()
      if row is None:
          return None
      return row[0]


  def render_greeting(customer_name: str) -> str:
      return f"<p>您好，{html.escape(customer_name)}</p>"


  def read_commit_history(repository_path: Path, file_name: str) -> str:
      """指令執行失敗時拋出 subprocess.CalledProcessError。"""
      completed = subprocess.run(
          ["git", "log", "--oneline", "--", file_name],
          cwd=repository_path,
          capture_output=True,
          check=True,
          encoding="utf-8",
      )
      return completed.stdout
  ```
+ 反例 :
  ```python
  connection.execute(f"SELECT name FROM customers WHERE email = '{email}'")
  subprocess.run(f"git log --oneline {file_name}", shell=True)
  ```

## 治理

+ 效力 : 同一事項由憲章、指南與規約規範時，以較細的一層為準；規約未規範的事項，先依本指南，再依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目與細則不適用「以較細的一層為準」，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 :
  - 「不採用的條目」屬於對憲章強度為應之條目的偏離，須於規約設計時說明衝突與理由，並於規約中制定規範。
  - 規約偏離本指南強度為應的要求時，須說明衝突與理由；可選手法與實踐可自行取捨。
+ 交由規約決定 : CW-2.1「參數過多」的門檻與計數方式。
+ 修訂 : 修訂須經開發人員確認並以版本控管；來源憲章或知識文件修訂時重新生成本指南，並重跑依本指南展開的規約與其後的程式撰寫。提升語言版本時，重新檢視標註 Python 版本限制的寫法。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更，包含調整等級或不採用的條目。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其展開未經說明不偏離本指南；撰寫與審查程式時，逐條核對變更是否符合本指南的要求，`NON-NEGOTIABLE` 條目未符合者不得通過。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄標準等級的適用說明、四種範式與通用寫法。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。
  - 1.1.0 : 次要版本，語言版本由 Python 3.10 改為 3.11；補充 `asyncio.TaskGroup`、`asyncio.timeout()`、異常群組與 `except*`、`add_note()`、`tomllib`、`enum.StrEnum`、`typing.assert_never()`、`typing.Self` 與 `typing.LiteralString` 的寫法，響應式範例改用 `TaskGroup`。條目、強度與不採用範圍不變，故不列為主要版本；範例不再相容於 3.10。

**Version**: 1.1.0 | **Ratified**: 2026-12-22 | **Last Amended**: 2026-12-23
