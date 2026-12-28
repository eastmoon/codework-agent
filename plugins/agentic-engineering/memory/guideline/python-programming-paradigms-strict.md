# Python 語言範式指南（嚴謹）

+ 依據 : 模組、元件與物件導向設計原理憲章, 函式、控制流與局部結構原理憲章, 整潔程式碼與可讀性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 設計模式應用原理憲章, 軟體設計原則與程式設計範式知識, 設計模式應用原理知識

## 適用等級

+ 等級 : 嚴謹。
+ 用途 : 長期維護、多人協作的系統，要求結構可擴充且變更影響可控。
+ 語言版本 : Python 3.11；本指南的語法與標準函式庫以此版本可用者為限。
+ 不採用的條目 : 無。
+ 選用 : 同一次產出只指定一個等級，不同時指定其他等級的 Python 語言範式指南；專案可存放多個等級。
+ 強度 : 「必須、須、只能、不得、嚴禁、絕不」為必須，對應條目標示 `NON-NEGOTIABLE`；「應、不應、優先、避免」為應；「可、盡量」為可選手法。未使用上述用語的敘述為 Python 的語言事實或實踐。

## 範式

Python 為多範式語言，同一模組可並用下列範式。同一項要求只寫於最先適用的範式條目，其後的條目只列編號。

### 命令式（Imperative）

以指派、`if`／`match`、`for`／`while` 與模組層級的函式逐步改變狀態，完成計算。

**語言機制**

+ 記憶體配置 : Python 不提供直接控制記憶體位置的語法；需要緊湊的數值或位元組資料時，以 `array.array`、`bytearray` 與 `memoryview` 替代。

**模組**

+ SD-2.1 : 操作相同資料或因同一原因修改的函式、類別與常數，應集中於同一個 `.py` 模組；模組間只應經由窄小、穩定的公開名稱互動。
  - 模組內部使用的名稱應以單一底線開頭（如 `_normalize_sku`），公開名稱應列於 `__all__`；底線與 `__all__` 是慣例，執行期不阻止存取。
  - 不應匯入其他模組以底線開頭的名稱，避免使用 `from module import *`。

**函式**

+ CW-2.1 : 每個函式應只完成一件事。串接流程的函式將步驟委派給其他函式、本身不實作步驟細節時，視為完成一件事。
  - 參數數量（可選手法） : 參數盡量控制在 0～3 個以內。
  - 參數物件 : 參數過多時，應封裝為 `@dataclass(frozen=True, slots=True, kw_only=True)` 的參數物件；`kw_only=True` 使呼叫端只能以具名欄位傳入。「過多」的門檻由規約決定。不應以 `**kwargs` 或 `dict` 代替參數物件，兩者不呈現欄位名稱與型別。
  - 布林旗標參數 : 避免以布林引數切換執行路徑，應拆為兩個語意明確的函式（如 `render_for_print()` 與 `render_for_screen()`）。改成僅限關鍵字的 `*, is_print: bool` 仍是旗標參數。

**副作用的位置**

+ CW-2.2（副作用集中於邊界） : 資料庫讀寫、網路請求、系統時間讀取與檔案 I/O 應集中於程式邊界的函式；核心計算所需的時間與資料，優先由邊界取得後以參數傳入。
  - `datetime.now()`、`Path.read_text()`、`os.environ` 等呼叫應只出現於邊界函式。
  - 模組頂層不應執行 I/O；頂層敘述在 `import` 時即執行，使匯入本身產生副作用。程式進入點置於 `if __name__ == "__main__":` 之後。

**狀態與變數**

+ CW-2.3 : 應預設使用不可變宣告，僅在確實需要變更時使用可變變數；變數應宣告在最接近首次使用的位置。
  - 模組常數應標註 `Final`；`Final` 由靜態型別檢查器檢查，執行期不阻止重新指派，Python 沒有執行期的 `const`。
  - 資料結構應使用 `@dataclass(frozen=True)`、`tuple`、`frozenset`，唯讀對映使用 `types.MappingProxyType`。`frozen=True` 只阻止欄位重新指派，欄位型別仍應選用不可變型別。
  - 修改資料時，應以 `dataclasses.replace()` 或新的容器回傳新實例，不應直接修改既有實例。
  - 累加用的可變變數應限於單一函式內。`for` 的迴圈變數在迴圈結束後仍存在於函式作用域，不應於迴圈外使用；推導式的變數則不外洩。

**常數與列舉**

+ CW-2.4 : 具備業務含義的常數與閾值應定義為 `UPPER_SNAKE_CASE` 具名常數；狀態碼等有限集合應定義為 `enum.Enum`。同一業務值於多處使用時，應引用同一具名常數或列舉。
  - `match` 的 `case` 應以帶點名稱（如 `OrderStatus.PAID`）比對；不帶點的名稱是捕捉樣式，會比對任何值。
  - 需要與字串直接比較或序列化時，應繼承 `enum.StrEnum`（3.11）。不應以 `(str, Enum)` 替代，其成員在 f-string 中自 3.11 起輸出 `OrderStatus.PAID` 形式的名稱，而非底層的值。只在輸出處需要字串值時，取 `.value`。

**範例** : 以具名常數與列舉表達業務值，核心計算不讀取時間，時間由邊界函式取得。

```python
from dataclasses import dataclass, replace
from datetime import datetime, timezone
from decimal import Decimal
from enum import Enum
from typing import Final

FREE_SHIPPING_THRESHOLD: Final = Decimal("1000")
STANDARD_SHIPPING_FEE: Final = Decimal("80")
NO_FEE: Final = Decimal("0")


class OrderStatus(Enum):
    PENDING = "PENDING"
    EXPIRED = "EXPIRED"


@dataclass(frozen=True, slots=True, kw_only=True)
class OrderLine:
    unit_price: Decimal
    quantity: int


@dataclass(frozen=True, slots=True, kw_only=True)
class Order:
    order_id: str
    lines: tuple[OrderLine, ...]
    expires_at: datetime
    status: OrderStatus = OrderStatus.PENDING


def calculate_subtotal(lines: tuple[OrderLine, ...]) -> Decimal:
    subtotal = Decimal("0")
    for line in lines:
        subtotal += line.unit_price * line.quantity
    return subtotal


def calculate_shipping_fee(subtotal: Decimal) -> Decimal:
    if subtotal >= FREE_SHIPPING_THRESHOLD:
        return NO_FEE
    return STANDARD_SHIPPING_FEE


def expire_if_overdue(order: Order, checked_at: datetime) -> Order:
    if checked_at < order.expires_at:
        return order
    return replace(order, status=OrderStatus.EXPIRED)


def print_current_status(order: Order) -> None:
    current_order = expire_if_overdue(order, datetime.now(timezone.utc))
    print(f"{current_order.order_id}: {current_order.status.value}")
```

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）」 × 模組、元件與物件導向設計原理憲章「SD-2.1 高內聚、低耦合」、函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」「CW-2.2 副作用隔離與純函式優先」「CW-2.3 最小化狀態與變數生命週期」「CW-2.4 消除魔術數字與字串」

### 物件導向（Object-Oriented Programming, OOP）

以類別結合狀態與行為，物件之間經由方法呼叫協作。

**語言機制**

+ 封裝 : Python 沒有 `private` 關鍵字，以單一底線開頭的屬性表示內部狀態，以 `@property` 提供唯讀存取。雙底線開頭的名稱會改寫為 `_ClassName__name`，用途是避免子類別名稱衝突，不是存取控制。
+ 介面 : Python 沒有 `interface` 關鍵字，以 `typing.Protocol`（結構子型別，實作端不需繼承）或 `abc.ABC`（名目子型別，未實作抽象方法時無法實例化）表達。
+ 多載 : 同名方法後定義者覆蓋前者。依引數型別分派時使用 `functools.singledispatch`／`singledispatchmethod`；`typing.overload` 只供靜態檢查，不產生多個實作。
+ 泛型 : 3.11 以 `TypeVar` 搭配 `Generic[ItemT]` 撰寫；`class Box[ItemT]` 與 `def first[ItemT]` 語法自 Python 3.12 起提供，不可用。方法回傳自身型別的實例時註記 `typing.Self`（3.11）。型別註記不影響執行。
+ 類別與原型 : Python 以類別建立實例，沒有原型鏈。由既有物件產生新物件時，以 `dataclasses.replace()` 或 `copy.deepcopy()` 替代；需要委派給既有物件時，以 `__getattr__` 將找不到的屬性轉交給內部物件；需要沿後備來源查找值時，以 `collections.ChainMap` 替代。

**要求**

+ SD-2.2 : 一個類別應只有一個引起它變化的原因，對應單一業務角色或利害關係人。避免將業務計算、資料持久化與格式序列化混寫於同一類別；`to_json()`、`save()` 等方法應移出領域類別，由獨立的函式或類別承接。
+ SD-2.3 : 類別、模組與函式應對擴充開放、對修改關閉。新增行為應以新增 `Protocol` 的實作、可呼叫物件或註冊對映的項目達成，避免持續於既有的 `if/elif` 或 `match` 追加分支。擴充點的引入時機見「設計模式」章節。
+ SD-2.4（NON-NEGOTIABLE） : 子型別必須能完全替換其父型別，且不得破壞原有的行為語意；繼承 `ABC` 或一般類別的子類別，以及結構上符合 `Protocol` 的類別，皆受此約束。
  - 覆寫方法不得加嚴前置條件：不得新增必要參數、縮窄參數型別，或拒絕父型別接受的值。
  - 覆寫方法不得放寬後置條件：不得將回傳型別由 `Order` 放寬為 `Order | None`。
  - 不得以 `async def` 覆寫 `def` 方法，或反向覆寫；兩者的回傳值不同。
  - 不得拋出父型別契約未涵蓋的例外，包含以 `raise NotImplementedError` 覆寫不支援的方法。
  - 覆寫方法改以 `asyncio.TaskGroup` 實作時，失敗會以 `ExceptionGroup` 拋出，原本捕捉契約例外的 `except` 攔不到；父型別契約未列出 `ExceptionGroup` 時，必須在方法內轉換。
  - 型別註記無法表達例外與行為語意；父型別的方法須於 docstring 寫明可能拋出的例外與回傳值的意義，作為子型別的契約。
  - `@runtime_checkable` 的 `isinstance()` 只檢查成員是否存在，不得視為已符合契約的證明。
+ SD-2.5 : 不應迫使客戶端依賴不需要的方法；應以多個角色專用的小型 `Protocol`（如 `OrderReader` 與 `OrderWriter`）取代一個通用介面。參數型別應選用足夠的最窄抽象，如 `collections.abc.Iterable`、`Mapping`，而非 `list`、`dict`。
+ SD-2.6 : 抽象的引入時機以 CW-3.4 優先（AR-3）。符合 CW-3.4 的觸發條件前，高階模組可直接依賴具體類別，不應僅為滿足本條目預先建立 `Protocol` 或 `ABC`；符合後，高階模組與低階模組皆應依賴抽象，`Protocol` 應定義於使用它的高階模組。不論是否已引入抽象，具體實作應經由 `__init__` 參數注入，不應於業務類別內建立具體的儲存或網路物件；建立與組裝集中於程式進入點。
+ SD-2.10 : 功能複用應優先以物件組合達成，持有介面參考並委派行為；介面參考的引入時機同 SD-2.6，以 CW-3.4 優先（AR-3），符合觸發條件前可持有具體類別的實例。避免以 mixin 或多重繼承複用實作；多重繼承的方法解析順序（MRO）使實際執行的實作取決於整個繼承結構。繼承用於表達子型別關係，如領域例外的階層。
+ SD-2.11 : 每個單元應僅與直接朋友對話，避免 `order.customer.address.country.code` 這類連續穿越物件的存取；應由直接朋友提供表達意圖的方法。

**共用條目** : CW-2.1、CW-2.2、CW-2.3、CW-2.4、SD-2.1，見「命令式」。

**範例** : 訂單儲存方式已符合 CW-3.4 的觸發條件，因此引入抽象；範例只列出其中一種實作。服務依賴兩個小型 `Protocol`，實作由外部注入；契約寫於 docstring。

```python
from dataclasses import dataclass, replace
from enum import Enum, auto
from typing import Protocol, Self


class OrderStatus(Enum):
    PENDING = "PENDING"
    CONFIRMED = "CONFIRMED"


@dataclass(frozen=True, slots=True, kw_only=True)
class Order:
    order_id: str
    status: OrderStatus

    def confirm(self) -> Self:
        return replace(self, status=OrderStatus.CONFIRMED)


class OrderStorageError(Exception):
    pass


class OrderReader(Protocol):
    def find(self, order_id: str) -> Order | None:
        """查無訂單時回傳 None；無法存取儲存體時拋出 OrderStorageError。"""


class OrderWriter(Protocol):
    def save(self, order: Order) -> None:
        """以 order_id 覆寫既有訂單；無法存取儲存體時拋出 OrderStorageError。"""


class InMemoryOrderRepository:
    def __init__(self) -> None:
        self._orders: dict[str, Order] = {}

    def find(self, order_id: str) -> Order | None:
        """查無訂單時回傳 None。"""
        return self._orders.get(order_id)

    def save(self, order: Order) -> None:
        self._orders[order.order_id] = order


class ConfirmationOutcome(Enum):
    CONFIRMED = auto()
    ORDER_NOT_FOUND = auto()


class OrderConfirmationService:
    def __init__(self, reader: OrderReader, writer: OrderWriter) -> None:
        self._reader = reader
        self._writer = writer

    def confirm(self, order_id: str) -> ConfirmationOutcome:
        """無法存取儲存體時拋出 OrderStorageError。"""
        order = self._reader.find(order_id)
        if order is None:
            return ConfirmationOutcome.ORDER_NOT_FOUND
        self._writer.save(order.confirm())
        return ConfirmationOutcome.CONFIRMED
```

依據 : 軟體設計原則與程式設計範式知識「物件導向（Object-Oriented Programming, OOP）」 × 模組、元件與物件導向設計原理憲章「SD-2.2 SRP」「SD-2.3 OCP」「SD-2.4 LSP」「SD-2.5 ISP」「SD-2.6 DIP」「SD-2.10 組合優於繼承」「SD-2.11 最小知識原則」、設計模式應用原理憲章「CW-3.4 模式選用準則」

### 函數式（Functional Programming, FP）

以純函式的求值與組合表達計算；函式為一級物件，可傳入、回傳與指派。

**要求**

+ CW-2.2（核心為純函式） : 核心業務計算應寫成純函式：相同輸入永遠產生相同輸出，且不修改外部狀態。
  - 純函式不應使用 `global`、`nonlocal`，不應讀取可變的模組變數。
  - 不應修改傳入的 `list`、`dict`、`set`；應使用回傳新值的 `sorted()`、`{**defaults, **overrides}`，而非 `list.sort()`、`dict.update()`。
  - 不應以可變物件作為參數預設值。預設值只在函式定義時求值一次，`def collect(items=[])` 的串列會跨呼叫共享，`def check(now=datetime.now())` 的時間固定於定義當下；改用 `()`、`None`，資料類別欄位使用 `field(default_factory=...)`；3.11 起，不可雜湊的預設值會在定義類別時拋出 `ValueError`。
  - 回傳集合時優先回傳 `tuple`；回傳產生器時，結果只能走訪一次，重複讀取同一回傳值會得到不同內容。

**語言機制**

+ 高階函式 : 以 `collections.abc.Callable` 註記；`map`、`filter` 與推導式皆可表達轉換與過濾，`functools.reduce` 表達摺疊。
+ 柯里化與組合 : Python 沒有內建的柯里化與函式組合運算子，以 `functools.partial` 固定部分引數，以回傳閉包的函式組合多個函式。
+ `lambda` : 只能包含單一運算式；需要名稱或多個敘述時使用 `def`。迴圈內建立的閉包於呼叫時才讀取迴圈變數，以 `partial` 固定當下的值。
+ 惰性求值 : 以產生器運算式與 `itertools` 表達。
+ 單子 : Python 沒有單子語法，以聯集型別（`Success | Failure`）搭配 `match` 表達可能失敗的結果，見 CW-5.3。
+ 遞迴 : Python 沒有尾遞迴最佳化，且遞迴深度受 `sys.getrecursionlimit()` 限制；深度隨資料量成長的計算以迴圈或 `reduce` 表達。

**共用條目** : CW-2.1、CW-2.3、CW-2.4、SD-2.1，見「命令式」；SD-2.3、SD-2.6，見「物件導向」，以函式參數注入行為時同樣適用。

**範例** : 以 `partial` 固定折扣率，以高階函式組合折扣。

```python
from collections.abc import Callable
from decimal import Decimal
from functools import partial, reduce
from typing import Final, TypeAlias

Discount: TypeAlias = Callable[[Decimal], Decimal]

FULL_RATE: Final = Decimal("1")
MEMBER_DISCOUNT_RATE: Final = Decimal("0.05")
SEASONAL_DISCOUNT_RATE: Final = Decimal("0.10")


def apply_discount_rate(rate: Decimal, amount: Decimal) -> Decimal:
    return amount * (FULL_RATE - rate)


def combine_discounts(discounts: tuple[Discount, ...]) -> Discount:
    def apply_all(amount: Decimal) -> Decimal:
        return reduce(lambda discounted, discount: discount(discounted), discounts, amount)

    return apply_all


apply_member_discount: Final = partial(apply_discount_rate, MEMBER_DISCOUNT_RATE)
apply_seasonal_discount: Final = partial(apply_discount_rate, SEASONAL_DISCOUNT_RATE)
apply_member_sale: Final = combine_discounts((apply_member_discount, apply_seasonal_discount))


def calculate_sale_prices(list_prices: tuple[Decimal, ...]) -> tuple[Decimal, ...]:
    return tuple(apply_member_sale(list_price) for list_price in list_prices)
```

依據 : 軟體設計原則與程式設計範式知識「函數式（Functional Programming, FP）」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

### 響應式（Reactive）

以資料流與變化傳播表達計算。Python 標準函式庫沒有可觀察序列（Observable），以 `asyncio` 與非同步產生器替代。

**替代寫法**

| 響應式機制 | Python 3.11 標準函式庫的寫法 |
| --- | --- |
| 資料流 | `collections.abc.AsyncIterator`，以 `async def` 搭配 `yield` 產生，以 `async for` 消費 |
| 訂閱與推送 | 非同步產生器為拉取式；推送以生產端寫入 `asyncio.Queue`、訂閱端讀取表達。多個訂閱者各持有一個佇列；同一佇列的元素只由其中一個讀取者取得 |
| 完成訊號 | `asyncio.Queue` 在 Python 3.11 沒有關閉方法，由生產端將列舉成員作為結束標記放入佇列 |
| 錯誤訊號 | 非同步產生器的例外由 `async for` 向消費端傳播；經由佇列時由 `asyncio.TaskGroup` 傳遞，生產端與訂閱端不在同一個 `TaskGroup` 時，以 `frozen=True` 的 dataclass 將錯誤訊號放入佇列 |
| 運算子組合 | 接收並回傳 `AsyncIterator` 的非同步產生器；標準函式庫沒有現成的 `merge`、`debounce`，`merge` 以多個生產端寫入同一佇列表達，`debounce` 以 `asyncio.wait({task}, timeout=...)` 等待下一個元素，逾時由回傳的集合判斷，不產生例外，此時才送出最後一個元素 |
| 排程器 | 事件迴圈；阻塞式 I/O 會停住整個事件迴圈，以 `asyncio.to_thread()` 移至執行緒，取消等待不會中止已在執行緒中執行的函式；運算密集的工作以 `loop.run_in_executor()` 搭配 `ProcessPoolExecutor` 移至其他行程 |
| 背壓 | `asyncio.Queue(maxsize=...)`；佇列已滿時 `await queue.put()` 暫停生產端。`maxsize` 為 0 時佇列無上限，沒有背壓 |

+ 多個工作以 `asyncio.TaskGroup`（3.11）一起執行，離開 `async with` 區塊前會等待所有工作；任一工作失敗時取消其餘工作，並以 `ExceptionGroup` 拋出例外，以 `except*` 依類別處理。`asyncio.gather()` 拋出第一個例外時，其餘工作繼續執行，由呼叫端取消。
+ 事件迴圈只保留工作的弱參照，`asyncio.create_task()` 的回傳值由呼叫端保存並等待，或改由 `asyncio.TaskGroup` 建立工作。
+ 以 `async with asyncio.timeout(seconds):`（3.11）限制一段等待的時間，逾時時在區塊外得到 `TimeoutError`。
+ 提早離開 `async for` 時，非同步產生器不會立即關閉；以 `contextlib.aclosing()` 包覆可確定執行其 `finally`，持有資源時依 CW-5.4 處理。

**共用條目** : CW-2.1、CW-2.3、CW-2.4、SD-2.1，見「命令式」；CW-2.2 的副作用邊界見「命令式」、純函式見「函數式」，運算子內的轉換與判斷同樣適用；SD-2.3、SD-2.6，見「物件導向」。

**範例** : 有上限的佇列提供背壓，運算子以非同步產生器組合，輸出集中於末端。

```python
import asyncio
from collections.abc import AsyncIterator, Iterable
from dataclasses import dataclass
from enum import Enum, auto
from typing import Final, TypeAlias

CHANNEL_CAPACITY: Final = 100
OVERHEAT_CELSIUS: Final = 80.0


@dataclass(frozen=True, slots=True, kw_only=True)
class SensorReading:
    sensor_id: str
    celsius: float


class StreamSignal(Enum):
    COMPLETED = auto()


ReadingChannel: TypeAlias = asyncio.Queue[SensorReading | StreamSignal]


def is_overheated(reading: SensorReading) -> bool:
    return reading.celsius > OVERHEAT_CELSIUS


async def publish_readings(readings: Iterable[SensorReading], channel: ReadingChannel) -> None:
    for reading in readings:
        await channel.put(reading)
    await channel.put(StreamSignal.COMPLETED)


async def subscribe_readings(channel: ReadingChannel) -> AsyncIterator[SensorReading]:
    while (received := await channel.get()) is not StreamSignal.COMPLETED:
        yield received


async def select_overheated(readings: AsyncIterator[SensorReading]) -> AsyncIterator[SensorReading]:
    async for reading in readings:
        if is_overheated(reading):
            yield reading


async def print_alerts(readings: AsyncIterator[SensorReading]) -> None:
    async for reading in readings:
        print(f"{reading.sensor_id}: {reading.celsius}")


async def monitor(readings: Iterable[SensorReading]) -> None:
    """任一工作失敗時拋出 ExceptionGroup。"""
    channel: ReadingChannel = asyncio.Queue(maxsize=CHANNEL_CAPACITY)
    overheated_readings = select_overheated(subscribe_readings(channel))
    async with asyncio.TaskGroup() as group:
        group.create_task(publish_readings(readings, channel))
        group.create_task(print_alerts(overheated_readings))


if __name__ == "__main__":
    asyncio.run(monitor((SensorReading(sensor_id="boiler-1", celsius=92.5),)))
```

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」「CW-2.2 副作用隔離與純函式優先」「CW-2.3 最小化狀態與變數生命週期」「CW-2.4 消除魔術數字與字串」、模組、元件與物件導向設計原理憲章「SD-2.1 高內聚、低耦合」「SD-2.3 OCP」「SD-2.6 DIP」

## 通用寫法

### CW-1.1 意圖導向命名

+ 變數、函式與類別的名稱應直接說明它代表什麼與做什麼，不應依賴註解解釋。
+ 類別與型別別名應使用 `PascalCase` 名詞（如 `OrderProcessor`）；函式與方法應使用 `snake_case` 動詞或動詞片語（如 `calculate_total_tax`）；常數應使用 `UPPER_SNAKE_CASE`，值為可呼叫物件或 `logger` 的模組層級名稱沿用 `snake_case`。
+ 布林變數，以及回傳布林值的函式與屬性，應以 `is_`、`has_`、`can_` 開頭。
+ 避免 `data`、`info`、`temp`、`flag` 等空泛名稱。
+ 單字母變數應僅用於極短的迴圈索引。推導式變數、`lambda` 參數與 `TypeVar` 應使用描述性名稱（如 `ItemT`）。
+ 理由 : 名稱直接說明意圖時，讀者不需另查註解。

```python
from collections.abc import Iterable
from dataclasses import dataclass
from datetime import datetime


@dataclass(frozen=True, slots=True, kw_only=True)
class Invoice:
    invoice_id: str
    due_at: datetime


def is_overdue(invoice: Invoice, checked_at: datetime) -> bool:
    return checked_at > invoice.due_at


def find_overdue_invoices(invoices: Iterable[Invoice], checked_at: datetime) -> tuple[Invoice, ...]:
    return tuple(invoice for invoice in invoices if is_overdue(invoice, checked_at))
```

### CW-1.3 早返回／衛語句

+ 函式應在開頭先檢查無效條件，並直接 `return` 或 `raise`；避免以巢狀的 `if` 包覆主要流程。
+ `return` 或 `raise` 之後不應再接 `else` 包覆主要流程。
+ `return` 與 `raise` 的選擇依 CW-5.3：可預期的業務分支以回傳值表達，非預期的錯誤以例外表達。
+ 檢查 `None` 應使用 `is None`；`if not value` 對 `0`、空字串與空集合同樣成立。
+ 迴圈內的無效項目應以 `continue` 提早略過，避免加深縮排。
+ 理由 : 無效條件處理完畢後，讀者閱讀主要流程時不需記住外層分支。

```python
from dataclasses import dataclass, replace


class EmptyOrderError(ValueError):
    def __init__(self, order_id: str) -> None:
        super().__init__(f"訂單 {order_id} 沒有品項")


@dataclass(frozen=True, slots=True, kw_only=True)
class Order:
    order_id: str
    skus: tuple[str, ...]
    is_shipped: bool = False


def ship_order(order: Order) -> Order:
    """訂單沒有品項時拋出 EmptyOrderError。"""
    if not order.skus:
        raise EmptyOrderError(order.order_id)
    if order.is_shipped:
        return order

    return replace(order, is_shipped=True)
```

### CW-1.4 單一抽象層級原則

+ 同一個函式內的所有敘述應處於相同的業務或技術抽象層級。
+ 業務流程函式不應混入 `with open(...)`、切片、正規表示式或位元運算等細節，應抽為具名函式。
+ 推導式含有多層 `for` 或內嵌轉換細節時，應將細節抽為具名函式。
+ 理由 : 讀者不需在業務流程與實作細節之間來回切換。

```python
import csv
from collections.abc import Iterable
from dataclasses import dataclass
from decimal import Decimal
from pathlib import Path


@dataclass(frozen=True, slots=True, kw_only=True)
class Invoice:
    invoice_id: str
    total: Decimal


def to_csv_row(invoice: Invoice) -> tuple[str, str]:
    return (invoice.invoice_id, str(invoice.total))


def write_csv_rows(destination: Path, rows: Iterable[tuple[str, str]]) -> None:
    """檔案無法寫入時拋出 OSError。"""
    with destination.open("w", encoding="utf-8", newline="") as csv_file:
        csv.writer(csv_file).writerows(rows)


def export_invoices(invoices: Iterable[Invoice], destination: Path) -> None:
    """檔案無法寫入時拋出 OSError。"""
    rows = tuple(to_csv_row(invoice) for invoice in invoices)
    write_csv_rows(destination, rows)
```

### CW-1.5 解釋性變數

+ 複雜的布林條件或數學運算式應拆解為具明確語意的區域變數。
+ 區間判斷應使用鏈式比較（如 `MIN_AGE <= age < MAX_AGE`）。
+ 拆為變數後，各條件會全部求值，不再有 `and`／`or` 的短路效果；後項依賴前項成立（如先確認非 `None`）時，應先以衛語句處理前項。
+ 理由 : 變數名稱承載運算式的意圖，讀者不需逐項解讀。

```python
from dataclasses import dataclass
from decimal import Decimal
from typing import Final

SENIOR_AGE: Final = 65
LOYAL_MEMBER_YEARS: Final = 3
LARGE_ORDER_AMOUNT: Final = Decimal("1000")


@dataclass(frozen=True, slots=True, kw_only=True)
class Customer:
    age: int
    member_years: int


def is_eligible_for_discount(customer: Customer, order_total: Decimal) -> bool:
    is_senior = customer.age >= SENIOR_AGE
    is_loyal_member = customer.member_years > LOYAL_MEMBER_YEARS
    is_large_order = order_total > LARGE_ORDER_AMOUNT
    return is_senior and is_loyal_member and is_large_order
```

### CW-1.6 自我文件化與有效註解

+ 註解應解釋 Why：業務規則、演算法取捨、規避外部缺陷的原因；不應重複描述程式碼正在做的事。
+ 參數與回傳值的型別應以型別註記表達，不應於註解或 docstring 重複。
+ docstring 應記載簽章無法表達的契約，如可能拋出的例外、`None` 的意義與單位；不應只改寫函式名稱。
+ `# type: ignore`、`# noqa` 應註明具體代碼與原因。
+ 理由 : 過時或與程式碼矛盾的註解比沒有註解更具誤導性。

```python
from decimal import Decimal
from typing import Final

FREE_ORDER_TOTAL: Final = Decimal("0")


def is_payment_required(order_total: Decimal) -> bool:
    # 外部金流 API 收到金額為 0 的請求時會回傳錯誤，故 0 元訂單不送出付款請求
    return order_total != FREE_ORDER_TOTAL
```

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式，四項缺一不可。命令列引數與環境變數同樣須驗證。
+ 輸入違反前置條件時，必須立即以例外中止並回報明確錯誤，訊息須指出欄位名稱與實際值；未通過驗證的輸入不得進入內部狀態。
+ 邊界函式須將 `json.loads()`、`os.environ` 等未驗證的值轉換為 `frozen=True` 的 dataclass，內部只能接收轉換後的型別。
  - 型別註記、dataclass 欄位型別與 `typing.cast()` 在執行期不做檢查，不得視為驗證。
  - 不得以 `assert` 驗證輸入；以 `python -O` 執行時 `assert` 會被移除。
  - 驗證整數時須排除 `bool`；`bool` 是 `int` 的子類別，`isinstance(True, int)` 為真。
  - 驗證浮點數時須以 `math.isfinite()` 排除 `nan` 與 `inf`；`json.loads()` 預設接受 `NaN` 與 `Infinity`，`tomllib` 也接受 `nan` 與 `inf`。
  - 驗證格式須使用 `re.fullmatch()`；`re.match()` 只比對開頭，且 `$` 允許結尾換行。限定 ASCII 數字時須使用 `[0-9]`，`\d` 對字串會比對其他文字系統的數字。
  - `int()` 接受前後空白與底線（如 `" 1_0 "`）；格式不允許這些字元時，須先驗證格式再轉換。
  - 設定檔解析 : TOML 以標準函式庫的 `tomllib`（3.11）讀取，`tomllib.load()` 須傳入以 `"rb"` 開啟的檔案；解析成功只代表語法正確，欄位仍須逐一驗證。
+ AR-1 : 寬容僅限可安全忽略的未知擴充欄位；已知欄位違反型別、範圍或格式時一律快速失敗，不得做猜測式修正，如將負數改為 0，或以 `document.get("quantity", 1)` 補上缺少的必要欄位。
+ 理由 : 避免髒資料污染內部狀態。

```python
import json
import re
from dataclasses import dataclass
from typing import Final

MAX_PAYLOAD_LENGTH: Final = 10_000
ORDER_ID_PATTERN: Final = re.compile(r"ORD-[0-9]{8}")
MIN_QUANTITY: Final = 1
MAX_QUANTITY: Final = 999


class InvalidOrderRequestError(ValueError):
    def __init__(self, field_name: str, received: object) -> None:
        super().__init__(f"欄位 {field_name} 無效，實際值為 {received!r}")


@dataclass(frozen=True, slots=True, kw_only=True)
class OrderRequest:
    order_id: str
    quantity: int


def decode_document(payload: str) -> dict[str, object]:
    """內容過長、不是合法的 JSON 或不是物件時拋出 InvalidOrderRequestError。"""
    if len(payload) > MAX_PAYLOAD_LENGTH:
        raise InvalidOrderRequestError("payload 長度", len(payload))
    try:
        document = json.loads(payload)
    except ValueError as error:
        raise InvalidOrderRequestError("payload", payload) from error
    if not isinstance(document, dict):
        raise InvalidOrderRequestError("payload", document)
    return document


def parse_order_id(received: object) -> str:
    """型別或格式不符時拋出 InvalidOrderRequestError。"""
    if not isinstance(received, str) or ORDER_ID_PATTERN.fullmatch(received) is None:
        raise InvalidOrderRequestError("order_id", received)
    return received


def parse_quantity(received: object) -> int:
    """型別或範圍不符時拋出 InvalidOrderRequestError。"""
    # bool 是 int 的子類別，未排除時 JSON 的 true 會被當成數量 1
    if isinstance(received, bool) or not isinstance(received, int):
        raise InvalidOrderRequestError("quantity", received)
    if not MIN_QUANTITY <= received <= MAX_QUANTITY:
        raise InvalidOrderRequestError("quantity", received)
    return received


def parse_order_request(payload: str) -> OrderRequest:
    """輸入不符合前置條件時拋出 InvalidOrderRequestError。"""
    document = decode_document(payload)
    return OrderRequest(
        order_id=parse_order_id(document.get("order_id")),
        quantity=parse_quantity(document.get("quantity")),
    )
```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 絕不撰寫 `except Exception: pass`、`except* ...: pass`、裸露的 `except:` 搭配空處理，或等效的空處理。
+ 捕捉例外後，至少須以日誌記錄完整上下文，或轉換為具備業務語意的領域例外向上傳遞。
  - 轉換時須使用 `raise DomainError(...) from error` 保留原始例外；不得以 `from None` 隱藏原因而未記錄日誌。
  - 記錄時須包含堆疊與上下文，使用 `logger.exception(...)` 或 `exc_info=True`，並附操作名稱與相關識別碼。
  - `error.add_note()`（3.11）可為例外附加識別碼等上下文，但不得替代上述的記錄或轉換。
+ 例外群組 :
  - `except*` 只處理符合類別的例外，其餘自動向上傳遞；每個 `except*` 區塊同樣須記錄或轉換。
  - 在 `except*` 區塊中拋出的例外，在仍有未處理的例外或多個區塊都拋出例外時，會被包成 `ExceptionGroup`；只拋出一個且群組已全部處理時，3.11.4 起不再包裝。呼叫端因此無法依賴固定的型別；要轉換為單一領域例外時，須使用 `except ExceptionGroup as error:` 搭配 `raise DomainError(...) from error`。
+ 下列寫法同樣吞沒例外，不得使用：
  - `contextlib.suppress(...)` 而未記錄日誌。
  - 於 `finally` 區塊執行 `return`、`break` 或 `continue`，會捨棄傳播中的例外。
  - `__exit__()` 未記錄即回傳真值。
  - `asyncio.gather(..., return_exceptions=True)` 而未檢查結果中的例外。
  - 執行緒池的 `submit()` 或 `asyncio.create_task()` 之後未取得結果；例外保存於 `Future` 或 `Task`，須以 `result()` 或 `await` 取出，非同步工作也可改由 `asyncio.TaskGroup` 建立。
+ 裸露的 `except:` 與 `except BaseException` 會一併捕捉 `KeyboardInterrupt`、`SystemExit` 與 `asyncio.CancelledError`；捕捉後須重新拋出。`asyncio.TaskGroup` 與 `asyncio.timeout()` 依靠取消運作，吞沒 `CancelledError` 會使其無法正確運作。
+ 理由 : 例外被吞沒後，錯誤狀況不再可見，程式在錯誤狀態下繼續執行。

```python
import sqlite3
from dataclasses import dataclass
from decimal import Decimal


class OrderStorageError(Exception):
    def __init__(self, order_id: str) -> None:
        super().__init__(f"訂單 {order_id} 儲存失敗")


@dataclass(frozen=True, slots=True, kw_only=True)
class OrderTotal:
    order_id: str
    total: Decimal


def save_order_total(connection: sqlite3.Connection, order_total: OrderTotal) -> None:
    """無法寫入資料庫時拋出 OrderStorageError。"""
    try:
        with connection:
            connection.execute(
                "UPDATE orders SET total = ? WHERE order_id = ?",
                (str(order_total.total), order_total.order_id),
            )
    except sqlite3.Error as error:
        raise OrderStorageError(order_total.order_id) from error
```

### CW-5.3 不使用異常控制正常流程

+ 例外應僅用於非預期的錯誤狀況；可預期的業務分支應以明確的回傳型別表達，不應以拋出與捕捉例外實作。
  - 查無資料應回傳 `T | None`。
  - 失敗需附帶原因或資料時，應以多個 `frozen=True` dataclass 的聯集型別表達，由呼叫端以 `match` 分支處理。
+ 可預期的缺項應使用 `mapping.get(key)`、`next(iterator, None)`，不應以捕捉 `KeyError`、`StopIteration` 表達業務分支。
+ 標準函式庫以例外回報可預期狀況時（如 `int()` 的 `ValueError`），應於最接近呼叫處捕捉並轉為回傳型別，或依 CW-5.1 轉為邊界錯誤。
+ `match` 不在執行期檢查窮盡性，依聯集型別或列舉分支時，結尾以 `case _` 呼叫 `typing.assert_never()`（3.11），型別檢查器會指出未處理的成員，執行到該處時拋出 `AssertionError`。
+ 理由 : 可預期的分支由回傳型別表達，例外的出現即代表非預期的錯誤。

```python
from dataclasses import dataclass
from decimal import Decimal
from typing import TypeAlias, assert_never


@dataclass(frozen=True, slots=True, kw_only=True)
class Withdrawn:
    remaining_balance: Decimal


@dataclass(frozen=True, slots=True, kw_only=True)
class InsufficientBalance:
    shortfall: Decimal


WithdrawalResult: TypeAlias = Withdrawn | InsufficientBalance


def withdraw(balance: Decimal, amount: Decimal) -> WithdrawalResult:
    if amount > balance:
        return InsufficientBalance(shortfall=amount - balance)
    return Withdrawn(remaining_balance=balance - amount)


def describe_withdrawal(result: WithdrawalResult) -> str:
    match result:
        case Withdrawn(remaining_balance=remaining_balance):
            return f"扣款完成，餘額 {remaining_balance}"
        case InsufficientBalance(shortfall=shortfall):
            return f"餘額不足，尚差 {shortfall}"
        case _:
            assert_never(result)
```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 檔案、資料庫連線、Socket 與鎖等非記憶體資源，必須以 `with` 或 `async with` 管理，並在發生例外時仍保證釋放。
  - 只提供 `close()` 的物件，須以 `contextlib.closing()` 包覆；非同步的 `aclose()` 使用 `contextlib.aclosing()`。
  - `sqlite3.Connection` 的 `with` 只負責提交或回復交易，不關閉連線，關閉須另以 `closing()` 保證。
  - 自訂資源須實作 `__enter__`／`__exit__`，或使用 `@contextlib.contextmanager` 並將 `yield` 置於 `try`／`finally` 之中；缺少 `finally` 時，區塊內的例外會跳過釋放。
  - 物件需長期持有資源時，須自身成為上下文管理器，由建立者以 `with` 使用。
  - 不得依賴 `__del__` 或垃圾回收釋放資源，兩者的執行時機不保證。
+ `ThreadPoolExecutor`、`subprocess.Popen` 與 `tempfile.TemporaryDirectory` 皆為上下文管理器，須同樣以 `with` 使用。
+ 理由 : 釋放只存在於正常路徑時，例外發生即被跳過，資源持續被佔用。

```python
import sqlite3
from collections.abc import Iterator
from contextlib import closing, contextmanager
from pathlib import Path


def load_order_ids(database_path: Path) -> tuple[str, ...]:
    """無法讀取資料庫時拋出 sqlite3.Error。"""
    # sqlite3 連線的 with 只管理交易，不關閉連線
    with closing(sqlite3.connect(database_path)) as connection:
        rows = connection.execute("SELECT order_id FROM orders").fetchall()
    return tuple(order_id for (order_id,) in rows)


@contextmanager
def hold_lock_file(lock_path: Path) -> Iterator[None]:
    """鎖定檔已存在時拋出 FileExistsError。"""
    lock_path.touch(exist_ok=False)
    try:
        yield
    finally:
        lock_path.unlink()
```

### CW-5.5 併發安全與執行緒紀律

+ 避免多執行緒共享可變狀態；優先由各工作回傳自己的結果，再由單一執行緒彙整，或以 `queue.Queue` 傳遞不可變資料。
+ 不應依賴 GIL 保證複合操作的正確性；`counter += 1` 與「先檢查再寫入」皆由多個位元組碼步驟組成，執行緒可在步驟之間切換。
+ `asyncio` 的工作在 `await` 處切換；跨越 `await` 的讀取與寫入應視為共享狀態的複合操作。
+ 理由 : 共享可變狀態是併發競爭的來源；不共享即不需以鎖協調。

```python
from collections.abc import Iterable
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path


def count_lines(source_path: Path) -> int:
    """檔案無法讀取時拋出 OSError，內容不是 UTF-8 時拋出 UnicodeDecodeError。"""
    with source_path.open(encoding="utf-8") as source_file:
        return sum(1 for _ in source_file)


def count_total_lines(source_paths: Iterable[Path]) -> int:
    """任一檔案無法計算時，拋出 count_lines() 的例外。"""
    with ThreadPoolExecutor() as executor:
        return sum(executor.map(count_lines, source_paths))
```

#### 鎖的取得順序

+ 必須共享可變狀態而需要多把鎖時，應確保所有路徑以一致的順序取得；順序取決於引數時，應先依固定鍵值（如帳戶編號）排序再取得。
+ `with first_lock, second_lock:` 由左至右取得，同一組鎖在所有位置應維持相同的書寫順序。
+ `threading.Lock` 不可重入，同一執行緒重複取得會停滯；應避免持鎖時呼叫會取得同一把鎖的方法。

#### 臨界區範圍

+ `with lock:` 區塊應只包含讀寫共享狀態的敘述，與共享狀態無關的計算應移至區塊外。

#### 持有鎖期間的 I/O（NON-NEGOTIABLE）

+ 絕不在持有鎖的期間執行耗時的外部網路 I/O；`threading.Lock` 與 `asyncio.Lock` 皆適用。
+ 須先在鎖外取得結果，再進入 `with lock:` 更新共享狀態。
+ 理由 : 其他等待同一把鎖的執行緒會因外部回應時間而停滯。

```python
from collections.abc import Callable
from decimal import Decimal
from threading import Lock


class ExchangeRateBoard:
    def __init__(self, fetch_rate: Callable[[str], Decimal]) -> None:
        self._fetch_rate = fetch_rate
        self._lock = Lock()
        self._rates: dict[str, Decimal] = {}

    def refresh(self, currency_code: str) -> None:
        latest_rate = self._fetch_rate(currency_code)
        with self._lock:
            self._rates[currency_code] = latest_rate

    def find_rate(self, currency_code: str) -> Decimal | None:
        """尚未取得該幣別的匯率時回傳 None。"""
        with self._lock:
            return self._rates.get(currency_code)
```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 進行任何結構重構前，必須先具備自動化單元測試保護網；缺少時須先補齊測試，再進行重構。
+ 重構必須以小步提交進行，每次提交後須執行測試。
+ 重構不得改變外部可觀察行為。在 Python 中，公開函式的參數名稱與預設值、拋出的例外型別、公開名稱的匯入路徑皆可由呼叫端觀察；改動其中任一項不屬於重構。
+ 型別檢查通過不得代替單元測試；型別註記不在執行期檢查，也不驗證行為。
+ 測試框架與執行命令由規約決定；下例使用標準函式庫的 `unittest`。
+ 理由 : 測試保護網是驗證行為未改變的依據，小步提交使每一步的驗證範圍可控。

重構前先以測試固定目前行為，確認通過後再抽出 `calculate_volume`，每一步提交後重新執行。

```python
import unittest
from typing import Final

VOLUMETRIC_DIVISOR: Final = 5000


def calculate_volume(width_cm: int, height_cm: int, depth_cm: int) -> int:
    return width_cm * height_cm * depth_cm


def calculate_volumetric_weight(width_cm: int, height_cm: int, depth_cm: int) -> float:
    """回傳體積重量，單位為公斤。"""
    return calculate_volume(width_cm, height_cm, depth_cm) / VOLUMETRIC_DIVISOR


class CalculateVolumetricWeightTest(unittest.TestCase):
    def test_divides_volume_by_divisor(self) -> None:
        volumetric_weight = calculate_volumetric_weight(50, 40, 30)

        self.assertEqual(volumetric_weight, 12.0)


if __name__ == "__main__":
    unittest.main()
```

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

本條目只涵蓋語言與標準函式庫層面的寫法。輸入通過 CW-5.1 的驗證後，用於查詢、指令或輸出時仍受本條目約束。

+ 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
  - SQL 的值必須以 DB-API 參數傳入（`sqlite3` 使用 `?`）；不得以 f-string、`%`、`+` 或 `str.format()` 組成敘述。接收敘述的函式參數可註記 `typing.LiteralString`（3.11），由型別檢查器找出非字面值組成的敘述；執行時不檢查，不能替代參數化查詢。
  - 資料表與欄位名稱無法參數化，須由程式內定義的列舉或對映選取，不得取自外部字串。
  - 執行外部程式須以引數串列呼叫 `subprocess.run([...])`，不得將外部資料用於 `shell=True` 或 `os.system()`；引數可能以 `-` 開頭時，在被呼叫程式支援的情況下須以 `--` 分隔選項。
  - 外部資料不得傳入 `eval()`、`exec()`、`pickle.loads()` 或 `marshal.loads()`；資料交換須使用 `json` 等只產生資料的格式。
+ 輸出編碼 : 資料輸出至其他直譯情境前，須依該情境編碼。
  - HTML 內文與以引號包覆的屬性使用 `html.escape()`。
  - URL 的路徑片段使用 `urllib.parse.quote(segment, safe="")`，查詢字串使用 `urllib.parse.urlencode()`。
  - JSON 使用 `json.dumps()`，CSV 使用 `csv.writer`，不得以字串拼接組成。
+ 理由 : 未編碼的輸出與未隔離的外部資料會被當成程式碼或指令執行。

```python
import html
import sqlite3
import subprocess
from pathlib import Path


def find_customer_ids(connection: sqlite3.Connection, customer_name: str) -> tuple[str, ...]:
    """無法讀取資料庫時拋出 sqlite3.Error。"""
    rows = connection.execute(
        "SELECT customer_id FROM customers WHERE name = ?",
        (customer_name,),
    ).fetchall()
    return tuple(customer_id for (customer_id,) in rows)


def render_comment(comment: str) -> str:
    return f"<p>{html.escape(comment)}</p>"


def compress_file(source_path: Path) -> None:
    """指令執行失敗時拋出 subprocess.CalledProcessError。"""
    subprocess.run(["gzip", "--", str(source_path)], check=True)
```

## 設計模式

下列引入時機適用於本章所有條目（CW-3.4、SD-2.3、SD-2.6、AR-3）：

+ 應先寫出直接清晰的實作，如單一函式、`if`／`match` 分支或直接建立物件；不應為尚未出現的變化預先引入設計模式或擴充點。
+ 「業務規則確實出現第二或第三種變體」與「導致既有程式碼頻繁修改」同時成立時，應重構引入對應的設計模式。預期、假設或「未來可能」出現的變體不計入；僅數量達到而未頻繁修改時，優先維持直接實作。
+ 引入的模式應封裝已識別的變化點；變化點尚未明確時，優先維持直接實作，避免為套用模式而套用。
+ 引入時應以重構既有實作的方式進行，並依 CW-5.6 先具備測試。

各條目的範例皆為上述條件成立後的結果。

### CW-3.1 創建型模式

將「建立什麼、如何建立」與使用端分離。Python 的類別本身即為可呼叫物件，可直接作為工廠傳遞。

#### Factory Method / Abstract Factory（工廠方法／抽象工廠）

+ 變化點 : 要建立的具體類別，或必須成套使用的一組類別。
+ 引入時機 : 已有第二或第三種產品，且每次新增皆須修改多處建立物件的條件分支時，應引入工廠；產品須成套替換時，應引入抽象工廠。
+ 直接實作 : 只有一種產品時，直接呼叫建構子。
+ Python 寫法 :
  - 工廠方法以「列舉對應可呼叫物件」的唯讀對映表達，新增產品時新增一個類別與一個對映項目，不需建立 Creator 子類別。
  - 抽象工廠以一個 `Protocol` 宣告各產品的建立方法，或以 `frozen=True` 的 dataclass 收錄同一家族的多個 `Callable`。
  - 替代建構子以 `@classmethod` 表達（如 `Order.from_payload()`），屬靜態工廠方法，不需引入模式。

```python
from collections.abc import Callable, Mapping
from dataclasses import dataclass
from enum import Enum
from types import MappingProxyType
from typing import Final, Protocol

BACKOFF_MULTIPLIER: Final = 2


class RetryPolicy(Protocol):
    def delay_seconds(self, attempt: int) -> float:
        """回傳第 attempt 次重試前的等待秒數；attempt 由 1 起算。"""


@dataclass(frozen=True, slots=True)
class FixedDelay:
    base_seconds: float

    def delay_seconds(self, attempt: int) -> float:
        return self.base_seconds


@dataclass(frozen=True, slots=True)
class LinearDelay:
    base_seconds: float

    def delay_seconds(self, attempt: int) -> float:
        return self.base_seconds * attempt


@dataclass(frozen=True, slots=True)
class ExponentialDelay:
    base_seconds: float

    def delay_seconds(self, attempt: int) -> float:
        return self.base_seconds * BACKOFF_MULTIPLIER**attempt


class RetryPolicyName(Enum):
    FIXED = "fixed"
    LINEAR = "linear"
    EXPONENTIAL = "exponential"


RETRY_POLICY_FACTORIES: Final[Mapping[RetryPolicyName, Callable[[float], RetryPolicy]]] = MappingProxyType(
    {
        RetryPolicyName.FIXED: FixedDelay,
        RetryPolicyName.LINEAR: LinearDelay,
        RetryPolicyName.EXPONENTIAL: ExponentialDelay,
    }
)


def create_retry_policy(policy_name: RetryPolicyName, base_seconds: float) -> RetryPolicy:
    return RETRY_POLICY_FACTORIES[policy_name](base_seconds)
```

依據 : 設計模式應用原理知識「CW-3.1 創建型模式」「Factory Method / Abstract Factory」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Builder（建造者）

+ 變化點 : 相同建構步驟所產生的表示。
+ 引入時機 : 相同的建構步驟已需產生第二或第三種表示，且步驟調整須同步修改每一種表示的程式碼時，應引入 Builder。
+ 直接實作 : 建構子參數眾多且大多可選時，使用 `@dataclass(frozen=True, kw_only=True)` 搭配預設值；具名引數與預設值已提供方法鏈式 Builder 的可讀性與不可變性，參數之間的不變條件於 `__post_init__()` 檢查，不應為此引入 Builder。
+ Python 寫法 : Builder 以 `Protocol` 宣告部件操作，Director 以函式表達。Builder 內部的可變狀態限於建構期間，`build()` 回傳不可變的成品。

```python
import html
from collections.abc import Iterable
from typing import Protocol


class ReportBuilder(Protocol):
    def add_heading(self, heading: str) -> None:
        """依呼叫順序加入標題。"""

    def add_paragraph(self, paragraph: str) -> None:
        """依呼叫順序加入段落。"""

    def build(self) -> str:
        """回傳目前已加入的所有部件。"""


class HtmlReportBuilder:
    def __init__(self) -> None:
        self._fragments: list[str] = []

    def add_heading(self, heading: str) -> None:
        self._fragments.append(f"<h1>{html.escape(heading)}</h1>")

    def add_paragraph(self, paragraph: str) -> None:
        self._fragments.append(f"<p>{html.escape(paragraph)}</p>")

    def build(self) -> str:
        return "".join(self._fragments)


class PlainTextReportBuilder:
    def __init__(self) -> None:
        self._lines: list[str] = []

    def add_heading(self, heading: str) -> None:
        self._lines.append(f"== {heading} ==")

    def add_paragraph(self, paragraph: str) -> None:
        self._lines.append(paragraph)

    def build(self) -> str:
        return "\n".join(self._lines)


def build_sales_report(builder: ReportBuilder, highlights: Iterable[str]) -> str:
    builder.add_heading("銷售報告")
    for highlight in highlights:
        builder.add_paragraph(highlight)
    return builder.build()
```

依據 : 設計模式應用原理知識「CW-3.1 創建型模式」「Builder」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Singleton（單例）

+ 變化點 : 共享實例的建立方式與生命週期。
+ 引入時機 : 已有第二或第三個使用端各自建立同一共享資源，且建立方式的調整須逐一修改這些使用端時，應將實例的建立集中於一處。
+ 直接實作 : 只有一個使用端時，於進入點建立實例並傳入；不可變的共用值使用模組常數，模組由 `sys.modules` 快取，正常匯入時只執行一次。
+ Python 寫法 : 於組裝函式建立唯一實例，再依 SD-2.6 以建構子注入所有使用端，唯一性由組裝處維持。覆寫 `__new__()`、metaclass 或 `get_instance()` 的寫法使依賴不出現在簽章並形成全域狀態，與 SD-2.6 不符，不應使用。

```python
from dataclasses import dataclass
from decimal import Decimal


@dataclass(frozen=True, slots=True, kw_only=True)
class BillingSettings:
    currency_code: str
    tax_rate: Decimal


class InvoiceService:
    def __init__(self, settings: BillingSettings) -> None:
        self._settings = settings

    def calculate_tax(self, taxable_amount: Decimal) -> Decimal:
        return taxable_amount * self._settings.tax_rate


class ReceiptService:
    def __init__(self, settings: BillingSettings) -> None:
        self._settings = settings

    def format_amount(self, amount: Decimal) -> str:
        return f"{self._settings.currency_code} {amount}"


@dataclass(frozen=True, slots=True, kw_only=True)
class BillingApplication:
    invoice_service: InvoiceService
    receipt_service: ReceiptService


def compose_billing_application(settings: BillingSettings) -> BillingApplication:
    return BillingApplication(
        invoice_service=InvoiceService(settings),
        receipt_service=ReceiptService(settings),
    )
```

依據 : 設計模式應用原理知識「CW-3.1 創建型模式」「Singleton」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.6 DIP」

### CW-3.2 結構型模式

以包裝物件持有被包裝物件並轉送請求，被包裝類別的原始碼不變。包裝物件以 `Protocol` 表達共同介面，以組合持有對象（SD-2.10）。

#### Adapter（轉接器）

+ 變化點 : 外部類別或服務的介面。
+ 引入時機 : 同一用途已接入第二或第三種介面不相容的外部類別，且每次接入皆須修改使用端時，應引入 Adapter。
+ 直接實作 : 只有一種外部類別時，將呼叫集中於單一函式。
+ Python 寫法 : 目標介面以 `Protocol` 定義於使用端模組，每個外部類別對應一個以組合持有它的轉接器。外部例外於轉接器內轉換為目標介面契約所列的例外（CW-5.2、SD-2.4）。只轉換單一呼叫時，轉接器可寫為函式。

```python
from collections.abc import Mapping
from dataclasses import dataclass
from typing import Protocol


@dataclass(frozen=True, slots=True, kw_only=True)
class SmsMessage:
    phone_number: str
    body: str


class SmsDeliveryError(Exception):
    pass


class SmsSender(Protocol):
    def send(self, message: SmsMessage) -> None:
        """送出一則簡訊；供應商無法送出時拋出 SmsDeliveryError。"""


class PositionalSmsClient(Protocol):
    def push(self, phone_number: str, body: str) -> None:
        """第一家供應商的用戶端介面；無法送出時拋出 ConnectionError。"""


class DocumentSmsClient(Protocol):
    def dispatch(self, document: Mapping[str, str]) -> None:
        """第二家供應商的用戶端介面；無法送出時拋出 TimeoutError。"""


class PositionalSmsAdapter:
    def __init__(self, client: PositionalSmsClient) -> None:
        self._client = client

    def send(self, message: SmsMessage) -> None:
        """供應商無法送出時拋出 SmsDeliveryError。"""
        try:
            self._client.push(message.phone_number, message.body)
        except ConnectionError as error:
            raise SmsDeliveryError("第一家供應商無法送出簡訊") from error


class DocumentSmsAdapter:
    def __init__(self, client: DocumentSmsClient) -> None:
        self._client = client

    def send(self, message: SmsMessage) -> None:
        """供應商無法送出時拋出 SmsDeliveryError。"""
        try:
            self._client.dispatch({"to": message.phone_number, "text": message.body})
        except TimeoutError as error:
            raise SmsDeliveryError("第二家供應商無法送出簡訊") from error
```

依據 : 設計模式應用原理知識「CW-3.2 結構型模式」「Adapter」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.10 組合優於繼承」

#### Decorator（裝飾者）

+ 變化點 : 附加於同一元件的職責及其組合。
+ 引入時機 : 同一元件已需附加第二或第三種可獨立組合的職責（如日誌、重試），且每次增減皆須修改元件本身時，應引入 Decorator。
+ 直接實作 : 只有一種附加職責時，直接寫於呼叫端或元件內。
+ Python 寫法 :
  - 元件為物件時，裝飾者實作相同的 `Protocol` 並持有內層物件，組裝順序決定職責的執行順序。
  - 元件為函式時，使用 `@decorator` 語法；包裝函式應以 `functools.wraps()` 保留名稱與 docstring，並以 `ParamSpec` 保留參數型別。`@decorator` 於定義時套用，不隨執行期組裝而改變。

```python
import logging
from decimal import Decimal
from typing import Final, Protocol

MAX_ATTEMPTS: Final = 3

logger: Final = logging.getLogger(__name__)


class RateSourceUnavailableError(Exception):
    pass


class RateSource(Protocol):
    def find_rate(self, currency_code: str) -> Decimal | None:
        """查無幣別時回傳 None；來源無法存取時拋出 RateSourceUnavailableError。"""


class LoggingRateSource:
    def __init__(self, inner: RateSource) -> None:
        self._inner = inner

    def find_rate(self, currency_code: str) -> Decimal | None:
        """查無幣別時回傳 None；來源無法存取時拋出 RateSourceUnavailableError。"""
        logger.info("查詢匯率 %s", currency_code)
        return self._inner.find_rate(currency_code)


class RetryingRateSource:
    def __init__(self, inner: RateSource) -> None:
        self._inner = inner

    def find_rate(self, currency_code: str) -> Decimal | None:
        """查無幣別時回傳 None；重試後仍無法存取時拋出 RateSourceUnavailableError。"""
        for attempt in range(1, MAX_ATTEMPTS):
            try:
                return self._inner.find_rate(currency_code)
            except RateSourceUnavailableError:
                logger.warning("匯率 %s 第 %d 次查詢失敗", currency_code, attempt, exc_info=True)
        return self._inner.find_rate(currency_code)


def add_resilience(source: RateSource) -> RateSource:
    return LoggingRateSource(RetryingRateSource(source))
```

依據 : 設計模式應用原理知識「CW-3.2 結構型模式」「Decorator」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.10 組合優於繼承」

#### Facade（外觀）

+ 變化點 : 子系統的組成與呼叫順序。
+ 引入時機 : 已有第二或第三個使用端重複相同的子系統呼叫順序，且子系統調整須逐一修改這些使用端時，應引入 Facade。
+ 直接實作 : 只有一個使用端時，由該使用端的流程函式直接串接。
+ Python 寫法 : 以一個函式，或注入各子系統的類別表達。Facade 只協調順序，不加入業務計算（SD-2.2）；`__init__.py` 重新匯出名稱只提供單一匯入位置，不協調呼叫。

```python
from typing import Protocol


class CheckoutServiceError(Exception):
    pass


class Inventory(Protocol):
    def reserve(self, order_id: str) -> None:
        """保留訂單所需的庫存；服務無法存取時拋出 CheckoutServiceError。"""


class Payments(Protocol):
    def charge(self, order_id: str) -> None:
        """對訂單請款；服務無法存取時拋出 CheckoutServiceError。"""


class Shipments(Protocol):
    def schedule(self, order_id: str) -> None:
        """為訂單安排出貨；服務無法存取時拋出 CheckoutServiceError。"""


class CheckoutFacade:
    def __init__(self, inventory: Inventory, payments: Payments, shipments: Shipments) -> None:
        self._inventory = inventory
        self._payments = payments
        self._shipments = shipments

    def check_out(self, order_id: str) -> None:
        """任一服務無法存取時拋出 CheckoutServiceError，其後的步驟不執行。"""
        self._inventory.reserve(order_id)
        self._payments.charge(order_id)
        self._shipments.schedule(order_id)
```

依據 : 設計模式應用原理知識「CW-3.2 結構型模式」「Facade」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Proxy（代理）

+ 變化點 : 對真實物件的存取控制，如延遲建立、快取或權限檢查。
+ 引入時機 : 已出現第二或第三種存取控制需求，且每次調整皆須修改真實物件或所有使用端時，應引入 Proxy。
+ 直接實作 : 單一屬性的延遲計算使用 `functools.cached_property`，純函式的結果快取使用 `functools.lru_cache`，不需引入 Proxy。
+ Python 寫法 : 代理與真實物件實作相同的 `Protocol`，並遵守同一份契約（SD-2.4）。延遲建立時，代理接收建立真實物件的 `Callable`。`cached_property` 將結果寫入實例的 `__dict__`，不能用於未保留 `__dict__` 的 `slots` 類別。以 `__getattr__()` 轉送所有屬性的動態代理，靜態型別檢查器無法核對其介面。

```python
from collections.abc import Callable
from functools import cached_property
from typing import Protocol


class DocumentStore(Protocol):
    def find(self, document_id: str) -> str | None:
        """查無文件時回傳 None。"""


class LazyDocumentStore:
    def __init__(self, open_store: Callable[[], DocumentStore]) -> None:
        self._open_store = open_store

    @cached_property
    def _store(self) -> DocumentStore:
        return self._open_store()

    def find(self, document_id: str) -> str | None:
        """查無文件時回傳 None。"""
        return self._store.find(document_id)


class CachingDocumentStore:
    def __init__(self, store: DocumentStore) -> None:
        self._store = store
        self._cached_documents: dict[str, str] = {}

    def find(self, document_id: str) -> str | None:
        """查無文件時回傳 None；查無的結果不快取。"""
        cached_document = self._cached_documents.get(document_id)
        if cached_document is not None:
            return cached_document
        document = self._store.find(document_id)
        if document is not None:
            self._cached_documents[document_id] = document
        return document
```

依據 : 設計模式應用原理知識「CW-3.2 結構型模式」「Proxy」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

### CW-3.3 行為型模式

將條件分支所選擇的行為抽為可替換的單元。行為只含單一操作且不需狀態時，Python 以函式表達；需要狀態或多個操作時，以 `Protocol` 的實作表達。

#### Strategy（策略）

+ 變化點 : 完成同一件事的演算法。
+ 引入時機 : 已有第二或第三種演算法，且每次新增皆修改同一段條件分支時，應引入 Strategy。
+ 直接實作 : 只有一種演算法時寫為單一函式；分支少且穩定時維持 `if` 或 `match`。
+ Python 寫法 : 單一操作的策略以函式與 `Callable` 型別別名表達，不需建立類別；策略帶有設定值時，以 `functools.partial` 或 `frozen=True` 的 dataclass 固定。選取以「列舉對應函式」的唯讀對映表達。

```python
from collections.abc import Callable, Mapping
from decimal import Decimal
from enum import Enum, auto
from types import MappingProxyType
from typing import Final, TypeAlias

PricingRule: TypeAlias = Callable[[Decimal], Decimal]

MEMBER_PRICE_RATIO: Final = Decimal("0.95")
WHOLESALE_PRICE_RATIO: Final = Decimal("0.80")


class CustomerTier(Enum):
    REGULAR = auto()
    MEMBER = auto()
    WHOLESALE = auto()


def price_for_regular(list_price: Decimal) -> Decimal:
    return list_price


def price_for_member(list_price: Decimal) -> Decimal:
    return list_price * MEMBER_PRICE_RATIO


def price_for_wholesale(list_price: Decimal) -> Decimal:
    return list_price * WHOLESALE_PRICE_RATIO


PRICING_RULES: Final[Mapping[CustomerTier, PricingRule]] = MappingProxyType(
    {
        CustomerTier.REGULAR: price_for_regular,
        CustomerTier.MEMBER: price_for_member,
        CustomerTier.WHOLESALE: price_for_wholesale,
    }
)


def calculate_total(list_prices: tuple[Decimal, ...], pricing_rule: PricingRule) -> Decimal:
    return sum(map(pricing_rule, list_prices), Decimal("0"))


def calculate_total_for_tier(list_prices: tuple[Decimal, ...], customer_tier: CustomerTier) -> Decimal:
    return calculate_total(list_prices, PRICING_RULES[customer_tier])
```

依據 : 設計模式應用原理知識「CW-3.3 行為型模式」「Strategy」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### State（狀態）

+ 變化點 : 隨狀態改變的行為與轉移規則。
+ 引入時機 : 已有第二或第三種狀態各自具有不同行為，且多個操作重複相同的狀態分支、新增狀態須逐一修改時，應引入 State。
+ 直接實作 : 只有轉移規則不同、行為相同時，使用 `Enum` 搭配「（狀態, 事件）對應下一狀態」的對映。
+ Python 寫法 : 每個狀態為實作同一 `Protocol` 的 `frozen=True` 類別，事件方法回傳下一個狀態；Context 以 `replace()` 產生新實例，不原地改寫。執行期改寫 `__class__` 的寫法使物件型別隨時間改變，不應使用（CW-2.3）。

```python
from __future__ import annotations

from dataclasses import dataclass, replace
from typing import Protocol, Self


class SubscriptionState(Protocol):
    def has_access(self) -> bool:
        """回傳此狀態是否可使用服務。"""

    def on_payment_succeeded(self) -> SubscriptionState:
        """回傳付款成功後的狀態。"""

    def on_payment_failed(self) -> SubscriptionState:
        """回傳付款失敗後的狀態。"""


@dataclass(frozen=True, slots=True)
class TrialState:
    def has_access(self) -> bool:
        return True

    def on_payment_succeeded(self) -> SubscriptionState:
        return ActiveState()

    def on_payment_failed(self) -> SubscriptionState:
        return SuspendedState()


@dataclass(frozen=True, slots=True)
class ActiveState:
    def has_access(self) -> bool:
        return True

    def on_payment_succeeded(self) -> SubscriptionState:
        return self

    def on_payment_failed(self) -> SubscriptionState:
        return SuspendedState()


@dataclass(frozen=True, slots=True)
class SuspendedState:
    def has_access(self) -> bool:
        return False

    def on_payment_succeeded(self) -> SubscriptionState:
        return ActiveState()

    def on_payment_failed(self) -> SubscriptionState:
        return self


@dataclass(frozen=True, slots=True, kw_only=True)
class Subscription:
    subscription_id: str
    state: SubscriptionState

    def record_payment_success(self) -> Self:
        return replace(self, state=self.state.on_payment_succeeded())

    def record_payment_failure(self) -> Self:
        return replace(self, state=self.state.on_payment_failed())
```

依據 : 設計模式應用原理知識「CW-3.3 行為型模式」「State」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、函式、控制流與局部結構原理憲章「CW-2.3 最小化狀態與變數生命週期」

#### Observer（觀察者）

+ 變化點 : 對同一事件作出反應的對象。
+ 引入時機 : 同一事件已有第二或第三個反應對象，且每次增減皆須修改事件來源時，應引入 Observer。
+ 直接實作 : 只有一個反應對象時，由流程函式直接呼叫。
+ Python 寫法 :
  - 觀察者以接收事件的 `Callable` 表達，事件以 `frozen=True` 的 dataclass 表達（推送模型）。
  - `subscribe()` 回傳取消訂閱的函式；主題持有觀察者的強參照，未取消訂閱的觀察者不會被回收。
  - 通知時走訪觀察者的 `tuple` 副本，避免回呼中增減訂閱影響走訪。
  - 觀察者拋出的例外會中止後續通知並向上傳遞；需要繼續通知其餘觀察者時，依 CW-5.2 記錄每一個例外。
  - 非同步的資料流見「響應式」。

```python
from collections.abc import Callable
from dataclasses import dataclass
from functools import partial
from typing import TypeAlias


@dataclass(frozen=True, slots=True, kw_only=True)
class OrderPlaced:
    order_id: str
    customer_id: str


OrderPlacedObserver: TypeAlias = Callable[[OrderPlaced], None]


class OrderPlacedPublisher:
    def __init__(self) -> None:
        self._observers: list[OrderPlacedObserver] = []

    def subscribe(self, observer: OrderPlacedObserver) -> Callable[[], None]:
        """回傳取消訂閱的函式；重複呼叫該函式時拋出 ValueError。"""
        self._observers.append(observer)
        return partial(self._observers.remove, observer)

    def publish(self, event: OrderPlaced) -> None:
        """觀察者拋出的例外會中止後續通知，並向上傳遞。"""
        for observer in tuple(self._observers):
            observer(event)


def print_confirmation(event: OrderPlaced) -> None:
    print(f"通知客戶 {event.customer_id}")


def print_picking_request(event: OrderPlaced) -> None:
    print(f"揀貨 {event.order_id}")


def create_order_publisher() -> OrderPlacedPublisher:
    publisher = OrderPlacedPublisher()
    publisher.subscribe(print_confirmation)
    publisher.subscribe(print_picking_request)
    return publisher
```

依據 : 設計模式應用原理知識「CW-3.3 行為型模式」「Observer」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Command（命令）

+ 變化點 : 待執行、排隊、記錄或撤銷的請求。
+ 引入時機 : 已有第二或第三種請求需排隊、記錄或撤銷，且每次新增皆須修改發出端或執行端的分支時，應引入 Command。
+ 直接實作 : 立即執行且不需撤銷的請求，直接呼叫函式。
+ Python 寫法 : 只需延後執行時，以 `functools.partial` 或閉包表達；需要撤銷、記錄或序列化時，以 `frozen=True` 的 dataclass 實作含 `execute()` 與 `undo()` 的 `Protocol`。

```python
from collections import Counter
from dataclasses import dataclass
from typing import Protocol


class StockLedger:
    def __init__(self) -> None:
        self._quantities: Counter[str] = Counter()

    def adjust(self, sku: str, change: int) -> None:
        self._quantities[sku] += change

    def quantity_of(self, sku: str) -> int:
        return self._quantities[sku]


class StockCommand(Protocol):
    def execute(self) -> None:
        """套用庫存異動。"""

    def undo(self) -> None:
        """還原 execute() 所做的異動。"""


@dataclass(frozen=True, slots=True, kw_only=True)
class ReceiveStock:
    ledger: StockLedger
    sku: str
    quantity: int

    def execute(self) -> None:
        self.ledger.adjust(self.sku, self.quantity)

    def undo(self) -> None:
        self.ledger.adjust(self.sku, -self.quantity)


@dataclass(frozen=True, slots=True, kw_only=True)
class IssueStock:
    ledger: StockLedger
    sku: str
    quantity: int

    def execute(self) -> None:
        self.ledger.adjust(self.sku, -self.quantity)

    def undo(self) -> None:
        self.ledger.adjust(self.sku, self.quantity)


class StockCommandHistory:
    def __init__(self) -> None:
        self._executed_commands: list[StockCommand] = []

    def run(self, command: StockCommand) -> None:
        command.execute()
        self._executed_commands.append(command)

    def undo_last(self) -> None:
        if not self._executed_commands:
            return
        self._executed_commands.pop().undo()
```

依據 : 設計模式應用原理知識「CW-3.3 行為型模式」「Command」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Template Method（模板方法）

+ 變化點 : 固定流程中的個別步驟。
+ 引入時機 : 已有第二或第三個流程共用相同的步驟順序、只有個別步驟不同，且順序調整須逐一修改時，應抽出骨架。
+ 直接實作 : 只有一個流程時，以單一流程函式串接步驟。
+ Python 寫法 : 依 SD-2.10，骨架優先寫為函式，可變步驟以 `Protocol` 物件或 `Callable` 傳入；步驟順序固定於骨架函式，步驟的提供者無法改變順序。掛鉤步驟以具有預設值的 `Callable` 參數表達。

```python
from dataclasses import dataclass
from decimal import Decimal
from typing import Protocol


@dataclass(frozen=True, slots=True, kw_only=True)
class Receipt:
    receipt_id: str
    amount: Decimal


class ReceiptSections(Protocol):
    def render_title(self, receipt: Receipt) -> str:
        """回傳單行標題。"""

    def render_footer(self, receipt: Receipt) -> str:
        """回傳單行頁尾。"""


class PurchaseReceiptSections:
    def render_title(self, receipt: Receipt) -> str:
        return f"購買收據 {receipt.receipt_id}"

    def render_footer(self, receipt: Receipt) -> str:
        return "謝謝惠顧"


class RefundReceiptSections:
    def render_title(self, receipt: Receipt) -> str:
        return f"退款收據 {receipt.receipt_id}"

    def render_footer(self, receipt: Receipt) -> str:
        return "款項將退回原付款方式"


def render_receipt(receipt: Receipt, sections: ReceiptSections) -> str:
    return "\n".join(
        (
            sections.render_title(receipt),
            f"金額 {receipt.amount}",
            sections.render_footer(receipt),
        )
    )
```

依據 : 設計模式應用原理知識「CW-3.3 行為型模式」「Template Method」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.10 組合優於繼承」

## 治理

+ 效力 : 本指南依憲章展開；同一事項另有規約規範時，以規約為準；本指南未規範的事項，依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目與細則，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離本指南強度為應的條目時，須於規約設計時說明衝突與理由，並於規約中制定規範；標示為可選手法者，規約可自行取捨。
+ 交由規約決定 : 參數過多的門檻、測試框架與執行命令。
+ 修訂程序 : 憲章或知識文件修訂、Python 目標版本變更時，須重新生成本指南並經開發人員確認，再重跑依本指南展開的規約與其後的程式撰寫。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其內容未經說明不偏離本指南；撰寫程式時，於虛擬碼新舊比對與風險評估核對變更是否符合本指南。`NON-NEGOTIABLE` 條目須逐條核對。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄嚴謹等級的範式、通用寫法與設計模式條目。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。
  - 1.1.0 : 次要版本，語言版本由 Python 3.10 改為 3.11；補充 `asyncio.TaskGroup`、`asyncio.timeout()`、例外群組與 `except*`、`add_note()`、`tomllib`、`enum.StrEnum`、`typing.assert_never()`、`typing.Self` 與 `typing.LiteralString` 的寫法，響應式範例改用 `TaskGroup`，範例補上說明 `None` 與例外的 docstring，Adapter 範例補上例外轉換；SD-2.4 補上不得以 `async def` 覆寫 `def` 方法。條目、強度與不採用範圍不變，故不列為主要版本；範例不再相容於 3.10。
  - 1.2.0 : 次要版本，AR-3 依憲章納入 SD-2.10，補上介面參考的引入時機；優先採用組合的要求不變。

**Version**: 1.2.0 | **Ratified**: 2026-12-22 | **Last Amended**: 2026-12-28
