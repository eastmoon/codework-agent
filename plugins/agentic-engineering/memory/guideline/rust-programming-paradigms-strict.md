# Rust 語言範式指南（嚴謹）

+ 依據 : 模組、元件與物件導向設計原理憲章, 函式、控制流與局部結構原理憲章, 整潔程式碼與可讀性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 設計模式應用原理憲章, 軟體設計原則與程式設計範式知識, 設計模式應用原理知識

## 適用等級

+ 等級 : 嚴謹。
+ 用途 : 用於長期維護、多人協作的系統，要求結構可擴充且變更影響可控。
+ 語言版本 : Rust 1.85（edition 2024）；範例只使用該版本的語法與標準函式庫。
+ 不採用的條目 : 無。
+ 選用 : 同一次產出只指定一個等級，不同時指定其他等級的 Rust 語言範式指南；專案可存放多個等級。
+ 讀法 :
  - 要求後的括號為所依據的憲章條目編號；標示 `NON-NEGOTIABLE` 者，規約僅能加嚴，不得放寬或覆寫。
  - 標示「實踐」的內容描述 Rust 的寫法，沒有憲章條目規範，不構成要求。
  - 本指南未界定的數值（如參數過多的門檻、佇列容量、重試次數）由規約決定；範例中的數值僅供示意。
  - 每段範例為獨立的模組；範例中的 trait 與設計模式皆以已符合本指南「設計模式」章節的引入時機為前提。

## 範式

Rust 是多範式語言：命令式的陳述與迴圈、以 `struct`、`enum`、`trait` 表達的物件導向、以閉包與迭代器表達的函數式，以及以通道表達的響應式可並存於同一系統。同一項要求只於最先出現的範式寫明，其後的範式只列條目編號。

### 命令式（Imperative）

以改變狀態的陳述序列描述計算。Rust 的 `let` 綁定預設不可變，`mut` 使狀態改變在宣告處可見；`if`、`match`、`loop` 皆為運算式，可直接產生值。

+ 可變狀態（CW-2.3） :
  - 應預設使用不可變的 `let` 與 `&T`；僅在確實需要變更時才使用 `let mut`、`&mut T`。
  - 變數應宣告在最接近首次使用的位置。依條件決定的值，應以 `if`／`match` 運算式一次綁定，不應先宣告 `let mut` 再於分支中指派。
  - 可變綁定的作用域應限縮至需要變更的區塊，例如以區塊運算式 `let table = { let mut table = ...; ...; table };` 於建構完成後轉為不可變綁定。
  - 修改資料結構或值物件時，應回傳新實例：以取得所有權的 `self` 方法回傳 `Self`，或以結構更新語法 `Self { field, ..self }` 建立；不應以 `&mut self` 方法或公開的可變欄位直接修改既有實例。
  - `&mut self` 只用於職責本身即為累積或持有狀態的型別，例如緩衝區、歷史紀錄、註冊表，以及標準 trait 所規定的簽章（如 `Iterator::next`）。
  - 內部可變性（`Cell`、`RefCell`）使 `&self` 方法也能改變狀態，應只在確實需要時使用，並封裝於型別內部，不應出現於公開簽章。
+ 程序抽象（CW-2.1） :
  - 每個函式應只完成一件事；串接流程的函式應將各步驟委派給單一職責的函式，本身不實作步驟細節。
  - 函式的參數數量盡量控制在 0～3 個以內（可選手法）。
  - 參數過多時，應封裝為參數物件：以具名欄位的 `struct` 傳入，不應以元組代替。「過多」的門檻由規約決定。沒有跨欄位不變條件的參數物件可公開欄位，使呼叫端以具名欄位建立。
  - 避免以 `bool` 參數切換執行路徑，應拆分為兩個語意明確的函式。將 `bool` 改為二值 `enum`，但函式仍依其切換整條路徑者，同樣應拆分。
+ 具名常數（CW-2.4） :
  - 具備業務含義的常數與閾值，應定義為 `const`；一組互斥的狀態碼應定義為 `enum`，不應以字串或整數字面值表示。
  - 常數名稱或型別應帶出單位，例如 `BASE_FEE_CENTS` 或 `Duration`。
  - 同一業務值於多處使用時，應引用同一個 `const` 或 `enum`。與特定型別相關者，優先定義為該型別的關聯常數。
  - 對自有的狀態 `enum` 進行 `match` 時，應逐一列出變體，避免以 `_` 涵蓋，使新增狀態時由編譯器指出所有須處理的位置。
+ 理由 : 可變範圍越小、參數與常數的語意越明確，閱讀單一函式即可推斷其行為；窮舉的 `match` 使遺漏的狀態成為編譯錯誤。
+ 反例 :
  - 於函式開頭集中宣告多個 `let mut`，其中部分只指派一次。
  - `render(&report, true)`，呼叫端無法從 `true` 得知語意。
  - `if status == "SHIPPED"` 以字面值比對狀態碼。
+ 實踐（執行模型） : 值的配置位置由型別與所有權決定：區域值位於堆疊，`Box`、`Vec`、`String` 的內容位於堆積，所有權移動不複製堆積內容。迴圈以 `for` 走訪迭代器，不使用索引時不產生逐項的索引邊界檢查。
  - 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 命令式：執行模型」
+ 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 命令式」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」、「CW-2.3 最小化狀態與變數生命週期」、「CW-2.4 消除魔術數字與字串」

範例 : 以參數物件、具名常數與運算式綁定計算運費。

```rust
const FREE_SHIPPING_THRESHOLD_CENTS: u64 = 100_000;
const BASE_FEE_CENTS: u64 = 8_000;
const EXPRESS_SURCHARGE_CENTS: u64 = 5_000;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DeliverySpeed {
    Standard,
    Express,
}

#[derive(Debug, Clone)]
pub struct ShippingFeeRequest {
    pub subtotal_cents: u64,
    pub speed: DeliverySpeed,
}

pub fn calculate_shipping_fee_cents(request: &ShippingFeeRequest) -> u64 {
    let is_free_shipping = request.subtotal_cents >= FREE_SHIPPING_THRESHOLD_CENTS;
    let base_fee_cents = if is_free_shipping { 0 } else { BASE_FEE_CENTS };
    let surcharge_cents = match request.speed {
        DeliverySpeed::Standard => 0,
        DeliverySpeed::Express => EXPRESS_SURCHARGE_CENTS,
    };

    base_fee_cents + surcharge_cents
}
```

範例 : 逐行讀取時重用同一個緩衝區，屬確實需要變更的情形；可變綁定只存在於此函式。

```rust
use std::io::{self, BufRead};

const COMMENT_PREFIX: char = '#';

pub fn count_active_lines(mut reader: impl BufRead) -> io::Result<usize> {
    let mut active_count = 0;
    let mut line = String::new();
    while reader.read_line(&mut line)? > 0 {
        if is_active_line(&line) {
            active_count += 1;
        }
        line.clear();
    }

    Ok(active_count)
}

fn is_active_line(line: &str) -> bool {
    let content = line.trim();
    let is_comment = content.starts_with(COMMENT_PREFIX);

    !content.is_empty() && !is_comment
}
```

### 物件導向（Object-Oriented Programming）

將狀態與操作該狀態的行為結合為一體。Rust 以 `struct`／`enum` 定義狀態、以 `impl` 定義行為、以 `trait` 定義介面，封裝的邊界是模組而非型別：私有欄位在同一模組內仍可存取。Rust 不支援類別繼承，替代寫法見「組合取代繼承」。

+ 封裝與內聚（SD-2.1） :
  - 操作相同資料或因同一原因修改的型別與函式，應集中於同一個 `mod`。
  - 項目應預設為私有，僅在需要時提升為 `pub(super)`、`pub(crate)` 或 `pub`；模組對外應只公開窄小、穩定的介面，內部子模組不公開，必要的型別以 `pub use` 重新匯出。
  - 具有不變條件的型別，欄位應為私有，並由建構函式與方法維持不變條件；不應提供回傳 `&mut` 內部欄位的方法。
+ 單一職責（SD-2.2） :
  - 一個 `struct` 或 `mod` 應只有一個引起它變化的原因。
  - 避免在同一型別中混寫業務計算、資料持久化與格式序列化；持久化與序列化應置於各自的型別或模組，領域型別不依賴它們。
+ 開放封閉（SD-2.3） :
  - 應對擴充開放、對修改關閉：以 trait 或閉包參數承接新增的行為，避免不斷在既有的 `match` 追加分支。
  - 變體集合封閉，或尚未符合擴充點的引入時機（CW-3.4，見「設計模式」）時，以 `enum` 搭配窮舉的 `match` 直接實作。
+ 里氏替換（SD-2.4）（NON-NEGOTIABLE） :
  - trait 的每個實作必須能完全替換其他實作，不得破壞 trait 契約的行為語意。Rust 沒有子類別，父型別對應 trait（含 supertrait），子型別對應實作該 trait 的型別。
  - 實作不得加嚴 trait 方法的前置條件、不得放寬後置條件，亦不得回傳契約未涵蓋的錯誤或引發契約未涵蓋的 panic。
  - trait 方法的前置條件、後置條件、錯誤與 panic 條件須寫於 trait 的文件註解，作為判斷替換性的依據；不支援的方法不得以 `unimplemented!()` 或 `todo!()` 充當實作。
  - 實作標準 trait 時須遵守其文件契約，例如 `a == b` 時兩者的 `Hash` 結果須相同，`Ord` 須與 `PartialOrd`、`Eq` 一致。
+ 介面隔離（SD-2.5） :
  - 應採用多個專用的小 trait，不應以一個 trait 涵蓋所有操作；使用端的泛型界限應只列出實際使用的 trait。
  - 同時需要多種能力的使用端，以 `T: OrderReader + OrderWriter` 組合界限，不應為此建立合併的大型 trait。
+ 依賴反轉（SD-2.6） :
  - 高階模組與低階模組皆應依賴抽象；trait 應定義於使用它的高階模組，由低階模組實作，且簽章不出現低階型別（如特定資料庫的錯誤型別）。
  - 依賴應由建構函式傳入。編譯期即可決定實作時，優先以泛型參數（靜態分派）持有；須在執行期選擇或存放不同具體型別時，以 `Box<dyn Trait>` 或 `Arc<dyn Trait>` 持有。
  - 符合 CW-3.4 的觸發條件前，高階模組可直接依賴具體型別，不應僅為滿足本項預先建立 trait；符合後，應引入 trait。
+ 組合取代繼承（SD-2.10） :
  - 功能複用應以持有欄位並委派行為的方式達成。
  - 共通行為以 trait 的預設方法提供，預設方法只依賴同一 trait 的其他方法；介面之間的「is-a」關係以 supertrait（`trait A: B`）表達。
  - 不應以實作 `Deref` 指向內部欄位的方式模擬繼承；`Deref` 只用於智慧指標性質的型別。
+ 最小知識（SD-2.11） :
  - 方法應只與自身欄位、參數與自行建立的值互動；需要深層資料時，由直接持有者提供語意明確的方法。
  - 避免 `order.customer().address().city()` 這類暴露內部結構的鏈式呼叫。迭代器配接器與建造者的方法鏈每一步都作用於同一抽象，不暴露內部結構，不屬此限。
+ 亦適用 : CW-2.1、CW-2.3、CW-2.4。
+ 理由 : trait 契約明確且依賴方向一致時，新增或替換實作不牽動使用端；封裝於模組內的狀態，其不變條件只需檢視該模組即可確認。
+ 反例 :
  - `OrderService` 同時計算金額、寫入檔案並輸出 JSON 字串。
  - 唯讀的報表模組依賴同時包含寫入方法的 trait。
  - trait 契約載明查無資料回傳 `Ok(None)`，某個實作卻回傳 `Err`。
+ 實踐（參數多型與特設多型） : 泛型以單型化為每個具體型別產生程式碼，屬靜態分派；`dyn Trait` 於執行期經由虛擬函式表分派，且只適用於符合 dyn 相容性的 trait。Rust 沒有函式多載，同名操作對應多種型別時，以 trait 的多個實作表達，例如為多個來源型別實作 `From`。
  - 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 物件導向：多型」
+ 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 物件導向」 × 模組、元件與物件導向設計原理憲章「SD-2.1 高內聚、低耦合」、「SD-2.2 SRP」、「SD-2.3 OCP」、「SD-2.4 LSP」、「SD-2.5 ISP」、「SD-2.6 DIP」、「SD-2.10 組合優於繼承」、「SD-2.11 最小知識原則」

範例 : 以私有欄位封裝、以組合持有地址，並由 `Order` 直接提供目的地城市。

```rust
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Address {
    city: String,
}

impl Address {
    pub fn new(city: String) -> Self {
        Self { city }
    }

    pub fn city(&self) -> &str {
        &self.city
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Order {
    shipping_address: Address,
    total_cents: u64,
}

impl Order {
    pub fn new(shipping_address: Address, total_cents: u64) -> Self {
        Self { shipping_address, total_cents }
    }

    pub fn destination_city(&self) -> &str {
        self.shipping_address.city()
    }

    pub fn change_shipping_address(self, shipping_address: Address) -> Self {
        Self { shipping_address, ..self }
    }
}
```

範例 : 儲存方式已出現多種變體，由高階模組定義專用的小 trait，並以建構函式注入實作。

```rust
use std::collections::HashMap;
use std::error::Error;
use std::fmt;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub struct OrderId(pub u64);

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Order {
    pub id: OrderId,
    pub total_cents: u64,
}

#[derive(Debug)]
pub struct OrderStoreError {
    order_id: OrderId,
    source: Box<dyn Error + Send + Sync>,
}

impl OrderStoreError {
    pub fn new(order_id: OrderId, source: Box<dyn Error + Send + Sync>) -> Self {
        Self { order_id, source }
    }
}

impl fmt::Display for OrderStoreError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "訂單 {} 存取失敗", self.order_id.0)
    }
}

impl Error for OrderStoreError {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        Some(&*self.source)
    }
}

pub trait OrderReader {
    /// 查無訂單時回傳 `Ok(None)`；實作不得引發 panic。
    ///
    /// # Errors
    ///
    /// 儲存媒介無法讀取時回傳 `OrderStoreError`。
    fn find_order(&self, order_id: OrderId) -> Result<Option<Order>, OrderStoreError>;
}

pub trait OrderWriter {
    /// 識別碼已存在時以新內容取代；實作不得引發 panic。
    ///
    /// # Errors
    ///
    /// 儲存媒介無法寫入時回傳 `OrderStoreError`。
    fn save_order(&mut self, order: Order) -> Result<(), OrderStoreError>;
}

pub struct OrderReport<R> {
    reader: R,
}

impl<R: OrderReader> OrderReport<R> {
    pub fn new(reader: R) -> Self {
        Self { reader }
    }

    pub fn describe_order(&self, order_id: OrderId) -> Result<Option<String>, OrderStoreError> {
        let order = self.reader.find_order(order_id)?;

        Ok(order.map(|order| format!("訂單 {} 總額 {} 分", order.id.0, order.total_cents)))
    }
}

#[derive(Debug, Default)]
pub struct InMemoryOrderStore {
    orders: HashMap<OrderId, Order>,
}

impl OrderReader for InMemoryOrderStore {
    fn find_order(&self, order_id: OrderId) -> Result<Option<Order>, OrderStoreError> {
        Ok(self.orders.get(&order_id).cloned())
    }
}

impl OrderWriter for InMemoryOrderStore {
    fn save_order(&mut self, order: Order) -> Result<(), OrderStoreError> {
        self.orders.insert(order.id, order);
        Ok(())
    }
}
```

### 函數式（Functional Programming）

以函式的求值與組合描述計算。Rust 不在型別上標示純函式，純度由簽章與內容共同維持：參數為值或 `&T`、結果由回傳值表達，且內容不執行 I/O、不讀取時間，也不使用內部可變性。

+ 純函數與無副作用（CW-2.2） :
  - 核心業務計算應寫成純函式：相同輸入永遠產生相同輸出，且不修改外部狀態。簽章應以值或 `&T` 接收輸入、以回傳值表達結果，不應以 `&mut` 參數輸出結果。
  - 資料庫讀寫、網路請求、檔案 I/O 與系統時間讀取應集中於程式邊界；核心不應呼叫 `SystemTime::now()`、`Instant::now()`、`std::env::var`、`std::fs`、`std::net`，也不應讀寫可變的 `static`。
  - 核心需要時間、設定或檔案內容時，優先由邊界取得後以參數傳入。
  - 傳入迭代器配接器（`map`、`filter`、`fold`）的閉包應為純函式；要執行副作用時，應於邊界以 `for` 迴圈明確寫出。
  - `HashMap`、`HashSet` 的走訪順序不固定，核心的輸出若與順序有關，應改用 `BTreeMap`、`BTreeSet` 或先排序，以維持相同輸入產生相同輸出。
+ 不可變性 : 適用 CW-2.3，見「命令式」。
+ 亦適用 : CW-2.1、CW-2.4、SD-2.3、SD-2.6；只含單一操作的抽象，可用閉包參數取代 trait。
+ 理由 : 純函式的結果只取決於輸入，驗證時不需準備外部狀態。
+ 反例 :
  - 折扣計算函式內呼叫 `SystemTime::now()` 並讀取設定檔。
  - 於 `map` 的閉包中寫入檔案；迭代器未被消費時，寫入不會發生。
+ 實踐（高階函數） : 以 `impl Fn(A) -> B` 接收或回傳閉包，靜態分派且不配置堆積；須存放不同閉包時使用 `Box<dyn Fn(A) -> B>`。`Fn`、`FnMut`、`FnOnce` 依閉包對捕獲值的使用方式區分。Rust 沒有內建的柯里化與函式組合運算子，以回傳閉包的函式表達。迭代器配接器為惰性求值，於 `collect`、`sum`、`for` 等消費時才執行。
  - 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 函數式：高階函數」
+ 實踐（以型別表達副作用） : Rust 無法定義涵蓋所有單子的共通 trait；缺值與失敗分別以 `Option` 與 `Result` 表達，並以 `map`、`and_then` 與 `?` 串接。
  - 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 函數式：無副作用」
+ 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 函數式」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」、「CW-2.3 最小化狀態與變數生命週期」

範例 : 核心為純函式，系統時間與輸出集中於邊界函式 `report_total_due`。

```rust
use std::io::{self, Write};
use std::time::{Duration, SystemTime};

const SECONDS_PER_DAY: u64 = 24 * 60 * 60;
const GRACE_DAYS: u64 = 3;
const GRACE_PERIOD: Duration = Duration::from_secs(GRACE_DAYS * SECONDS_PER_DAY);
const LATE_FEE_CENTS: u64 = 3_000;

#[derive(Debug, Clone)]
pub struct Invoice {
    pub amount_cents: u64,
    pub due_at: SystemTime,
}

pub fn calculate_amount_due_cents(invoice: &Invoice, now: SystemTime) -> u64 {
    let is_overdue = now > invoice.due_at + GRACE_PERIOD;
    let late_fee_cents = if is_overdue { LATE_FEE_CENTS } else { 0 };

    invoice.amount_cents + late_fee_cents
}

pub fn calculate_total_due_cents(invoices: &[Invoice], now: SystemTime) -> u64 {
    invoices
        .iter()
        .map(|invoice| calculate_amount_due_cents(invoice, now))
        .sum()
}

pub fn report_total_due(invoices: &[Invoice], output: &mut impl Write) -> io::Result<()> {
    let total_due_cents = calculate_total_due_cents(invoices, SystemTime::now());

    writeln!(output, "應付總額 {total_due_cents} 分")
}
```

範例 : 以回傳閉包的函式表達柯里化與函式組合。

```rust
const PERCENT_BASE: u64 = 100;

pub fn create_discount(discount_percent: u64) -> impl Fn(u64) -> u64 {
    move |price_cents| {
        let discount_cents = price_cents * discount_percent / PERCENT_BASE;
        price_cents.saturating_sub(discount_cents)
    }
}

pub fn compose<A, B, C>(
    first: impl Fn(A) -> B,
    second: impl Fn(B) -> C,
) -> impl Fn(A) -> C {
    move |input| second(first(input))
}
```

### 響應式（Reactive）

以資料流與變化傳播描述計算。Rust 標準函式庫沒有可觀察序列型別，替代寫法是以 `std::sync::mpsc` 通道傳遞元素，並以迭代器配接器處理接收端；標準函式庫提供 `Future` 但不提供執行器，非同步執行期的寫法由框架規約承接。

+ 適用的要求 : CW-2.1、CW-2.2、CW-2.3、CW-2.4、SD-2.1、SD-2.2、SD-2.3、SD-2.5、SD-2.6；轉換資料流的運算屬核心計算，傳送、接收與建立執行緒屬程式邊界。
  - 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 響應式」 × 函式、控制流與局部結構原理憲章「CW-2.1」、「CW-2.2」、「CW-2.3」、「CW-2.4」、模組、元件與物件導向設計原理憲章「SD-2.1」、「SD-2.2」、「SD-2.3」、「SD-2.5」、「SD-2.6」
+ 實踐（資料流） : 資料流以 `Receiver<T>` 表示，元素型別以 `struct` 或 `enum` 描述事件；可能失敗的資料流以 `Result<T, E>` 為元素。
  - 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 響應式：資料流」
+ 實踐（訂閱與推送） : 資料來源以 `send` 推送，接收端以 `for` 走訪 `Receiver` 並於沒有元素時等待。所有 `Sender` 釋放後走訪結束，對應完成訊號；`Receiver` 釋放後 `send` 回傳 `Err`，對應取消訂閱。`mpsc` 為單一消費者，多個訂閱者以各自的通道接收複本，或採用 Observer 模式。
  - 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 響應式：訂閱與推送」
+ 實踐（運算子組合） : `map`、`filter` 以同名的迭代器配接器表達；合併多個來源時，各來源持有同一通道的 `Sender` 複本；去彈跳以 `recv_timeout` 在靜止時間內未收到新元素時輸出最後一個元素。
  - 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 響應式：運算子組合」
+ 實踐（非同步事件傳播） : 產生端與處理端位於不同執行緒，`thread::scope` 使執行緒的生命週期不超出所在函式，並可借用外層資料。
  - 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 響應式：非同步事件傳播」
+ 實踐（背壓） : `mpsc::sync_channel` 的佇列有容量上限，佇列已滿時 `send` 阻塞產生端；不等待的產生端使用 `try_send` 並依 `TrySendError::Full` 處理。`mpsc::channel` 沒有容量上限，生產速度持續高於消費速度時記憶體用量持續增加。容量由規約決定。
  - 依據 : 軟體設計原則與程式設計範式知識「SE-1.1 響應式：背壓」

範例 : 多個來源推送至有容量上限的通道，轉換管線為純函式。

```rust
use std::panic;
use std::sync::mpsc::{self, SendError, SyncSender};
use std::thread;

const OVERHEAT_CELSIUS: f64 = 80.0;

#[derive(Debug, Clone, PartialEq)]
pub struct Reading {
    pub sensor_id: u32,
    pub celsius: f64,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OverheatAlert {
    pub sensor_id: u32,
}

pub fn select_alerts(
    readings: impl Iterator<Item = Reading>,
) -> impl Iterator<Item = OverheatAlert> {
    readings
        .filter(|reading| reading.celsius >= OVERHEAT_CELSIUS)
        .map(|reading| OverheatAlert { sensor_id: reading.sensor_id })
}

fn publish_readings(
    sender: &SyncSender<Reading>,
    readings: Vec<Reading>,
) -> Result<(), SendError<Reading>> {
    for reading in readings {
        sender.send(reading)?;
    }

    Ok(())
}

pub fn collect_alerts(
    sources: Vec<Vec<Reading>>,
    queue_capacity: usize,
) -> Result<Vec<OverheatAlert>, SendError<Reading>> {
    thread::scope(|scope| {
        let (sender, receiver) = mpsc::sync_channel(queue_capacity);
        let publishers: Vec<_> = sources
            .into_iter()
            .map(|readings| {
                let sender = sender.clone();
                scope.spawn(move || publish_readings(&sender, readings))
            })
            .collect();
        // 原始的 sender 若未釋放，接收端的走訪不會結束
        drop(sender);

        let alerts: Vec<OverheatAlert> = select_alerts(receiver.into_iter()).collect();
        for publisher in publishers {
            match publisher.join() {
                Ok(published) => published?,
                Err(payload) => panic::resume_unwind(payload),
            }
        }

        Ok(alerts)
    })
}
```

## 通用寫法

### CW-1.1 意圖導向命名

+ 變數、函式與型別的名稱應直接說明「它代表什麼」與「它做什麼」，不應依賴註解解釋。
+ 大小寫應依 Rust 慣例：型別、trait 與 enum 變體用 `UpperCamelCase`，函式、變數與模組用 `snake_case`，`const` 與 `static` 用 `SCREAMING_SNAKE_CASE`。
+ 型別應使用名詞；函式應使用動詞或動詞片語；布林變數與回傳 `bool` 的函式應以 `is_`、`has_`、`can_` 開頭。
+ Rust 沒有屬性語法，單純讀取欄位的方法等同讀取變數，應以欄位名稱命名，不加 `get_`。建構與轉換函式依標準函式庫的固定字首命名：`new`、`from_`、`as_`（借用）、`to_`（產生新值）、`into_`（取得所有權）。
+ 避免以 `data`、`info`、`temp`、`flag` 等空泛字眼命名；單字母變數只用於極短的迴圈索引，閉包參數同樣應具名。
+ 同一簽章出現兩個以上的生命週期參數時，應以所代表的來源命名，例如 `'source`。

```rust
#[derive(Debug, Clone)]
pub struct Invoice {
    is_paid: bool,
    days_past_due: u32,
}

impl Invoice {
    pub fn new(is_paid: bool, days_past_due: u32) -> Self {
        Self { is_paid, days_past_due }
    }

    pub fn days_past_due(&self) -> u32 {
        self.days_past_due
    }

    pub fn is_overdue(&self) -> bool {
        !self.is_paid && self.days_past_due > 0
    }
}

pub fn find_overdue_invoices(invoices: &[Invoice]) -> Vec<&Invoice> {
    invoices.iter().filter(|invoice| invoice.is_overdue()).collect()
}
```

### CW-1.2 童子軍規則（可選手法）

+ 修改既有檔案時，可順手改善一處模糊命名、抽出一段重複邏輯或移除死碼。
+ Rust 的著手點可取自編譯器對本次變更所涉程式碼回報的 `dead_code`、`unused_variables`、`unused_imports` 警告：優先移除未使用的項目，而非加上 `#[allow(dead_code)]`。
+ 須暫時保留的警告，可用 `#[expect(dead_code, reason = "...")]` 取代 `#[allow]`；警告不再出現時編譯器會提示移除該屬性。
+ 改善限於本次變更涉及的程式碼，不擴大變更範圍；`cargo fix` 或全專案格式化產生的無關變更不併入本次變更。
+ 理由 : 持續對抗技術債的累積，且不干擾變更的比對與風險評估。

範例 : 修改稅額計算時，順手將函式內的 `tmp` 改名為 `taxable_cents`。

```rust
const TAX_PERCENT: u64 = 5;
const PERCENT_BASE: u64 = 100;

pub fn calculate_tax_cents(subtotal_cents: u64, discount_cents: u64) -> u64 {
    let taxable_cents = subtotal_cents.saturating_sub(discount_cents);

    taxable_cents * TAX_PERCENT / PERCENT_BASE
}
```

### CW-1.3 早返回／衛語句

+ 函式應在開頭先檢查無效條件並直接返回，避免以層層巢狀的條件分支包覆主要流程。
+ 條件檢查應以 `if ... { return Err(...); }` 表達；須同時取出內容時，應以 `let ... else` 取代包覆主要流程的 `if let` 或 `match`。
+ 錯誤傳遞應使用 `?`，不應以巢狀的 `match` 逐層展開 `Result`。
+ 理由 : 無效條件在開頭處理完畢後，閱讀主要流程時無需記住外層的條件分支。
+ 反例 : `if let Some(order) = order { if order.is_paid { if let Some(item) = ... { ... } } }`。

```rust
#[derive(Debug, Clone)]
pub struct Order {
    pub is_paid: bool,
    pub item_names: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Shipment {
    pub label: String,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ShipmentError {
    UnpaidOrder,
    NoItems,
}

impl std::fmt::Display for ShipmentError {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Self::UnpaidOrder => write!(formatter, "訂單尚未付款"),
            Self::NoItems => write!(formatter, "訂單沒有品項"),
        }
    }
}

impl std::error::Error for ShipmentError {}

pub fn ship_order(order: &Order) -> Result<Shipment, ShipmentError> {
    if !order.is_paid {
        return Err(ShipmentError::UnpaidOrder);
    }
    let Some(first_item_name) = order.item_names.first() else {
        return Err(ShipmentError::NoItems);
    };

    let item_count = order.item_names.len();
    Ok(Shipment { label: format!("{first_item_name} 等 {item_count} 項") })
}
```

### CW-1.4 單一抽象層級原則

+ 同一個函式內的所有敘述應處於相同的業務或技術抽象層級。
+ 業務流程函式中不應出現位元運算、位元組走訪、索引計算或緩衝區操作；應抽出為具名函式，優先設為模組私有。
+ 迭代器鏈若混合業務判斷與格式細節，應將閉包內容抽出為具名函式後傳入。
+ 理由 : 讀者無需在業務流程與實作細節之間來回切換。

```rust
const TRACKING_CODE_MASK: u8 = 0x5A;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ShippingLabel {
    pub recipient: String,
    pub tracking_code: String,
}

pub fn create_shipping_label(order_number: &str, recipient: &str) -> ShippingLabel {
    let tracking_code = encode_tracking_code(order_number);

    ShippingLabel { recipient: recipient.to_owned(), tracking_code }
}

fn encode_tracking_code(order_number: &str) -> String {
    order_number.bytes().map(encode_tracking_byte).collect()
}

fn encode_tracking_byte(byte: u8) -> String {
    format!("{:02X}", byte ^ TRACKING_CODE_MASK)
}
```

### CW-1.5 解釋性變數

+ 複雜的布林條件或數學運算式應拆解為具明確語意的區域變數，讓條件判斷讀起來像自然語言。
+ 不可變的 `let` 綁定不增加可變狀態，應以其命名中間結果；多個條件組合的 `match` 守衛，應先綁定為 `is_`、`has_`、`can_` 開頭的變數。
+ 後段條件依賴前段成立才可安全求值，或求值成本高時，應抽出為具名函式以保留短路求值。

```rust
const SENIOR_AGE: u32 = 65;
const LOYAL_MEMBER_YEARS: u32 = 3;
const LARGE_ORDER_CENTS: u64 = 100_000;

#[derive(Debug, Clone)]
pub struct Customer {
    pub age: u32,
    pub member_years: u32,
}

pub fn is_eligible_for_discount(customer: &Customer, order_total_cents: u64) -> bool {
    let is_senior = customer.age >= SENIOR_AGE;
    let is_loyal_member = customer.member_years > LOYAL_MEMBER_YEARS;
    let is_large_order = order_total_cents > LARGE_ORDER_CENTS;

    is_senior && is_loyal_member && is_large_order
}
```

### CW-1.6 自我文件化與有效註解

+ `//` 註解應用於解釋 Why：業務規則、演算法取捨、規避外部 Bug 的原因；不應重複描述程式碼正在做的事。
+ `///` 文件註解應記載簽章無法表達的契約：前置條件、`# Errors`、`# Panics`；不應只將函式名稱改寫成句子。
+ 能以型別表達的限制（如 `NonZeroU32`、自訂的新型別），優先以型別表達，不以註解說明。
+ `expect("...")` 的訊息應說明該值必定存在的原因，而非重述失敗現象。
+ 理由 : 過時或與程式碼矛盾的註解比沒有註解更具誤導性。

```rust
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct PaymentRequest {
    pub amount_cents: u64,
}

pub fn create_payment_request(order_total_cents: u64) -> Option<PaymentRequest> {
    // 外部金流 API 收到金額為 0 的請求時會回傳錯誤，故 0 元訂單不送出付款請求
    if order_total_cents == 0 {
        return None;
    }

    Some(PaymentRequest { amount_cents: order_total_cents })
}
```

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 所有來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式，四項缺一不可。命令列參數與環境變數提供的設定同樣適用。
+ 輸入違反前置條件時，必須立即以 `Err` 中止處理並回報明確錯誤；錯誤須指出欄位名稱與實際值，敏感內容須遮蔽。
+ 未通過驗證的輸入不得進入內部狀態：
  - 驗證須產生欄位私有的新型別，經由 `TryFrom`、`FromStr` 或回傳 `Result` 的建構函式建立；內部函式只接收該型別，不接收原始的 `String` 或整數。
  - 該型別不得提供繞過驗證的公開建構途徑，包含公開欄位、未驗證的 `From`，以及產生無效值的 `Default`。
+ 外部數值的窄化轉換須使用 `try_from`，不得使用會截斷的 `as`；外部數值參與的運算須使用 `checked_*` 並處理 `None`。
+ 外部位元組轉為文字時須使用 `String::from_utf8` 或 `std::str::from_utf8`，不得以 `from_utf8_lossy` 替換無效內容後繼續處理。
+ 外部輸入的錯誤不得以 `unwrap`、`expect` 或索引越界引發 panic 的方式回報。
+ AR-1 取捨 : 可安全忽略的未知擴充欄位得以忽略；已知欄位違反型別、範圍或格式時，一律快速失敗，不得以 `unwrap_or`、`unwrap_or_default` 或 `clamp` 做猜測式修正。
+ 理由 : 避免髒資料污染內部狀態；型別只能經由驗證建立時，持有該型別即代表已通過驗證。

```rust
use std::error::Error;
use std::fmt;
use std::num::ParseIntError;
use std::str::FromStr;

const MAX_TIMEOUT_DIGITS: usize = 3;
const MIN_TIMEOUT_SECONDS: u16 = 1;
const MAX_TIMEOUT_SECONDS: u16 = 300;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TimeoutSeconds(u16);

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum TimeoutError {
    InvalidLength { length: usize },
    InvalidFormat { input: String },
    InvalidInteger { input: String, source: ParseIntError },
    OutOfRange { seconds: u16 },
}

impl fmt::Display for TimeoutError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::InvalidLength { length } => {
                write!(formatter, "timeout_seconds 長度不符：{length} 個位元組")
            }
            Self::InvalidFormat { input } => {
                write!(formatter, "timeout_seconds 只接受數字：{input:?}")
            }
            Self::InvalidInteger { input, .. } => {
                write!(formatter, "timeout_seconds 無法轉為整數：{input:?}")
            }
            Self::OutOfRange { seconds } => write!(
                formatter,
                "timeout_seconds 超出 {MIN_TIMEOUT_SECONDS} 至 {MAX_TIMEOUT_SECONDS}：{seconds}"
            ),
        }
    }
}

impl Error for TimeoutError {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        match self {
            Self::InvalidInteger { source, .. } => Some(source),
            Self::InvalidLength { .. } | Self::InvalidFormat { .. } | Self::OutOfRange { .. } => None,
        }
    }
}

impl FromStr for TimeoutSeconds {
    type Err = TimeoutError;

    fn from_str(input: &str) -> Result<Self, Self::Err> {
        let has_valid_length = !input.is_empty() && input.len() <= MAX_TIMEOUT_DIGITS;
        if !has_valid_length {
            return Err(TimeoutError::InvalidLength { length: input.len() });
        }
        let is_numeric = input.bytes().all(|byte| byte.is_ascii_digit());
        if !is_numeric {
            return Err(TimeoutError::InvalidFormat { input: input.to_owned() });
        }
        let seconds = input.parse::<u16>().map_err(|source| TimeoutError::InvalidInteger {
            input: input.to_owned(),
            source,
        })?;
        let is_in_range = (MIN_TIMEOUT_SECONDS..=MAX_TIMEOUT_SECONDS).contains(&seconds);
        if !is_in_range {
            return Err(TimeoutError::OutOfRange { seconds });
        }

        Ok(Self(seconds))
    }
}
```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ Rust 沒有例外機制；本條的「異常」對應 `Result` 的 `Err`、執行緒 `join()` 回傳的 `Err`，以及 `std::panic::catch_unwind` 攔截的 panic。
+ 絕不撰寫捨棄錯誤的處理，包含空的 `Err(_) => {}`、以 `let _ = ...` 或 `.ok()` 捨棄 `Result`、只處理 `Ok` 的 `if let Ok(...)`，以及以 `unwrap_or_default()` 掩蓋錯誤。
+ 取得 `Err` 後，至少須符合下列其一：
  - 記錄完整上下文日誌：操作名稱、相關識別碼與錯誤內容。
  - 轉換為具備業務語意的領域錯誤，以 `?` 向上傳遞。
+ 領域錯誤型別須實作 `std::error::Error`，並由 `source()` 保留原始錯誤；不得以 `to_string()` 將原始錯誤壓成字串後丟棄。原始錯誤無法保留時（如 `PoisonError` 持有鎖的守衛），領域錯誤須以專屬變體表明原因。
+ `unused_must_use` 警告不得停用；回傳結果不可忽略的自訂型別，須標示 `#[must_use]`。
+ 理由 : 錯誤被吞沒後，程式在錯誤狀態下繼續執行，無法維持正確性與穩定性。

```rust
use std::error::Error;
use std::fmt;
use std::fs;
use std::io;
use std::path::{Path, PathBuf};

#[derive(Debug)]
pub struct ConfigReadError {
    path: PathBuf,
    source: io::Error,
}

impl fmt::Display for ConfigReadError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "設定檔讀取失敗：{}", self.path.display())
    }
}

impl Error for ConfigReadError {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        Some(&self.source)
    }
}

pub fn read_config(path: &Path) -> Result<String, ConfigReadError> {
    fs::read_to_string(path).map_err(|source| ConfigReadError { path: path.to_path_buf(), source })
}
```

### CW-5.3 不使用異常控制正常流程

+ 可預期的業務分支應以明確的回傳型別表達：可能沒有值時回傳 `Option`，可能失敗時回傳 `Result`，多種正常結果時回傳 `enum`。
+ panic 應僅用於非預期的錯誤狀況，即程式本身的缺陷使不變條件被破壞；外部資源失敗在 Rust 以 `Result` 傳遞，不以 panic 表達。
+ 不應以 `panic!` 搭配 `catch_unwind` 實作業務分支；`catch_unwind` 只用於隔離邊界（如工作執行緒或 FFI），攔截後的處理受 CW-5.2 約束。
+ 正式程式碼不應使用 `unwrap()`；值必定存在而編譯器無法推知時，應使用 `expect()` 並說明必定存在的原因。
+ 呼叫端須依失敗原因分支時，錯誤型別應為 `enum`，不應以比對錯誤訊息字串判斷。
+ 理由 : 可預期的分支由型別表達並由編譯器檢查，panic 的出現即代表程式缺陷。

```rust
use std::error::Error;
use std::fmt;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Account {
    id: u64,
    balance_cents: u64,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum WithdrawalError {
    InsufficientBalance { balance_cents: u64, requested_cents: u64 },
}

impl fmt::Display for WithdrawalError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::InsufficientBalance { balance_cents, requested_cents } => {
                write!(formatter, "餘額 {balance_cents} 分不足以提領 {requested_cents} 分")
            }
        }
    }
}

impl Error for WithdrawalError {}

impl Account {
    pub fn new(id: u64, balance_cents: u64) -> Self {
        Self { id, balance_cents }
    }

    pub fn withdraw(self, requested_cents: u64) -> Result<Self, WithdrawalError> {
        let insufficient_balance = WithdrawalError::InsufficientBalance {
            balance_cents: self.balance_cents,
            requested_cents,
        };
        let balance_cents = self
            .balance_cents
            .checked_sub(requested_cents)
            .ok_or(insufficient_balance)?;

        Ok(Self { balance_cents, ..self })
    }
}

pub fn find_account(accounts: &[Account], account_id: u64) -> Option<&Account> {
    accounts.iter().find(|account| account.id == account_id)
}
```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 檔案、網路 Socket、資料庫連線與互斥鎖等非記憶體資源，必須由擁有它的值透過 `Drop`（RAII）釋放；`?` 提早返回與 panic 展開堆疊時同樣執行釋放。
+ 標準函式庫未涵蓋的資源，必須以自訂型別包裝並實作 `Drop`，不得要求呼叫端記得呼叫釋放函式。
+ `Drop` 無法回傳錯誤：
  - 釋放失敗會影響正確性者，須另提供取得所有權並回傳 `Result` 的方法，由呼叫端明確呼叫；`Drop` 仍作為提早返回時的保障。
  - `BufWriter` 釋放時會忽略寫出錯誤，正常路徑須呼叫 `flush()` 並處理其結果。
  - `drop` 內不得引發 panic；堆疊展開期間再次 panic 會中止程序。
+ 不得以 `std::mem::forget`、`ManuallyDrop` 或 `Box::leak` 略過非記憶體資源的釋放；持有資源的型別不得形成 `Rc`／`Arc` 的強參照循環，回指的一方須使用 `Weak`。
+ `std::process::exit` 不執行任何 `Drop`，持有資源時不得呼叫；`main` 須以回傳 `Result` 或 `ExitCode` 結束程序。設定 `panic = "abort"` 時 panic 不展開堆疊、不執行 `Drop`，釋放依賴 `Drop` 的程式不得採用。
+ 守衛須綁定至具名變數（如 `_guard`）；`let _ = mutex.lock()` 會立即釋放。需要提早釋放時，以區塊或 `drop(guard)` 表達。
+ edition 2024 中，區塊尾端運算式的暫存值先於區域變數釋放，`if let` 條件的暫存值於進入 `else` 前釋放；`match` 對象的暫存值仍存續至整個 `match` 結束。
+ 理由 : 釋放動作只存在於正常執行路徑時，提早返回即會跳過，資源持續被佔用。

```rust
use std::fs::File;
use std::io::{self, BufWriter, Write};
use std::path::Path;

pub fn write_report(path: &Path, lines: &[String]) -> io::Result<()> {
    let mut writer = BufWriter::new(File::create(path)?);
    for line in lines {
        writeln!(writer, "{line}")?;
    }
    // BufWriter 於 Drop 時忽略寫出錯誤，須在此取得結果
    writer.flush()
}
```

### CW-5.5 併發安全與執行緒紀律

+ 避免多執行緒共享可變狀態：應優先以所有權移動、`thread::scope` 分割資料或 `mpsc` 通道，使各執行緒處理各自的資料後彙整。
+ 跨執行緒共享唯讀資料時，應使用 `Arc<T>` 或作用域借用；必須共享可變狀態時，應以 `Mutex<T>`、`RwLock<T>` 或原子型別持有，不應使用 `static mut`。
+ `Send` 與 `Sync` 只排除資料競爭，不排除死鎖與跨多次鎖定的競態；「檢查後更新」應在同一次鎖定內完成，或使用原子型別的 `fetch_*`、`compare_exchange`。
+ 鎖中毒（`PoisonError`）代表持有鎖的執行緒曾 panic，其處理受 CW-5.2 約束。
+ 理由 : 不共享可變狀態即無須以鎖協調。

範例 : 各執行緒各自計數後彙整，不共享可變狀態。

```rust
use std::panic;
use std::thread;

pub fn count_matching_lines(chunks: &[Vec<String>], keyword: &str) -> usize {
    thread::scope(|scope| {
        // 先收集所有控制代碼再等待；惰性走訪會使執行緒逐一建立並等待，失去並行
        let workers: Vec<_> = chunks
            .iter()
            .map(|chunk| scope.spawn(move || count_matches_in_chunk(chunk, keyword)))
            .collect();

        workers
            .into_iter()
            .map(|worker| match worker.join() {
                Ok(match_count) => match_count,
                Err(payload) => panic::resume_unwind(payload),
            })
            .sum()
    })
}

fn count_matches_in_chunk(chunk: &[String], keyword: &str) -> usize {
    chunk.iter().filter(|line| line.contains(keyword)).count()
}
```

#### 鎖的取得順序

+ 必須共享可變狀態時，應確保所有路徑以一致的順序取得多把鎖，以預防死鎖。
+ 會同時取得的多把鎖，應封裝於同一型別並由單一方法依固定順序取得；同時更新的資料，優先合併為一把 `Mutex<(A, B)>` 或 `Mutex<State>`。
+ `std::sync::Mutex` 不可重入：持有守衛時不應呼叫會再次鎖定同一把鎖的方法。

#### 臨界區範圍

+ 臨界區應縮小至最低限度：與共享狀態無關的計算與配置應移至鎖外。
+ 應以區塊限制守衛的存續範圍，並避免在 `match`、`if let` 或 `for` 的對象運算式中直接取得鎖，以免守衛存續至分支或迴圈結束。

#### 持有鎖期間的 I/O（NON-NEGOTIABLE）

+ 絕不在持有 `MutexGuard`、`RwLockReadGuard` 或 `RwLockWriteGuard` 的期間執行耗時的外部網路 I/O；須先在鎖外完成呼叫，取得結果後才進入臨界區。
+ 持有守衛時不得呼叫來源未知的閉包或 trait 方法，其內部可能執行網路 I/O。
+ 理由 : 避免其他等待同一把鎖的執行緒因外部回應時間而停滯。

範例 : 先於鎖外取得匯率，再以最小臨界區更新快取。

```rust
use std::collections::HashMap;
use std::error::Error;
use std::fmt;
use std::sync::Mutex;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RateError {
    FetchFailed,
    CachePoisoned,
}

impl fmt::Display for RateError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::FetchFailed => write!(formatter, "匯率取得失敗"),
            Self::CachePoisoned => write!(formatter, "匯率快取的鎖已中毒"),
        }
    }
}

impl Error for RateError {}

#[derive(Debug, Default)]
pub struct RateCache {
    rates_by_currency: Mutex<HashMap<String, u64>>,
}

impl RateCache {
    pub fn refresh_rate(
        &self,
        currency: &str,
        fetch_rate: impl Fn(&str) -> Result<u64, RateError>,
    ) -> Result<(), RateError> {
        let rate = fetch_rate(currency)?;
        let currency_key = currency.to_owned();

        let mut rates_by_currency = self
            .rates_by_currency
            .lock()
            .map_err(|_| RateError::CachePoisoned)?;
        rates_by_currency.insert(currency_key, rate);

        Ok(())
    }
}
```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 進行任何結構重構前，必須先確保目標程式碼具備自動化單元測試；缺少時須先補齊並通過 `cargo test`，再開始重構。
+ 重構必須以小步提交進行，每次提交後皆須通過 `cargo test`。
+ 編譯通過不得視為測試的替代：型別與借用檢查不驗證業務行為。
+ 私有函式的測試須置於同一檔案的 `#[cfg(test)] mod tests`，不得為了測試而將項目改為 `pub`。
+ 改變外部可觀察行為的變更不屬於重構，須另行提交。對其他 crate 可見的 `pub` 簽章、公開型別所實作的 trait（含自動推導的 `Send`、`Sync`）、錯誤變體與 panic 條件，皆屬外部可觀察行為。
+ 理由 : 單元測試是驗證重構未改變行為的依據，小步提交使每一步的驗證範圍可控。

範例 : 抽出計算邏輯前，先以單元測試固定現有行為。

```rust
const BULK_QUANTITY: u32 = 10;
const BULK_DISCOUNT_CENTS: u64 = 500;

pub fn calculate_bulk_discount_cents(quantity: u32) -> u64 {
    let is_bulk_order = quantity >= BULK_QUANTITY;

    if is_bulk_order { BULK_DISCOUNT_CENTS } else { 0 }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn grants_discount_at_bulk_quantity() {
        let discount_cents = calculate_bulk_discount_cents(BULK_QUANTITY);

        assert_eq!(discount_cents, BULK_DISCOUNT_CENTS);
    }

    #[test]
    fn grants_no_discount_below_bulk_quantity() {
        let discount_cents = calculate_bulk_discount_cents(BULK_QUANTITY - 1);

        assert_eq!(discount_cents, 0);
    }
}
```

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

+ 輸出編碼 : 資料輸出至其他直譯情境（如 HTML、URL、終端機、CSV）前，須依該情境編碼。標準函式庫不提供 HTML 編碼；已編碼的內容須以新型別表示，使未編碼的 `String` 無法傳入輸出函式。
+ 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
  - 執行外部程式時，須以 `std::process::Command` 指定固定的程式名稱，並以 `arg` 逐一傳入參數；不得經由 `sh -c` 或 `cmd /C` 執行以 `format!` 組成的指令字串。
  - 外部資料作為位置參數時，須先傳入目標程式支援的選項結束標記（如 `--`），避免以 `-` 開頭的資料被解讀為選項。
  - 查詢須以參數化方式傳入外部資料，不得以 `format!`、`+` 或 `push_str` 拼接；標準函式庫不提供資料庫存取，具體寫法由框架規約承接。
+ 通過 CW-5.1 驗證的資料用於查詢、指令或輸出時，仍受本條約束。
+ 理由 : 記憶體安全不涵蓋注入漏洞；未編碼的輸出與未隔離的外部資料會被當成程式碼或指令執行。

```rust
use std::io;
use std::path::Path;
use std::process::{Command, Output};

const SEARCH_PROGRAM: &str = "grep";

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct HtmlText(String);

impl HtmlText {
    pub fn encode(raw_text: &str) -> Self {
        let mut encoded = String::with_capacity(raw_text.len());
        for character in raw_text.chars() {
            match character {
                '&' => encoded.push_str("&amp;"),
                '<' => encoded.push_str("&lt;"),
                '>' => encoded.push_str("&gt;"),
                '"' => encoded.push_str("&quot;"),
                '\'' => encoded.push_str("&#39;"),
                other => encoded.push(other),
            }
        }

        Self(encoded)
    }

    pub fn as_str(&self) -> &str {
        &self.0
    }
}

pub fn render_comment(comment: &HtmlText) -> String {
    format!("<p>{}</p>", comment.as_str())
}

pub fn search_log(keyword: &str, log_path: &Path) -> io::Result<Output> {
    Command::new(SEARCH_PROGRAM)
        .arg("--fixed-strings")
        .arg("--")
        .arg(keyword)
        .arg(log_path)
        .output()
}
```

## 設計模式

下列引入時機適用於本章所有模式，各條目只寫明該模式的變化點與觸發前的直接實作。

+ 應先寫出直接清晰的實作，不應為尚未出現的變化預先引入設計模式（CW-3.4）。
+ 「業務規則已出現第二或第三種變體」與「導致既有程式碼頻繁修改」同時成立時，才應以重構既有實作的方式引入對應的模式；預期或假設的變體不計入（CW-3.4）。
+ 所選模式應對應已識別的變化點；變化點尚未明確時，優先維持直接實作（CW-3.4）。
+ 上述時機亦為 SD-2.3 擴充點與 SD-2.6 抽象的引入時機；重構過程受 CW-5.6 約束。

「頻繁修改」的認定方式由規約決定。

### CW-3.1 創建型模式（Creational）

將「建立什麼、如何建立」與使用端分離。Rust 沒有建構子語法，物件由回傳 `Self` 的關聯函式建立；型別可有多個具名的關聯函式，不需引入模式即可區分建立方式。

+ 引入時機 : 具體型別或組裝方式已出現第二或第三種變體，且每次新增皆修改使用端的建立程式碼時，才應引入；在此之前應以 `new` 或具名的關聯函式直接建立。
+ 依據 : 設計模式應用原理知識「CW-3.1 創建型模式」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Factory Method / Abstract Factory（工廠方法／抽象工廠）

+ 變化點 : 所建立產品的具體型別（Factory Method），或須一起使用的產品家族（Abstract Factory）。
+ 引入時機 : 已出現第二或第三種產品或家族，且新增時須修改多處建立程式碼時，才應引入；在此之前應以 `match` 在單一函式中建立。
+ Rust 寫法 :
  - 以繼承覆寫的工廠方法改為 trait 的必要方法，產品型別以關聯型別表達；產品須在執行期決定時，回傳 `Box<dyn Product>`。
  - 抽象工廠以一個 trait 宣告多個關聯型別，編譯器保證同一工廠產生的產品屬於同一家族。
  - 只有單一建立操作時，優先以 `impl Fn() -> T` 參數取代工廠 trait。
+ 依據 : 設計模式應用原理知識「CW-3.1 Factory Method / Abstract Factory」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

範例 : 介面主題已出現第二種家族，標題與按鈕須屬同一主題。

```rust
pub trait Heading {
    fn render(&self) -> String;
}

pub trait Button {
    fn render(&self) -> String;
}

pub trait WidgetFactory {
    type Heading: Heading;
    type Button: Button;

    fn create_heading(&self, text: &str) -> Self::Heading;
    fn create_button(&self, label: &str) -> Self::Button;
}

pub fn render_confirmation(factory: &impl WidgetFactory, question: &str) -> String {
    let heading = factory.create_heading(question);
    let button = factory.create_button("確認");

    format!("{}\n{}", heading.render(), button.render())
}

pub struct PlainHeading(String);
pub struct PlainButton(String);
pub struct PlainFactory;

impl Heading for PlainHeading {
    fn render(&self) -> String {
        self.0.clone()
    }
}

impl Button for PlainButton {
    fn render(&self) -> String {
        format!("[{}]", self.0)
    }
}

impl WidgetFactory for PlainFactory {
    type Heading = PlainHeading;
    type Button = PlainButton;

    fn create_heading(&self, text: &str) -> Self::Heading {
        PlainHeading(text.to_owned())
    }

    fn create_button(&self, label: &str) -> Self::Button {
        PlainButton(label.to_owned())
    }
}

pub struct MarkdownHeading(String);
pub struct MarkdownButton(String);
pub struct MarkdownFactory;

impl Heading for MarkdownHeading {
    fn render(&self) -> String {
        format!("# {}", self.0)
    }
}

impl Button for MarkdownButton {
    fn render(&self) -> String {
        format!("**{}**", self.0)
    }
}

impl WidgetFactory for MarkdownFactory {
    type Heading = MarkdownHeading;
    type Button = MarkdownButton;

    fn create_heading(&self, text: &str) -> Self::Heading {
        MarkdownHeading(text.to_owned())
    }

    fn create_button(&self, label: &str) -> Self::Button {
        MarkdownButton(label.to_owned())
    }
}
```

#### Builder（建造者）

+ 變化點 : 可選參數的組合，或相同建構步驟所產生的不同表示。
+ 引入時機 : 已出現第二或第三種參數組合，且新增可選參數時須修改既有呼叫端時，才應引入；在此之前應使用參數物件（CW-2.1），可選欄位以 `Option` 表示，並可搭配 `Default` 與 `..Default::default()`。
+ Rust 寫法 :
  - 必要參數由建造者的 `new` 接收；設定方法取得 `self` 並回傳 `Self`。
  - `build(self)` 取得所有權並檢查跨欄位的不變條件；可能不成立時回傳 `Result`。目標型別的欄位為私有，組裝途中的狀態不外露。
  - 相同步驟產生不同表示時，以 trait 宣告各部件的建立操作，並以泛型函式擔任 Director。
+ 依據 : 設計模式應用原理知識「CW-3.1 Builder」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

```rust
use std::error::Error;
use std::fmt;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Email {
    recipient: String,
    subject: Option<String>,
    body: Option<String>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum EmailBuildError {
    EmptyContent,
}

impl fmt::Display for EmailBuildError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::EmptyContent => write!(formatter, "主旨與內文至少須提供一項"),
        }
    }
}

impl Error for EmailBuildError {}

#[derive(Debug, Clone)]
pub struct EmailBuilder {
    recipient: String,
    subject: Option<String>,
    body: Option<String>,
}

impl EmailBuilder {
    pub fn new(recipient: String) -> Self {
        Self { recipient, subject: None, body: None }
    }

    pub fn set_subject(self, subject: String) -> Self {
        Self { subject: Some(subject), ..self }
    }

    pub fn set_body(self, body: String) -> Self {
        Self { body: Some(body), ..self }
    }

    pub fn build(self) -> Result<Email, EmailBuildError> {
        let has_content = self.subject.is_some() || self.body.is_some();
        if !has_content {
            return Err(EmailBuildError::EmptyContent);
        }

        Ok(Email { recipient: self.recipient, subject: self.subject, body: self.body })
    }
}
```

#### Singleton（單例）

+ 變化點 : 實例的數量與初始化時機。
+ 引入時機 : 同一份唯讀資料已在第二或第三處重複初始化，且初始化方式變更時須逐處修改時，才應引入全域存取點；在此之前應於 `main` 建立一次，再以 `&T` 或 `Arc<T>` 傳入使用端。
+ Rust 寫法 :
  - 全域存取點只用於不可變的程序層級資料：編譯期可求值者使用 `const` 或 `static`；須於執行期初始化者使用 `std::sync::LazyLock`，初始化值由外部提供時使用 `std::sync::OnceLock`。兩者保證多執行緒下只初始化一次，不需自行實作雙重檢查鎖定。
  - 具有可變狀態、外部資源或需要替換實作的物件，應由建構函式注入（SD-2.6），唯一性由 `main` 只建立一次維持。
  - `static` 的值於程序結束時不執行 `Drop`，因此不得持有須確定釋放的資源（CW-5.4）（NON-NEGOTIABLE）。
+ 依據 : 設計模式應用原理知識「CW-3.1 Singleton」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.6 DIP」、防禦性編程、錯誤處理與資源安全原理憲章「CW-5.4 確定性資源管理」

```rust
use std::collections::HashMap;
use std::sync::LazyLock;

static COUNTRY_NAMES_BY_CODE: LazyLock<HashMap<&'static str, &'static str>> =
    LazyLock::new(|| HashMap::from([("TW", "臺灣"), ("JP", "日本"), ("FR", "法國")]));

pub fn find_country_name(country_code: &str) -> Option<&'static str> {
    COUNTRY_NAMES_BY_CODE.get(country_code).copied()
}
```

### CW-3.2 結構型模式（Structural）

以包裝型別持有被包裝的值並轉送請求。Rust 的包裝型別以泛型欄位 `Wrapper<T>` 靜態組合，或以 `Box<dyn Trait>` 於執行期組合；孤兒規則禁止為外部型別實作外部 trait，此時以新型別包裝。

+ 引入時機 : 包裝所處理的介面、職責或存取方式已出現第二或第三種變體，且每次新增皆修改使用端或被包裝型別時，才應引入；在此之前應直接呼叫，或以一個函式集中呼叫。
+ 依據 : 設計模式應用原理知識「CW-3.2 結構型模式」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Adapter（轉接器）

+ 變化點 : 外部型別的介面。
+ 引入時機 : 已出現第二或第三種介面不同的外部型別，且使用端隨之頻繁修改時，才應引入；只有一種外部型別時，應以具體的包裝型別或轉換函式集中轉換，不建立 trait。
+ Rust 寫法 :
  - 目標 trait 由使用端模組定義。以新型別持有外部型別並實作該 trait，對應物件轉接器。
  - 類別轉接器依賴的多重繼承在 Rust 不存在；目標 trait 為自有時，可直接為外部型別實作該 trait，不需包裝型別。
  - 單純的值轉換以 `From`／`TryFrom` 表達；外部錯誤於轉接器內轉為領域錯誤（CW-5.2）。
+ 依據 : 設計模式應用原理知識「CW-3.2 Adapter」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

```rust
const FAHRENHEIT_FREEZING_POINT: f64 = 32.0;
const CELSIUS_PER_FAHRENHEIT: f64 = 5.0 / 9.0;

pub trait TemperatureSensor {
    fn read_celsius(&self) -> f64;
}

/// 代表無法修改原始碼的外部型別。
pub struct FahrenheitProbe {
    current_fahrenheit: f64,
}

impl FahrenheitProbe {
    pub fn new(current_fahrenheit: f64) -> Self {
        Self { current_fahrenheit }
    }

    pub fn measure_fahrenheit(&self) -> f64 {
        self.current_fahrenheit
    }
}

pub struct FahrenheitProbeAdapter {
    probe: FahrenheitProbe,
}

impl FahrenheitProbeAdapter {
    pub fn new(probe: FahrenheitProbe) -> Self {
        Self { probe }
    }
}

impl TemperatureSensor for FahrenheitProbeAdapter {
    fn read_celsius(&self) -> f64 {
        let degrees_above_freezing = self.probe.measure_fahrenheit() - FAHRENHEIT_FREEZING_POINT;

        degrees_above_freezing * CELSIUS_PER_FAHRENHEIT
    }
}
```

#### Decorator（裝飾者）

+ 變化點 : 附加於同一操作的橫切職責及其組合。
+ 引入時機 : 已出現第二或第三種附加職責或組合，且每次新增皆修改原型別時，才應引入；在此之前應於呼叫處或原方法中直接實作。
+ Rust 寫法 :
  - 裝飾者為泛型 `struct`，持有 `inner: T` 並實作與 `T` 相同的 trait；組合於編譯期決定時逐層巢狀，於執行期決定時使用 `Box<dyn Trait>`，並為 `Box<dyn Trait>` 實作該 trait。
  - 裝飾者必須遵守被裝飾 trait 的契約（SD-2.4）（NON-NEGOTIABLE）。
  - 不應以 `Deref` 轉送未實作的方法（SD-2.10）。
+ 依據 : 設計模式應用原理知識「CW-3.2 Decorator」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.4 LSP」、「SD-2.10 組合優於繼承」

```rust
use std::error::Error;
use std::fmt;
use std::num::NonZeroU32;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FetchError {
    pub key: String,
}

impl fmt::Display for FetchError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "內容取得失敗：{}", self.key)
    }
}

impl Error for FetchError {}

pub trait ContentFetcher {
    /// 可重複呼叫，重複呼叫不改變來源內容。
    ///
    /// # Errors
    ///
    /// 來源無法提供內容時回傳 `FetchError`。
    fn fetch_content(&self, key: &str) -> Result<String, FetchError>;
}

pub struct RetryingFetcher<F> {
    inner: F,
    max_attempts: NonZeroU32,
}

impl<F> RetryingFetcher<F> {
    pub fn new(inner: F, max_attempts: NonZeroU32) -> Self {
        Self { inner, max_attempts }
    }
}

impl<F: ContentFetcher> ContentFetcher for RetryingFetcher<F> {
    fn fetch_content(&self, key: &str) -> Result<String, FetchError> {
        let mut attempt = 1;
        loop {
            match self.inner.fetch_content(key) {
                Ok(content) => return Ok(content),
                Err(error) if attempt >= self.max_attempts.get() => return Err(error),
                Err(error) => eprintln!("取得內容後重試 key={key} attempt={attempt} error={error}"),
            }
            attempt += 1;
        }
    }
}

pub struct LoggingFetcher<F> {
    inner: F,
}

impl<F> LoggingFetcher<F> {
    pub fn new(inner: F) -> Self {
        Self { inner }
    }
}

impl<F: ContentFetcher> ContentFetcher for LoggingFetcher<F> {
    fn fetch_content(&self, key: &str) -> Result<String, FetchError> {
        eprintln!("開始取得內容 key={key}");
        self.inner.fetch_content(key)
    }
}
```

#### Facade（外觀）

+ 變化點 : 子系統的協調步驟與組成。
+ 引入時機 : 已有第二或第三個使用端重複相同的協調步驟，且子系統變動時須逐一修改時，才應引入；只有一個使用端時，應以串接流程的函式直接協調（CW-2.1）。
+ Rust 寫法 :
  - 以 `struct` 持有各子系統並公開高階方法，方法只負責協調，不實作子系統細節（CW-1.4）。
  - 子系統模組以私有 `mod` 宣告，僅以 `pub use` 匯出外觀與其簽章所需的型別（SD-2.1）；使用端須直接使用子系統時，才另行公開。
+ 依據 : 設計模式應用原理知識「CW-3.2 Facade」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.1 高內聚、低耦合」

```rust
mod pricing {
    pub struct PriceList {
        unit_price_cents: u64,
    }

    impl PriceList {
        pub fn new(unit_price_cents: u64) -> Self {
            Self { unit_price_cents }
        }

        pub fn calculate_subtotal_cents(&self, quantity: u32) -> u64 {
            self.unit_price_cents * u64::from(quantity)
        }
    }
}

mod delivery {
    const FEE_PER_ITEM_CENTS: u64 = 200;

    pub struct DeliveryPlanner;

    impl DeliveryPlanner {
        pub fn calculate_fee_cents(&self, quantity: u32) -> u64 {
            FEE_PER_ITEM_CENTS * u64::from(quantity)
        }
    }
}

pub use delivery::DeliveryPlanner;
pub use pricing::PriceList;

pub struct CheckoutFacade {
    price_list: PriceList,
    delivery_planner: DeliveryPlanner,
}

impl CheckoutFacade {
    pub fn new(price_list: PriceList, delivery_planner: DeliveryPlanner) -> Self {
        Self { price_list, delivery_planner }
    }

    pub fn quote_total_cents(&self, quantity: u32) -> u64 {
        let subtotal_cents = self.price_list.calculate_subtotal_cents(quantity);
        let delivery_fee_cents = self.delivery_planner.calculate_fee_cents(quantity);

        subtotal_cents + delivery_fee_cents
    }
}
```

#### Proxy（代理）

+ 變化點 : 對同一物件的存取控制方式。
+ 引入時機 : 已出現第二或第三種存取控制（如權限、延遲建立、快取），且每次新增皆修改使用端或真實物件時，才應引入；在此之前應於存取處直接檢查。
+ Rust 寫法 :
  - 代理與真實物件實作同一 trait；代理新增的失敗情形（如拒絕存取）必須已列於 trait 契約的錯誤型別（SD-2.4）（NON-NEGOTIABLE）。
  - 延遲建立使用 `LazyCell`／`OnceCell`，跨執行緒時使用 `LazyLock`／`OnceLock`；參照計數由 `Rc`／`Arc` 提供，不需自行實作。
  - 快取代理以 `&self` 更新快取時，內部可變性應封裝於代理內部（CW-2.3），跨執行緒者受 CW-5.5 約束。
+ 依據 : 設計模式應用原理知識「CW-3.2 Proxy」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.4 LSP」

```rust
use std::error::Error;
use std::fmt;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Role {
    Auditor,
    Guest,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LedgerError {
    AccessDenied { role: Role },
}

impl fmt::Display for LedgerError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::AccessDenied { role } => write!(formatter, "角色 {role:?} 無權讀取帳冊"),
        }
    }
}

impl Error for LedgerError {}

pub trait LedgerReader {
    /// # Errors
    ///
    /// 呼叫者無權讀取時回傳 `LedgerError::AccessDenied`。
    fn read_entries(&self) -> Result<Vec<String>, LedgerError>;
}

pub struct ProtectedLedger<L> {
    ledger: L,
    role: Role,
}

impl<L> ProtectedLedger<L> {
    pub fn new(ledger: L, role: Role) -> Self {
        Self { ledger, role }
    }
}

impl<L: LedgerReader> LedgerReader for ProtectedLedger<L> {
    fn read_entries(&self) -> Result<Vec<String>, LedgerError> {
        match self.role {
            Role::Auditor => self.ledger.read_entries(),
            Role::Guest => Err(LedgerError::AccessDenied { role: self.role }),
        }
    }
}
```

### CW-3.3 行為型模式（Behavioral）

將條件分支所選擇的行為抽出，由多型分派取代條件判斷。Rust 以 `enum` 搭配 `match` 直接實作封閉的變體集合，以 trait 或閉包表達可擴充的行為。

+ 引入時機 : 行為的變體已出現第二或第三種，且每次新增皆修改同一段或多段 `match` 時，才應引入；在此之前應維持 `enum` 搭配窮舉的 `match`。
+ 依據 : 設計模式應用原理知識「CW-3.3 行為型模式」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Strategy（策略）

+ 變化點 : 完成同一工作的演算法。
+ 引入時機 : 已出現第二或第三種演算法，且每次新增皆修改同一段分支時，才應引入；在此之前應以單一函式或 `match` 直接實作。
+ Rust 寫法 :
  - 只含單一操作的策略，優先以 `Fn` 界限接收函式或閉包；須具名、帶有多個操作或須寫明契約時，使用 trait。
  - 策略於編譯期決定時使用泛型參數，於執行期替換時使用 `Box<dyn Fn(...) -> ...>` 或 `Box<dyn Trait>`。
+ 依據 : 設計模式應用原理知識「CW-3.3 Strategy」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

```rust
const MEMBER_DISCOUNT_PERCENT: u64 = 10;
const PERCENT_BASE: u64 = 100;
const COUPON_VALUE_CENTS: u64 = 5_000;

pub struct PriceCalculator<R> {
    pricing_rule: R,
}

impl<R: Fn(u64) -> u64> PriceCalculator<R> {
    pub fn new(pricing_rule: R) -> Self {
        Self { pricing_rule }
    }

    pub fn calculate_total_cents(&self, item_prices_cents: &[u64]) -> u64 {
        let subtotal_cents: u64 = item_prices_cents.iter().sum();

        (self.pricing_rule)(subtotal_cents)
    }
}

pub fn apply_member_discount(subtotal_cents: u64) -> u64 {
    let discount_cents = subtotal_cents * MEMBER_DISCOUNT_PERCENT / PERCENT_BASE;

    subtotal_cents - discount_cents
}

pub fn apply_coupon(subtotal_cents: u64) -> u64 {
    subtotal_cents.saturating_sub(COUPON_VALUE_CENTS)
}

pub fn calculate_member_total_cents(item_prices_cents: &[u64]) -> u64 {
    PriceCalculator::new(apply_member_discount).calculate_total_cents(item_prices_cents)
}
```

#### State（狀態）

+ 變化點 : 隨內部狀態改變的行為與轉移規則。
+ 引入時機 : 已出現第二或第三種隨狀態改變的行為，且新增狀態時須修改多個操作中重複的 `match` 時，才應引入；在此之前應以帶資料的 `enum` 表達狀態，並以 `match` 實作轉移。
+ Rust 寫法 :
  - 狀態於執行期決定時，每個狀態為一個型別並實作狀態 trait，轉移方法回傳下一個 `Box<dyn State>`；不合法的轉移回傳 `Err`，不應靜默忽略。
  - 狀態於編譯期即可確定時，以型別狀態表達：每個狀態為不同型別，轉移方法取得 `self` 並回傳下一狀態的型別，不合法的轉移無法通過編譯。
  - 某狀態專屬的資料應置於該狀態的型別或變體，不應以多個 `Option` 欄位並列於持有者。
+ 依據 : 設計模式應用原理知識「CW-3.3 State」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

```rust
use std::error::Error;
use std::fmt;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Stage {
    Draft,
    InReview,
    Published,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TransitionError {
    pub from: Stage,
}

impl fmt::Display for TransitionError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "階段 {:?} 不允許此操作", self.from)
    }
}

impl Error for TransitionError {}

trait DocumentState {
    fn stage(&self) -> Stage;

    fn submit(&self) -> Result<Box<dyn DocumentState>, TransitionError> {
        Err(TransitionError { from: self.stage() })
    }

    fn approve(&self) -> Result<Box<dyn DocumentState>, TransitionError> {
        Err(TransitionError { from: self.stage() })
    }
}

struct Draft;
struct InReview;
struct Published;

impl DocumentState for Draft {
    fn stage(&self) -> Stage {
        Stage::Draft
    }

    fn submit(&self) -> Result<Box<dyn DocumentState>, TransitionError> {
        Ok(Box::new(InReview))
    }
}

impl DocumentState for InReview {
    fn stage(&self) -> Stage {
        Stage::InReview
    }

    fn approve(&self) -> Result<Box<dyn DocumentState>, TransitionError> {
        Ok(Box::new(Published))
    }
}

impl DocumentState for Published {
    fn stage(&self) -> Stage {
        Stage::Published
    }
}

pub struct Document {
    title: String,
    state: Box<dyn DocumentState>,
}

impl Document {
    pub fn new(title: String) -> Self {
        Self { title, state: Box::new(Draft) }
    }

    pub fn stage(&self) -> Stage {
        self.state.stage()
    }

    pub fn submit(&self) -> Result<Self, TransitionError> {
        let state = self.state.submit()?;

        Ok(Self { title: self.title.clone(), state })
    }

    pub fn approve(&self) -> Result<Self, TransitionError> {
        let state = self.state.approve()?;

        Ok(Self { title: self.title.clone(), state })
    }
}
```

#### Observer（觀察者）

+ 變化點 : 對同一事件作出反應的對象。
+ 引入時機 : 已出現第二或第三種反應，且每次新增皆修改觸發事件的程式碼時，才應引入；在此之前應於事件發生後直接呼叫處理函式。
+ Rust 寫法 :
  - 主題以 `Weak<dyn Observer>` 持有觀察者，擁有權留在使用端：觀察者釋放後 `upgrade` 回傳 `None`，不會因註冊而延長生命週期。單一執行緒使用 `Rc`，跨執行緒使用 `Arc`，並為 trait 加上 `Send + Sync`。
  - 採推送模型時以 `&Event` 傳遞不可變的事件；觀察者不應藉由持有主題的可變參照取得資料。
  - 觀察者位於其他執行緒時，以通道傳遞事件，見「響應式」。
  - 不得在持有鎖的期間通知觀察者（CW-5.5「持有鎖期間的 I/O」）（NON-NEGOTIABLE）。
+ 依據 : 設計模式應用原理知識「CW-3.3 Observer」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、防禦性編程、錯誤處理與資源安全原理憲章「CW-5.5 併發安全與執行緒紀律」

```rust
use std::rc::{Rc, Weak};

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OrderPlaced {
    pub order_id: u64,
}

pub trait OrderObserver {
    fn handle_order_placed(&self, event: &OrderPlaced);
}

#[derive(Default)]
pub struct OrderEventPublisher {
    observers: Vec<Weak<dyn OrderObserver>>,
}

impl OrderEventPublisher {
    pub fn subscribe(&mut self, observer: &Rc<dyn OrderObserver>) {
        self.observers.push(Rc::downgrade(observer));
    }

    pub fn publish(&self, event: &OrderPlaced) {
        for observer in self.observers.iter().filter_map(Weak::upgrade) {
            observer.handle_order_placed(event);
        }
    }

    pub fn remove_released_observers(&mut self) {
        self.observers.retain(|observer| observer.strong_count() > 0);
    }
}
```

#### Command（命令）

+ 變化點 : 須被儲存、排隊、記錄或撤銷的請求種類。
+ 引入時機 : 已出現第二或第三種請求，且每次新增皆修改發出、排隊或撤銷的程式碼時，才應引入；在此之前應直接呼叫方法。
+ Rust 寫法 :
  - 不含撤銷的命令，優先以 `Box<dyn FnOnce()>` 或 `Box<dyn FnOnce() + Send>`（跨執行緒）表達；含撤銷或多個操作者使用 trait。
  - 須記錄或傳輸的命令，以帶資料的 `enum` 或可序列化的 `struct` 表達；閉包無法檢視內容。
  - 命令不應長期持有接收者的 `&mut` 參照；應於執行時以參數傳入所需狀態，由持有者更新。
+ 依據 : 設計模式應用原理知識「CW-3.3 Command」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

```rust
use std::mem;

pub trait EditCommand {
    fn apply(&self, text: &str) -> String;
}

pub struct AppendText {
    pub suffix: String,
}

impl EditCommand for AppendText {
    fn apply(&self, text: &str) -> String {
        format!("{text}{}", self.suffix)
    }
}

pub struct ReplaceText {
    pub pattern: String,
    pub replacement: String,
}

impl EditCommand for ReplaceText {
    fn apply(&self, text: &str) -> String {
        text.replace(&self.pattern, &self.replacement)
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum UndoOutcome {
    Restored,
    NothingToUndo,
}

#[derive(Debug, Default)]
pub struct Editor {
    text: String,
    previous_texts: Vec<String>,
}

impl Editor {
    pub fn text(&self) -> &str {
        &self.text
    }

    pub fn execute(&mut self, command: &dyn EditCommand) {
        let next_text = command.apply(&self.text);
        let previous_text = mem::replace(&mut self.text, next_text);
        self.previous_texts.push(previous_text);
    }

    pub fn undo(&mut self) -> UndoOutcome {
        let Some(previous_text) = self.previous_texts.pop() else {
            return UndoOutcome::NothingToUndo;
        };
        self.text = previous_text;

        UndoOutcome::Restored
    }
}
```

#### Template Method（模板方法）

+ 變化點 : 固定流程中的個別步驟。
+ 引入時機 : 已出現第二或第三種步驟相同、細節不同的流程，且骨架變更時須逐一修改時，才應引入；在此之前應以串接流程的函式直接實作。
+ Rust 寫法 :
  - 以 trait 的必要方法表達基本操作，以有預設實作的方法表達掛鉤操作。
  - trait 的預設方法可被實作覆寫，且無法宣告為不可覆寫；骨架應寫為接收該 trait 的泛型函式，使步驟順序不被改變。
  - 可變的步驟只有一個時，優先以閉包參數傳入，即 Strategy 的寫法。
+ 依據 : 設計模式應用原理知識「CW-3.3 Template Method」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

```rust
pub trait ReportFormat {
    fn format_title(&self, title: &str) -> String;
    fn format_row(&self, row: &str) -> String;

    fn format_footer(&self) -> Option<String> {
        None
    }
}

pub fn render_report(format: &impl ReportFormat, title: &str, rows: &[String]) -> String {
    let title_line = format.format_title(title);
    let row_lines = rows.iter().map(|row| format.format_row(row));
    let lines: Vec<String> = std::iter::once(title_line)
        .chain(row_lines)
        .chain(format.format_footer())
        .collect();

    lines.join("\n")
}

pub struct MarkdownFormat;

impl ReportFormat for MarkdownFormat {
    fn format_title(&self, title: &str) -> String {
        format!("# {title}")
    }

    fn format_row(&self, row: &str) -> String {
        format!("- {row}")
    }
}

pub struct PlainTextFormat;

impl ReportFormat for PlainTextFormat {
    fn format_title(&self, title: &str) -> String {
        title.to_owned()
    }

    fn format_row(&self, row: &str) -> String {
        row.to_owned()
    }

    fn format_footer(&self) -> Option<String> {
        Some(String::from("（報表結束）"))
    }
}
```

## 治理

+ 效力 : 本指南依所列憲章展開；同一事項另有規約規範時，以規約為準；本指南未規範的事項，依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目與要求，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離本指南強度為應的要求時，須於規約設計時說明衝突與理由；標示為可選手法者與「實踐」內容，規約可自行取捨。
+ 修訂程序 : 修訂須經開發人員確認並以版本控管；所依據的憲章或知識文件修訂時，須重新生成本指南，並重跑依本指南展開的規約與其後的程式撰寫。「實踐」內容須成為要求時，先補入憲章再重新生成。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其展開未經說明不偏離本指南；撰寫程式時，於虛擬碼新舊比對與風險評估核對變更是否符合本指南。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄適用等級、範式、通用寫法與設計模式四個章節。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。

**Version**: 1.0.1 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
