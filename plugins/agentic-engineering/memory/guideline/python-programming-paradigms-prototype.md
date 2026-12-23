# Python 語言範式指南（原型）

+ 依據 : 模組、元件與物件導向設計原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 軟體設計原則與程式設計範式知識

## 適用等級

### 等級與用途

+ 等級 : 原型。
+ 用途 : 驗證想法與一次性腳本，以最直接的寫法完成功能。
+ 語言版本 : Python 3.11；範例只使用該版本的語法與標準函式庫。
+ 同一次產出只指定一個等級，不同時指定其他等級的 Python 語言範式指南；專案可存放多個等級。

### 不採用的條目

+ 不採用下列條目：
  - SD-2.1、SD-2.2、SD-2.3、SD-2.5、SD-2.6、SD-2.10、SD-2.11
  - CW-1.1、CW-1.2、CW-1.3、CW-1.4、CW-1.5、CW-1.6
  - CW-2.1、CW-2.2、CW-2.3、CW-2.4
  - CW-3.4
  - CW-5.3
  - CW-5.5 除細則「持有鎖期間的 I/O」以外的內容
+ 理由 : 程式生命週期短，結構與可讀性的投入難以回收。
+ 界限 : 不採用只限強度為應或可選手法的條目；標示 `NON-NEGOTIABLE` 的條目與細則一律適用，不因等級為原型而放寬。

## 範式

Python 是多範式語言，同一支程式可混用下列範式。標為「實踐」的內容描述 Python 的寫法，不具約束力；標為「要求」的內容具約束力。

### 命令式（Imperative）

一次性腳本多半以命令式完成：由上而下的陳述加上少量函式，即可表達整個流程。

+ 實踐 :
  - 可變狀態 : 變數是綁定到物件的名稱，指派改變的是綁定，不是複製物件；`b = a` 之後修改同一個 `list`，兩個名稱都看得到變化，需要獨立副本時使用 `a.copy()` 或 `copy.deepcopy(a)`。
  - 預設引數 : 預設值只在函式定義時求值一次，`def f(items=[])` 的串列會跨呼叫共用；常見寫法是預設為 `None`，在函式內建立新串列。
  - 條件分支 : 簡單條件使用 `if`／`elif`；依資料形狀分支時使用 `match`，同時完成比對與拆解。`case` 中的單純名稱是綁定而非比較，比對常數時使用字面值或帶點名稱（如 `Color.RED`）。
  - 迴圈 : `for` 直接走訪可迭代物件；需要索引時用 `enumerate()`，並行走訪用 `zip()`，加上 `strict=True` 時長度不一致會拋出 `ValueError`。
  - 程序抽象 : 重複的步驟抽成模組層級的 `def` 函式；腳本入口放在 `if __name__ == "__main__":` 之下，匯入時便不會執行。
  - 記憶體配置 : Python 不提供直接控制記憶體位置的語法；需要緊湊的數值或位元組資料時，以 `array.array`、`bytearray` 與 `memoryview` 替代。

```python
def run(commands: list[tuple[str, int]]) -> int:
    total = 0
    for command in commands:
        match command:
            case ("add", amount):
                total += amount
            case ("sub", amount):
                total -= amount
            case _:
                raise ValueError(f"未知的指令: {command!r}")
    return total


if __name__ == "__main__":
    print(run([("add", 5), ("sub", 2)]))
```

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）」

### 物件導向（Object-Oriented Programming, OOP）

資料與操作緊密相關，或同一操作有多種實作時，類別是直接的寫法；只有一兩個函式的腳本用不到類別。

#### 要求：SD-2.4 LSP（里氏替換原則）（NON-NEGOTIABLE）

子型別必須能夠完全替換其父型別，且不得破壞程式原有的行為語意。子型別包含繼承類別的子類別，以及實作 `abc.ABC` 或 `typing.Protocol` 的類別。

+ 不得加嚴前置條件 :
  - 覆寫方法必須接受父類別方法接受的所有引數；新增的參數必須有預設值。
  - 可用關鍵字傳入的參數不得改名，否則以關鍵字呼叫的呼叫端會得到 `TypeError`。
  - 不得拒絕父類別契約允許的值，例如父類別接受空串列時，子類別不得對空串列拋出例外。
+ 不得放寬後置條件 :
  - 回傳值必須落在父類別承諾的型別與範圍內；父類別承諾回傳 `int` 時，子類別不得回傳 `None`。
  - `def` 方法不得覆寫為 `async def`，因為呼叫端會取得協程而非結果。
+ 不得拋出父類別契約未涵蓋的例外 :
  - 子類別實作產生的其他例外，須轉換為契約所列的例外或其子類別。
  - 子類別改以 `asyncio.TaskGroup` 實作時，失敗會以 `ExceptionGroup` 拋出，原本捕捉契約例外的 `except` 攔不到；父類別契約未列出 `ExceptionGroup` 時，須在方法內轉換。
  - 不得以 `raise NotImplementedError` 或將方法設為 `None` 的方式停用父類別已提供的行為。
+ 理由 : 呼叫端依父型別的契約撰寫；Python 執行時不檢查覆寫是否相容，違反契約的子型別要到呼叫時才會出錯，或默默產生錯誤結果。

#### 實踐

+ 封裝 : Python 沒有強制的存取修飾詞，以單底線前綴（`_total`）表示內部屬性；雙底線前綴只做名稱改寫，用於避免子類別撞名。需要在存取時加入邏輯時，以 `@property` 取代公開屬性，呼叫端寫法不變。
+ 資料類別 : 以保存資料為主的類別使用 `@dataclass`，自動產生 `__init__`、`__repr__` 與 `__eq__`；可變的欄位預設值寫為 `field(default_factory=list)`；3.11 起，不可雜湊的預設值會在定義類別時拋出 `ValueError`。
+ 繼承 : 以 `class Child(Base):` 宣告，`super()` 依方法解析順序（MRO）呼叫上層實作。
+ 多型 :
  - 鴨子型別 : 呼叫端只使用物件的方法，不要求共同父類別；要把介面寫成型別時，用 `typing.Protocol`（結構相符即可）或 `abc.ABC` 加 `@abstractmethod`（缺少實作時無法建立實例）。
  - 泛型 : 3.11 以 `TypeVar` 搭配 `Generic[T]` 撰寫；方法回傳自身型別的實例時標註 `typing.Self`（3.11）。型別標註不影響執行。
  - 多載 : 同名函式的後者會覆蓋前者，沒有依簽章分派的多載；以預設引數、`functools.singledispatch`（依第一個引數的型別分派）或 `match` 替代。
+ 類別與原型 : Python 以類別建立實例，沒有原型鏈。由既有物件產生新物件時，以 `dataclasses.replace()` 或 `copy.deepcopy()` 替代；需要委派給既有物件時，以 `__getattr__` 將找不到的屬性轉交給內部物件；需要沿後備來源查找值時，以 `collections.ChainMap` 替代。

```python
import json
from abc import ABC, abstractmethod
from pathlib import Path


class ExportError(Exception):
    """匯出失敗。"""


class Exporter(ABC):
    @abstractmethod
    def export(self, rows: list[str], path: Path) -> int:
        """寫出 rows（可為空）並回傳筆數；失敗時拋出 ExportError。"""


class JsonExporter(Exporter):
    def export(self, rows: list[str], path: Path) -> int:
        try:
            with path.open("w", encoding="utf-8") as file:
                json.dump(rows, file)
        except OSError as exc:
            raise ExportError(f"JSON 匯出失敗: path={path}") from exc
        return len(rows)
```

依據 : 軟體設計原則與程式設計範式知識「物件導向（Object-Oriented Programming, OOP）」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

### 函數式（Functional Programming, FP）

資料轉換與計算以函數式撰寫時，不需要追蹤中間狀態，也容易在互動式直譯器中逐段試驗。

+ 實踐 :
  - 純函數 : 計算函式只使用參數並回傳新值，讀檔、列印與網路呼叫留在腳本外層；Python 不檢查純度，靠寫法維持。
  - 不可變性 : 以 `tuple`、`frozenset`、`NamedTuple` 或 `@dataclass(frozen=True)` 表示不變的資料，以 `dataclasses.replace()` 產生修改後的新值。`frozen=True` 只阻擋欄位重新指派，欄位中的 `list` 仍可被修改，因此欄位改用 `tuple`。
  - 高階函數 : 函式可直接傳遞與回傳；映射與過濾多以推導式撰寫，已有現成函式時 `map(str, items)` 同樣簡潔。`lambda` 只能包含單一表達式，常用於 `sorted(key=...)`。
  - 彙總 : `sum()`、`max()`、`any()`、`math.prod()` 涵蓋多數情況，其餘使用 `functools.reduce()`。
  - 惰性求值 : 生成器表達式與 `yield` 逐一產生元素，適合大型資料；生成器只能走訪一次。
  - 柯里化與組合 : 沒有內建的柯里化與組合運算子，以 `functools.partial()` 固定部分引數，以巢狀呼叫或串接生成器替代組合。
  - 閉包 : 迴圈中建立的閉包在呼叫時才讀取變數，全部會看到最後的值；以預設引數 `lambda x, n=n: x + n` 或 `partial()` 固定當下的值。
  - 遞迴 : CPython 不做尾呼叫最佳化，且有遞迴深度上限；深度隨資料量成長的計算改以迴圈撰寫。
  - 單子 : 標準函式庫沒有單子型別；以 `X | None` 或數個 `dataclass` 的聯集表示可能的結果，再以 `match` 或 `is None` 分支處理。

```python
from collections.abc import Iterable
from dataclasses import dataclass, replace
from functools import partial


@dataclass(frozen=True)
class Item:
    name: str
    cents: int


def discount(item: Item, percent: int) -> Item:
    return replace(item, cents=item.cents * (100 - percent) // 100)


def total(items: Iterable[Item]) -> int:
    return sum(item.cents for item in items)


items = (Item("pen", 1000), Item("book", 3000))
print(total(map(partial(discount, percent=10), items)))  # 3600
```

依據 : 軟體設計原則與程式設計範式知識「函數式（Functional Programming, FP）」

### 響應式（Reactive）

標準函式庫沒有可觀察序列（Observable）與其運算子，以 `asyncio` 的佇列與非同步生成器替代。只處理一批既有資料的腳本，用一般迴圈即可。

+ 適用要求 : SD-2.4（以類別實作 `AsyncIterator` 等介面時）。
+ 實踐 :
  - 資料流 : 以 `async def` 搭配 `yield` 的非同步生成器表示隨時間產生的序列，以 `async for` 消費；這是由消費端拉取的模型。
  - 訂閱與推送 : 生產端以 `await queue.put(item)` 推送至 `asyncio.Queue`，消費端等待 `await queue.get()`；一個佇列元素只會被一個消費端取得，要廣播時為每個訂閱者各建一個佇列。
  - 完成與錯誤 : 以哨兵值（如 `None`）表示完成。生產端與消費端以 `asyncio.TaskGroup`（3.11）一起執行，離開 `async with` 區塊前會等待所有任務；任一任務失敗時取消其餘任務，並以 `ExceptionGroup` 拋出例外，以 `except*` 依類別處理。
  - 運算子組合 : map 與 filter 寫成接收並產生非同步序列的生成器；merge 由多個生產端寫入同一佇列達成；debounce 以 `asyncio.wait({task}, timeout=...)` 等待下一個元素，逾時由回傳的集合判斷，不產生例外。
  - 逾時 : 以 `async with asyncio.timeout(seconds):`（3.11）限制一段等待的時間，逾時時在區塊外得到 `TimeoutError`。
  - 排程 : 協程在單一執行緒的事件迴圈中執行，`time.sleep()` 等阻塞呼叫會停住所有協程；等待改用 `asyncio.sleep()`，阻塞函式改以 `await asyncio.to_thread(func, ...)` 執行。
  - 背壓 : `asyncio.Queue(maxsize=n)` 滿載時 `put()` 會等待，使生產端配合消費端的速度；預設的 `maxsize=0` 沒有上限。

```python
import asyncio
from collections.abc import AsyncIterator, Iterable


async def produce(queue: asyncio.Queue[int | None], values: Iterable[int]) -> None:
    for value in values:
        await queue.put(value)
    await queue.put(None)


async def stream(queue: asyncio.Queue[int | None]) -> AsyncIterator[int]:
    while (value := await queue.get()) is not None:
        yield value


async def only_even(source: AsyncIterator[int]) -> AsyncIterator[int]:
    async for value in source:
        if value % 2 == 0:
            yield value


async def consume(queue: asyncio.Queue[int | None]) -> None:
    async for value in only_even(stream(queue)):
        print(value)


async def main() -> None:
    queue: asyncio.Queue[int | None] = asyncio.Queue(maxsize=2)
    async with asyncio.TaskGroup() as group:
        group.create_task(produce(queue, range(6)))
        group.create_task(consume(queue))


if __name__ == "__main__":
    asyncio.run(main())
```

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

## 安全底線

本章條目皆為必須，一次性腳本同樣適用。範例中的上限、範圍與逾時數值僅為示意，實際數值由規約決定。

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 來自使用者介面、外部 API、設定檔或訊息佇列的輸入，必須在進入程式的位置驗證型別、長度、範圍與格式。在 Python 中包含 `input()`、`sys.argv`、`os.environ`、設定檔內容與 HTTP 回應。
+ 違反前置條件時，必須立即拋出例外中止執行，訊息指出欄位名稱與實際值；不得改用預設值、猜測格式或只記錄警告後繼續。
+ 未通過驗證的輸入不得進入內部狀態，例如物件屬性、快取或資料庫。
+ 未定義的擴充欄位可安全忽略時予以忽略；已定義的欄位不符時一律失敗。
+ Python 寫法 :
  - 型別 : 型別標註在執行時不檢查，必須以程式碼驗證。`bool` 是 `int` 的子類別，要排除 `True` 時使用 `type(value) is int`。
  - 長度 : 讀取前先限制大小，以 `read(limit + 1)` 判斷是否超過上限。
  - 範圍 : 寫為 `if not (low <= value <= high)`，`NaN` 才會被拒絕；`json.loads()` 預設接受 `NaN` 與 `Infinity`，`tomllib` 也接受 `nan` 與 `inf`。
  - 格式 : 使用 `re.fullmatch()`；`re.match()` 不檢查結尾，`$` 也允許結尾換行。
  - 設定檔解析 : TOML 以標準函式庫的 `tomllib`（3.11）讀取，`tomllib.load()` 須傳入以 `"rb"` 開啟的檔案；解析成功只代表語法正確，欄位仍須逐一驗證。
  - 不得以 `assert` 驗證輸入，因為 `python -O` 會移除 `assert`。
+ 理由 : 避免髒資料污染內部狀態；及早失敗也讓錯誤停在來源處。

```python
import json
import re
from dataclasses import dataclass
from pathlib import Path

MAX_BYTES = 10_000


class ConfigError(Exception):
    """設定檔內容不符規定。"""


@dataclass(frozen=True)
class Config:
    job: str
    timeout: int


def load_config(path: Path) -> Config:
    try:
        with path.open("rb") as file:
            raw = file.read(MAX_BYTES + 1)
    except OSError as exc:
        raise ConfigError(f"無法讀取設定檔: {path}") from exc
    if len(raw) > MAX_BYTES:
        raise ConfigError(f"設定檔超過 {MAX_BYTES} 位元組: {path}")
    try:
        data = json.loads(raw)
    except ValueError as exc:
        raise ConfigError(f"設定檔不是有效的 JSON: {path}") from exc
    if not isinstance(data, dict):
        raise ConfigError(f"設定檔最上層須為物件: {type(data).__name__}")

    job, timeout = data.get("job"), data.get("timeout")
    if not isinstance(job, str) or not re.fullmatch(r"[a-z0-9-]{1,32}", job):
        raise ConfigError(f"job 格式錯誤: {job!r}")
    if type(timeout) is not int or not (1 <= timeout <= 60):
        raise ConfigError(f"timeout 須為 1 到 60 的整數: {timeout!r}")
    return Config(job, timeout)
```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 絕不撰寫 `except ...: pass`，也不得以 `contextlib.suppress()` 達成相同效果。
+ 捕捉例外後，至少須執行下列其中一項：
  - 以 `logger.exception()` 記錄堆疊與上下文（操作名稱、相關識別碼）。
  - 以 `raise DomainError(...) from exc` 轉換為具備業務語意的例外，保留原始例外。
+ `exc.add_note()`（3.11）可為例外附加識別碼等上下文，但不能替代上述的記錄或轉換。
+ 不得在捕捉後直接 `return None`、`continue` 或回傳預設值而未記錄。
+ 容易默默吞沒例外的寫法 :
  - 裸 `except:` 與 `except BaseException:` 會攔下 `KeyboardInterrupt`、`SystemExit` 與 `asyncio.CancelledError`；須改為捕捉具體的例外類別，攔下上述例外時須重新拋出。`asyncio.TaskGroup` 與 `asyncio.timeout()` 依靠取消運作，吞沒 `CancelledError` 會使其行為異常。
  - `finally` 區塊中的 `return`、`break`、`continue` 會丟棄傳遞中的例外，不得使用。
  - `__exit__()` 回傳真值會抑制例外，不得在未記錄時回傳真值。
  - `executor.submit()` 的例外保存在 `Future` 中，須呼叫 `result()` 取得；`asyncio.create_task()` 的結果須以 `await` 取得，或改由 `asyncio.TaskGroup` 建立任務；`gather(return_exceptions=True)` 的回傳值須逐一檢查例外。
+ 例外群組 :
  - `except*` 只處理符合類別的例外，其餘自動向上傳遞；每個 `except*` 區塊同樣須記錄或轉換，不得寫為 `except* ...: pass`。
  - 在 `except*` 區塊中拋出的例外，在仍有未處理的例外或多個區塊都拋出例外時，會被包成 `ExceptionGroup`；只拋出一個且群組已全部處理時，3.11.4 起不再包裝。呼叫端因此無法依賴固定的型別；要轉換為單一領域例外時，使用 `except ExceptionGroup as exc:` 搭配 `raise DomainError(...) from exc`。
+ 沒有要補充的資訊時不必捕捉，讓例外終止腳本並印出堆疊，即符合本條。
+ 理由 : 例外被吞沒後錯誤不再可見，程式會在錯誤狀態下繼續執行，原型得出的結論也不可信。

```python
import logging
import sqlite3

logger = logging.getLogger(__name__)


class OrderSaveError(Exception):
    """訂單儲存失敗。"""


def save_order(conn: sqlite3.Connection, order_id: int, cents: int) -> None:
    try:
        with conn:
            conn.execute("INSERT INTO orders (id, cents) VALUES (?, ?)", (order_id, cents))
    except sqlite3.Error as exc:
        raise OrderSaveError(f"訂單儲存失敗: order_id={order_id}") from exc


def import_order(conn: sqlite3.Connection, order_id: int, cents: int) -> int:
    try:
        save_order(conn, order_id, cents)
    except OrderSaveError:
        logger.exception("匯入訂單中止: order_id=%s", order_id)
        return 1
    return 0
```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 檔案、資料庫連線、網路 Socket 與鎖等非記憶體資源，必須以 `with` 或 `async with` 管理，確保發生例外時仍會釋放。
+ 不得依賴垃圾回收關閉資源，也不得只在函式最後一行呼叫 `close()`。
+ Python 寫法 :
  - 直接支援 `with` : `open()`、`socket.socket()`、`urllib.request.urlopen()`、`subprocess.Popen()`、`tempfile.TemporaryDirectory()`、`ThreadPoolExecutor()`、`threading.Lock()`。
  - `sqlite3` : `with conn:` 只負責提交或回復交易，不會關閉連線；必須另以 `contextlib.closing()` 關閉。
  - 只有 `close()` 的物件 : 以 `contextlib.closing()` 包裝。
  - 需要多個步驟釋放的資源 : 以 `@contextmanager` 或 `@asynccontextmanager` 包裝，釋放動作寫在 `finally`。
  - 持有資源的非同步生成器 : 可能提前離開迴圈時，以 `contextlib.aclosing()` 包裝，否則清理時間不確定。
+ 理由 : 釋放動作只存在於正常路徑時，例外會跳過釋放，資源持續被佔用。

```python
import asyncio
import sqlite3
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager, closing


def count_orders(db_path: str) -> int:
    with closing(sqlite3.connect(db_path)) as conn:
        return conn.execute("SELECT COUNT(*) FROM orders").fetchone()[0]


@asynccontextmanager
async def connect(
    host: str, port: int
) -> AsyncIterator[tuple[asyncio.StreamReader, asyncio.StreamWriter]]:
    reader, writer = await asyncio.open_connection(host, port)
    try:
        yield reader, writer
    finally:
        writer.close()
        await writer.wait_closed()
```

### CW-5.5 併發安全與執行緒紀律：持有鎖期間的 I/O（NON-NEGOTIABLE）

本等級只採用 CW-5.5 的此項細則。

+ 絕不在持有鎖的期間執行耗時的外部網路 I/O；`with lock:` 區塊內不得呼叫 `urlopen()`、`socket` 收發或遠端資料庫查詢，也不得呼叫內部會執行這些動作的函式。
+ `asyncio.Lock` 同樣適用：`async with lock:` 區塊內不得 `await` 外部網路呼叫。
+ 先在鎖外完成網路呼叫並取得結果，再進入 `with lock:` 更新共享狀態。
+ 理由 : 等待同一把鎖的執行緒或協程，會因外部回應時間而一起停滯。

```python
import json
import threading
from urllib.parse import urlencode
from urllib.request import urlopen

MAX_BYTES = 10_000
_stock: dict[str, int] = {}
_lock = threading.Lock()


def refresh_stock(sku: str) -> None:
    url = "https://api.example.com/stock?" + urlencode({"sku": sku})
    with urlopen(url, timeout=5) as response:  # 鎖外執行網路 I/O
        raw = response.read(MAX_BYTES + 1)
    if len(raw) > MAX_BYTES:
        raise ValueError(f"庫存回應過長: sku={sku!r}")
    data = json.loads(raw)
    quantity = data.get("quantity") if isinstance(data, dict) else None
    if type(quantity) is not int or not (0 <= quantity <= 1_000_000):
        raise ValueError(f"quantity 不符規定: {quantity!r}")

    with _lock:  # 只更新共享狀態
        _stock[sku] = quantity
```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 進行任何結構重構前，必須先具備自動化單元測試；缺少測試時先補齊並確認通過，再開始重構。標準函式庫的寫法為 `unittest`，以 `python -m unittest` 執行。
+ 重構必須以小步提交進行，每次提交後執行測試。
+ 重構指不改變外部可觀察行為、只改善內部結構的變更；新增功能或改變行為不屬於重構。不做重構的一次性腳本，不因本條而需要補測試。
+ Python 寫法 : 重新命名與搬移函式的錯誤要到執行該行時才會出現，測試必須實際執行被重構的程式碼，只確認模組可匯入並不足夠。
+ 理由 : 測試是確認行為未改變的依據；小步提交使失敗時的檢查範圍可控。

```python
import unittest


def slugify(title: str) -> str:
    return "-".join(title.lower().split())


class SlugifyTest(unittest.TestCase):
    def test_joins_words_with_hyphen(self) -> None:
        self.assertEqual(slugify("  Hello  World "), "hello-world")

    def test_blank_title_returns_empty_string(self) -> None:
        self.assertEqual(slugify("   "), "")


if __name__ == "__main__":
    unittest.main()
```

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

通過 CW-5.1 驗證的資料，用於查詢、指令或輸出時仍受本條約束。

+ 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
  - SQL : 以參數化查詢傳值，`sqlite3` 使用 `?` 或 `:name`；不得以 f-string、`%` 或 `+` 將外部資料組入敘述。資料表與欄位名稱無法參數化，須由程式內的固定對照表選出。接收敘述的函式參數可標註 `typing.LiteralString`（3.11），由型別檢查器找出非字面值組成的敘述；執行時不檢查，不能替代參數化查詢。
  - 外部指令 : `subprocess.run()` 以串列傳入引數，外部資料不得進入 `shell=True` 的字串，也不得傳給 `os.system()`；以 `--` 分隔選項與資料，避免資料被當成選項（該指令支援時）。
  - 動態執行 : 外部資料不得傳入 `eval()`、`exec()` 或 `pickle.loads()`；交換資料使用 `json`。
  - 正規表示式 : 外部文字作為比對內容時，先以 `re.escape()` 處理。
+ 輸出編碼 : 資料輸出至其他直譯情境前，須依該情境編碼。
  - HTML : `html.escape()`，屬性值另須加上引號。
  - URL : 查詢字串使用 `urllib.parse.urlencode()`，路徑片段使用 `urllib.parse.quote(value, safe="")`。
  - JSON 與 CSV : 使用 `json.dumps()` 與 `csv.writer()`，不得自行拼接字串。
+ 理由 : 未編碼的輸出與未隔離的外部資料會被當成程式碼或指令執行，造成注入與跨站腳本等漏洞。

```python
import html
import sqlite3
import subprocess

QUERIES = {
    "name": "SELECT name FROM users WHERE city = ? ORDER BY name",
    "newest": "SELECT name FROM users WHERE city = ? ORDER BY id DESC",
}


def list_users(conn: sqlite3.Connection, city: str, sort: str) -> list[str]:
    if sort not in QUERIES:
        raise ValueError(f"sort 不支援: {sort!r}")
    return [name for (name,) in conn.execute(QUERIES[sort], (city,))]


def render(names: list[str]) -> str:
    return "<ul>" + "".join(f"<li>{html.escape(name)}</li>" for name in names) + "</ul>"


def git_log(path: str) -> str:
    result = subprocess.run(
        ["git", "log", "--max-count=10", "--", path],
        check=True, capture_output=True, text=True,
    )
    return result.stdout
```

## 治理

+ 效力 : 同一事項另有規約規範時，以規約為準；規約未規範的事項依本指南，本指南未規範的事項依憲章，已列為不採用的條目除外。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的要求，規約只能加嚴，不得放寬或覆寫。
+ 修訂程序 : 修訂經開發人員確認後生效；憲章或知識文件修訂時，重新生成本指南，並重跑依本指南展開的規約與其後的程式撰寫。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字修正等非語意改進。
+ 合規審查 : 撰寫規約與程式時，核對「安全底線」各條目與 SD-2.4；「實踐」的內容不作為審查項目。
+ 版本紀錄 :
  - 1.0.0 : 初版。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。
  - 1.1.0 : 次要版本，語言版本由 Python 3.10 改為 3.11；補充 `asyncio.TaskGroup`、`asyncio.timeout()`、例外群組與 `except*`、`add_note()`、`tomllib`、`typing.Self` 與 `typing.LiteralString` 的寫法，響應式範例改用 `TaskGroup`。條目、強度與不採用範圍不變，故不列為主要版本；範例不再相容於 3.10。

**Version**: 1.1.0 | **Ratified**: 2026-12-22 | **Last Amended**: 2026-12-23
