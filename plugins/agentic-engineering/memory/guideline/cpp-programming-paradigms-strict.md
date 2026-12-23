# C++ 語言範式指南（嚴謹）

+ 依據 : 模組、元件與物件導向設計原理憲章, 函式、控制流與局部結構原理憲章, 整潔程式碼與可讀性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 設計模式應用原理憲章, 軟體設計原則與程式設計範式知識, 設計模式應用原理知識

## 適用等級

+ 等級 : 嚴謹。
+ 用途 : 用於長期維護、多人協作的系統，要求結構可擴充且變更影響可控。
+ 語言版本 : C++20；C++23 才提供的標準函式庫設施（如 `std::expected`、`std::generator`、`std::ranges::to`、`std::optional::and_then`）不使用。
+ 不採用的條目 : 無。
+ 同一次產出只指定一個等級，不同時指定其他等級的 C++ 語言範式指南；專案可存放多個等級。
+ 用語 : 「必須、不得」為 `NON-NEGOTIABLE`；「應、避免」為強度應；「可、盡量」為可選手法；標示「實踐」者為描述，不是要求。
+ 範例的識別字大小寫樣式僅為示意，由規約決定。

## 範式

### 命令式（Imperative）

+ 函式（CW-2.1） :
  - 每個函式應只完成一件事；串接流程的函式只呼叫各步驟函式，不實作步驟細節。
  - 僅供單一翻譯單元使用的步驟函式，應置於 `.cpp` 的匿名命名空間，不公開於標頭檔。
  - 有回傳值且忽略結果即為錯誤的函式，應標註 `[[nodiscard]]`。
+ 參數數量（CW-2.1，可選手法） : 參數盡量控制在 0～3 個以內。
+ 參數物件（CW-2.1） : 參數過多時，應封裝為聚合型別（aggregate `struct`），以 `const&` 傳入，呼叫端以指定初始化（designated initializers）逐欄具名；「過多」的門檻由規約決定。
+ 布林旗標參數（CW-2.1） : 避免以 `bool` 引數切換執行路徑，應拆分為兩個語意明確的函式，如 `renderForPrint()` 與 `renderForScreen()`。
+ 狀態與作用域（CW-2.3） :
  - 區域變數應預設宣告為 `const`，編譯期可得的值應宣告為 `constexpr`；不修改物件的成員函式應標註 `const`，唯讀的類別型別參數應以 `const&`、`std::string_view` 或 `std::span<const T>` 接收。
  - 變數應於首次使用處宣告並同時初始化；只在條件內使用的變數，應以 `if`／`switch` 的初始化敘述限縮作用域。
  - 確實需要變更的變數，其作用域應限縮至需要變更的區塊；避免可變的全域變數與可變的 `static` 變數。
  - 修改值物件時應回傳新實例，不應直接修改既有實例。值型別以私有成員、`const` 成員函式且不提供 setter 達成；資料成員不宣告為 `const`，以免失去移動與指派能力。
+ 具名常數（CW-2.4） :
  - 具備業務含義的常數與閾值應定義為 `constexpr` 具名常數；跨翻譯單元共用者應於標頭檔以 `inline constexpr` 定義一次。
  - 狀態碼應定義為 `enum class`；避免以巨集（`#define`）或無範疇列舉（unscoped `enum`）表達。
+ 理由 : C++ 的變數預設可變，且位置引數在同型別間不受編譯器檢查；明示 `const` 與具名欄位使錯誤在編譯期顯現。

```cpp
#include <cstdint>
#include <string>
#include <vector>

enum class OrderStatus { Pending, Shipped };

struct OrderItem {
    std::string sku;
    std::int64_t unitPriceInCents;
    std::int64_t quantity;
};

struct CreateOrderParams {
    std::string customerId;
    std::string shippingAddress;
    std::vector<OrderItem> items;
};

struct Order {
    std::string customerId;
    std::string shippingAddress;
    std::int64_t totalInCents;
    OrderStatus status;
};

inline constexpr std::int64_t kFreeShippingThresholdInCents = 100'000;
inline constexpr std::int64_t kStandardShippingFeeInCents = 8'000;

[[nodiscard]] std::int64_t calculateSubtotal(const std::vector<OrderItem>& items) {
    std::int64_t subtotalInCents = 0;
    for (const OrderItem& item : items) {
        subtotalInCents += item.unitPriceInCents * item.quantity;
    }
    return subtotalInCents;
}

[[nodiscard]] std::int64_t calculateShippingFee(std::int64_t subtotalInCents) {
    const bool isFreeShipping = subtotalInCents >= kFreeShippingThresholdInCents;
    return isFreeShipping ? std::int64_t{0} : kStandardShippingFeeInCents;
}

[[nodiscard]] Order createOrder(const CreateOrderParams& params) {
    const std::int64_t subtotalInCents = calculateSubtotal(params.items);
    const std::int64_t shippingFeeInCents = calculateShippingFee(subtotalInCents);
    return Order{
        .customerId = params.customerId,
        .shippingAddress = params.shippingAddress,
        .totalInCents = subtotalInCents + shippingFeeInCents,
        .status = OrderStatus::Pending,
    };
}
```

依據 : 軟體設計原則與程式設計範式知識「命令式」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」「CW-2.3 最小化狀態與變數生命週期」「CW-2.4 消除魔術數字與字串」

### 物件導向（Object-Oriented Programming, OOP）

+ 內聚與耦合（SD-2.1） :
  - 操作相同資料或因同一原因修改的型別與函式，應集中於同一組標頭檔與命名空間。
  - 資料成員應為 `private`，外部只經由公開成員函式互動；沒有不變條件的純資料使用 `struct`。
  - 標頭檔應只公開穩定的介面；可用前置宣告時避免引入完整定義，實作細節移入 `.cpp`，以縮小重新編譯與連鎖修改的範圍。
+ 單一職責（SD-2.2） : 一個類別應只有一個引起它變化的原因；避免將業務計算、持久化與格式序列化寫在同一個類別，格式化應以獨立的自由函式或類別實作。
+ 開放封閉（SD-2.3） : 擴充應透過新增介面實作或注入可呼叫物件達成，避免每次新增變體都修改既有的 `if/else` 或 `switch`；引入擴充點的時機依「設計模式」章節的共通引入時機。
+ 里氏替換（SD-2.4，NON-NEGOTIABLE） :
  - 子型別必須能完全替換其父型別：不得加嚴前置條件、不得放寬後置條件，亦不得拋出父型別契約未涵蓋的異常。
  - 父型別的契約（含可能拋出的異常型別）必須寫明於介面宣告處；契約不拋出異常者，必須將虛擬函式標註 `noexcept`，由編譯器拒絕較寬鬆的覆寫。
  - 覆寫必須標註 `override`，使簽章不符時無法編譯；不得以覆寫後拋出「不支援」的方式實作部分介面。
  - 多型物件必須以參考或智慧指標傳遞，不得以值傳遞而造成物件切割（slicing）。
  - 經由父型別指標刪除的型別，其父型別必須具有 `virtual` 解構子。
+ 介面隔離（SD-2.5） : 應以多個專用的抽象類別取代單一龐大介面，客戶端只依賴所需者；需要多種角色的實作類別可同時繼承多個純介面。以樣板表達時，`concept` 應只要求該函式實際使用的操作。
+ 依賴反轉（SD-2.6） :
  - 高階模組應依賴抽象，具體實作由建構子注入，並於組裝處（如 `main()`）建立。
  - 注入的物件由本類別擁有時應以 `std::unique_ptr` 持有；不擁有時應以參考持有，並由組裝處保證其生命週期長於使用者。
  - 符合共通引入時機前，高階模組可直接依賴具體類別，不應僅為滿足本項預先建立抽象（AR-3）。
+ 組合優於繼承（SD-2.10） : 功能複用應優先以資料成員持有物件並委派；`public` 繼承應用於實作介面，避免為取得實作而繼承。不作為父型別設計的類別應標註 `final`。
+ 最小知識（SD-2.11） : 應只與直接成員、參數與自行建立的物件互動；避免 `a.getB().getC().doSomething()` 與回傳內部成員的非 `const` 參考或指標。標準函式庫的範圍管線與流暢介面回傳同一抽象，不屬於暴露內部結構。
+ 其他適用條目 : CW-2.1、CW-2.3、CW-2.4。
+ 實踐 : 多型有三種表達方式。執行期才決定型別時使用虛擬函式；編譯期已知型別時使用樣板搭配 `concept`；型別集合封閉時使用 `std::variant` 搭配 `std::visit`。

以下範例的前提為：訂單來源與通知管道皆已符合共通引入時機。

```cpp
#include <cstdint>
#include <optional>
#include <string>

struct Order {
    std::string id;
    std::string customerContact;
    std::int64_t totalInCents;
};

class OrderReader {
public:
    virtual ~OrderReader() = default;
    // 契約：查無訂單屬於可預期結果，故以空值表示；僅在儲存體無法存取時拋出 std::runtime_error
    [[nodiscard]] virtual std::optional<Order> findOrder(const std::string& orderId) const = 0;
};

class MessageChannel {
public:
    virtual ~MessageChannel() = default;
    // 契約：呼叫端無法自行補救傳送失敗，故以 std::runtime_error 表示
    virtual void sendMessage(const std::string& recipient, const std::string& body) = 0;
};

enum class ReceiptResult { Sent, OrderNotFound };

[[nodiscard]] std::string formatReceipt(const Order& order) {
    return "訂單 " + order.id + " 總額（分）：" + std::to_string(order.totalInCents);
}

class ReceiptService final {
public:
    ReceiptService(const OrderReader& orderReader, MessageChannel& messageChannel)
        : orderReader_(orderReader), messageChannel_(messageChannel) {}

    [[nodiscard]] ReceiptResult sendReceipt(const std::string& orderId) {
        const std::optional<Order> order = orderReader_.findOrder(orderId);
        if (!order) {
            return ReceiptResult::OrderNotFound;
        }
        messageChannel_.sendMessage(order->customerContact, formatReceipt(*order));
        return ReceiptResult::Sent;
    }

private:
    const OrderReader& orderReader_;
    MessageChannel& messageChannel_;
};
```

依據 : 軟體設計原則與程式設計範式知識「物件導向」 × 模組、元件與物件導向設計原理憲章「SD-2.1 高內聚、低耦合」「SD-2.2 SRP」「SD-2.3 OCP」「SD-2.4 LSP」「SD-2.5 ISP」「SD-2.6 DIP」「SD-2.10 組合優於繼承」「SD-2.11 最小知識原則」

### 函數式（Functional Programming, FP）

+ 純函式（CW-2.2） :
  - 核心業務計算應寫成純函式：以自由函式或 `const` 成員函式實作，輸入只來自參數，結果只經由回傳值傳出；避免輸出參數（非 `const` 參考）、可變的全域或 `static` 狀態與 `mutable` 成員。
  - 核心計算可於編譯期求值時，應宣告為 `constexpr`；在常數運算式中求值時，編譯器會拒絕 I/O 與對外部可變狀態的存取。
  - 傳入標準演算法與範圍轉接器的述詞與轉換函式，屬於核心計算者不應修改捕捉的外部變數。
+ 副作用邊界（CW-2.2） :
  - 系統時間（`std::chrono::system_clock::now()`）、亂數來源、檔案、資料庫與網路的存取，應集中於外殼層函式，取得的值以參數傳入核心計算。
  - 外殼層函式負責執行副作用，不要求寫成純函式。
+ 其他適用條目 : CW-2.1、CW-2.3、CW-2.4。
+ 實踐 :
  - 高階函數以 lambda、函式樣板參數或 `std::function` 表達；需儲存可呼叫物件時使用 `std::function`，只在呼叫期間使用時以樣板參數接收可省去型別抹除的成本。
  - 函數組合以 `std::views` 管線表達，管線為惰性求值。`std::views::filter` 的結果會快取起點，無法以 `const` 物件走訪，因此以 `auto` 宣告並限於小範圍；view 不擁有資料，不回傳參考區域容器的 view。
  - 柯里化以 `std::bind_front` 或回傳 lambda 表達部分套用。
  - C++20 沒有單子介面，以 `std::optional`、`std::variant` 搭配明確的分支表達。
  - C++ 不保證尾呼叫最佳化，深度隨資料量增加的遞迴以迴圈或標準演算法取代。

```cpp
#include <chrono>
#include <cstdint>
#include <numeric>
#include <ostream>
#include <ranges>
#include <vector>

struct Invoice {
    std::int64_t amountInCents;
    std::chrono::sys_days dueDate;
    bool isPaid;
};

[[nodiscard]] std::int64_t calculateOverdueAmount(const std::vector<Invoice>& invoices,
                                                  std::chrono::sys_days today) {
    const auto isOverdue = [today](const Invoice& invoice) {
        return !invoice.isPaid && invoice.dueDate < today;
    };
    auto overdueAmounts = invoices
        | std::views::filter(isOverdue)
        | std::views::transform(&Invoice::amountInCents);
    return std::accumulate(overdueAmounts.begin(), overdueAmounts.end(), std::int64_t{0});
}

void printOverdueAmount(const std::vector<Invoice>& invoices, std::ostream& output) {
    const auto today = std::chrono::floor<std::chrono::days>(std::chrono::system_clock::now());
    output << calculateOverdueAmount(invoices, today) << '\n';
}
```

依據 : 軟體設計原則與程式設計範式知識「函數式」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

### 響應式（Reactive）

+ 適用條目 : CW-2.1、CW-2.2、CW-2.3、CW-2.4、SD-2.1、SD-2.3、SD-2.6。
+ 實踐 : C++20 標準函式庫沒有可觀察序列、排程器與背壓的型別，以下列標準設施替代。
  - 資料流 : 以執行緒間的有界佇列傳遞元素；協程（`co_yield`、`co_await`）只有語言機制，標準函式庫未提供對應的產生器與工作型別。
  - 訂閱與推送 : 以 `std::function` 註冊回呼，並以 RAII 物件代表訂閱，物件銷毀即取消訂閱（見「Observer」）。
  - 錯誤與完成訊號 : 元素型別以 `std::variant` 區分值與錯誤，完成以 `std::stop_token` 或空的 `std::optional` 表示。
  - 運算子組合 : map、filter 以 `std::views` 或純函式套用於每個元素；merge 以多個生產者寫入同一佇列表達；debounce 以 `std::condition_variable_any::wait_for` 等候靜默時間表達。
  - 非同步傳播與排程 : 以專責的 `std::jthread` 執行消費迴圈，作為事件迴圈。
  - 背壓 : 佇列達到容量上限時，生產者等待空間，使緩衝不會無限增長。

```cpp
#include <condition_variable>
#include <cstddef>
#include <deque>
#include <functional>
#include <mutex>
#include <optional>
#include <stdexcept>
#include <stop_token>
#include <utility>

enum class PushResult { Accepted, Cancelled };

template <typename Element>
class BoundedChannel final {
public:
    explicit BoundedChannel(std::size_t capacity) : capacity_(capacity) {
        if (capacity == 0) {
            throw std::invalid_argument("BoundedChannel 的 capacity 不得為 0");
        }
    }

    [[nodiscard]] PushResult pushElement(Element element, std::stop_token stopToken) {
        {
            std::unique_lock lock(mutex_);
            const bool hasSpace = spaceAvailable_.wait(
                lock, stopToken, [this] { return elements_.size() < capacity_; });
            if (!hasSpace) {
                return PushResult::Cancelled;
            }
            elements_.push_back(std::move(element));
        }
        elementAvailable_.notify_one();
        return PushResult::Accepted;
    }

    [[nodiscard]] std::optional<Element> popElement(std::stop_token stopToken) {
        std::optional<Element> element;
        {
            std::unique_lock lock(mutex_);
            const bool hasElement = elementAvailable_.wait(
                lock, stopToken, [this] { return !elements_.empty(); });
            if (!hasElement) {
                return std::nullopt;
            }
            element = std::move(elements_.front());
            elements_.pop_front();
        }
        spaceAvailable_.notify_one();
        return element;
    }

private:
    std::size_t capacity_;
    std::mutex mutex_;
    std::condition_variable_any spaceAvailable_;
    std::condition_variable_any elementAvailable_;
    std::deque<Element> elements_;
};

inline constexpr double kFahrenheitPerCelsius = 1.8;
inline constexpr double kFahrenheitOffset = 32.0;

[[nodiscard]] constexpr double convertToFahrenheit(double celsius) {
    return celsius * kFahrenheitPerCelsius + kFahrenheitOffset;
}

void forwardTemperatures(BoundedChannel<double>& celsiusChannel,
                         const std::function<void(double)>& onFahrenheit,
                         std::stop_token stopToken) {
    while (const std::optional<double> celsius = celsiusChannel.popElement(stopToken)) {
        onFahrenheit(convertToFahrenheit(*celsius));
    }
}
```

依據 : 軟體設計原則與程式設計範式知識「響應式」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」「CW-2.2 副作用隔離與純函式優先」「CW-2.3 最小化狀態與變數生命週期」「CW-2.4 消除魔術數字與字串」、模組、元件與物件導向設計原理憲章「SD-2.1 高內聚、低耦合」「SD-2.3 OCP」「SD-2.6 DIP」；標示「實踐」的內容僅依據 軟體設計原則與程式設計範式知識「響應式」

## 通用寫法

### CW-1.1 意圖導向命名

+ 名稱應直接說明代表什麼與做什麼，不應依賴註解解釋；避免 `data`、`info`、`temp`、`flag` 等空泛字眼。
+ 類別、結構、列舉與型別別名應使用名詞；函式應使用動詞或動詞片語；布林變數、布林成員與述詞函式應以 `is`、`has`、`can` 開頭。
+ 樣板參數應以其角色命名（如 `Element`），避免無語意的單字母；型別無法表達的單位應寫入名稱（如 `totalInCents`），時間長度應以 `std::chrono::duration` 型別表達單位。
+ 結構化繫結的名稱應說明各元素的意義，避免 `[a, b]`；避免直接以 `std::pair` 的 `first`、`second` 表達業務欄位，應改用具名欄位的 `struct`。
+ 極短迴圈索引可使用 `i`、`j`。

```cpp
#include <chrono>
#include <map>
#include <string>
#include <vector>

using RemainingDaysByInvoiceId = std::map<std::string, std::chrono::days>;

[[nodiscard]] std::vector<std::string> findOverdueInvoiceIds(
    const RemainingDaysByInvoiceId& remainingDaysByInvoiceId) {
    std::vector<std::string> overdueInvoiceIds;
    for (const auto& [invoiceId, remainingDays] : remainingDaysByInvoiceId) {
        const bool isOverdue = remainingDays < std::chrono::days::zero();
        if (isOverdue) {
            overdueInvoiceIds.push_back(invoiceId);
        }
    }
    return overdueInvoiceIds;
}
```

### CW-1.3 早返回／衛語句

+ 函式應在開頭檢查無效條件並直接 `return` 或拋出異常；避免以層層巢狀的條件分支包覆主要流程。
+ 無效條件屬可預期的業務分支時，應以回傳型別表達；屬非預期的錯誤時，應拋出異常（判準見 CW-5.3）。
+ 必要的輸入應以參考接收，由型別排除空指標；可為空的輸入應以指標或 `std::optional` 接收，並於開頭檢查。
+ 提早返回時的資源釋放由 RAII 承擔（見 CW-5.4），不需為集中清理而保留單一出口或使用 `goto`。

```cpp
#include <cstddef>
#include <string>
#include <variant>
#include <vector>

struct Order {
    std::string id;
    bool isPaid;
    std::vector<std::string> skus;
};

struct Shipment {
    std::string orderId;
    std::size_t itemCount;
};

enum class ShipmentError { OrderNotPaid, OrderHasNoItems };

using ShipmentResult = std::variant<Shipment, ShipmentError>;

[[nodiscard]] ShipmentResult createShipment(const Order& order) {
    if (!order.isPaid) {
        return ShipmentError::OrderNotPaid;
    }
    if (order.skus.empty()) {
        return ShipmentError::OrderHasNoItems;
    }
    return Shipment{.orderId = order.id, .itemCount = order.skus.size()};
}
```

### CW-1.4 單一抽象層級原則

+ 同一函式內的敘述應處於相同的業務或技術抽象層級。
+ 業務流程函式應避免直接出現位元運算、指標運算、迭代器操作、`reinterpret_cast` 與鎖的操作；這些細節應抽出為具名函式或封裝於型別。

```cpp
#include <map>
#include <string>
#include <string_view>

inline constexpr unsigned char kTrackingCodeMask = 0x5A;

[[nodiscard]] std::string encodeTrackingCode(std::string_view orderId) {
    std::string trackingCode;
    trackingCode.reserve(orderId.size());
    for (const char character : orderId) {
        const auto byte = static_cast<unsigned char>(character);
        trackingCode.push_back(static_cast<char>(byte ^ kTrackingCodeMask));
    }
    return trackingCode;
}

class TrackingRegistry final {
public:
    void registerTrackingCode(const std::string& orderId, const std::string& trackingCode) {
        trackingCodeByOrderId_.insert_or_assign(orderId, trackingCode);
    }

private:
    std::map<std::string, std::string> trackingCodeByOrderId_;
};

void assignTrackingCode(TrackingRegistry& registry, const std::string& orderId) {
    const std::string trackingCode = encodeTrackingCode(orderId);
    registry.registerTrackingCode(orderId, trackingCode);
}
```

### CW-1.5 解釋性變數

+ 複雜的布林條件與數學運算式應拆解為具明確語意的 `const` 區域變數。
+ 拆解後各運算式會先行求值，不再受 `&&`、`||` 的短路保護；後項依賴前項成立時（如先檢查指標再取值），應以衛語句先行排除，或以具名 lambda 延後求值。
+ 重複使用的條件應抽出為述詞函式；樣板的型別條件應定義為具名 `concept`，避免在 `requires` 子句堆疊運算式。

```cpp
#include <cstdint>

struct Customer {
    int age;
    int memberYears;
};

inline constexpr int kSeniorAge = 65;
inline constexpr int kLoyalMemberYears = 3;
inline constexpr std::int64_t kLargeOrderThresholdInCents = 100'000;

[[nodiscard]] constexpr bool isEligibleForDiscount(const Customer& customer,
                                                   std::int64_t orderTotalInCents) {
    const bool isSeniorCustomer = customer.age >= kSeniorAge;
    const bool isLoyalMember = customer.memberYears > kLoyalMemberYears;
    const bool isLargeOrder = orderTotalInCents > kLargeOrderThresholdInCents;
    return isSeniorCustomer && isLoyalMember && isLargeOrder;
}
```

### CW-1.6 自我文件化與有效註解

+ 註解應解釋 Why：業務規則、演算法取捨、規避外部 Bug 的原因；不應重複描述程式碼正在做的事。
+ 能由語言表達的事實應寫成程式碼：不拋出異常寫 `noexcept`、不可忽略的結果寫 `[[nodiscard]]`、編譯期前提寫 `static_assert`、樣板的型別要求寫 `concept`、刻意貫穿的 `case` 寫 `[[fallthrough]]`。
+ 型別無法表達的契約，如參考成員的生命週期前提、執行緒安全的範圍與鎖的取得順序，應以註解說明原因。
+ 修改程式碼時應同步修正相關註解；停用的程式碼應刪除，避免以註解或 `#if 0` 保留。

```cpp
#include <cstdint>

// 外部金流 API 收到金額為 0 的請求時會回傳錯誤，故 0 元訂單不需要付款請求
[[nodiscard]] constexpr bool isPaymentRequired(std::int64_t totalInCents) noexcept {
    return totalInCents > 0;
}
```

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 來自使用者介面、外部 API、設定檔或訊息佇列的輸入，必須在系統邊界驗證型別、長度、範圍與格式，四項缺一不可。
+ 輸入違反前置條件時，必須立即中止執行並回報明確錯誤，訊息須指出欄位名稱與實際值；不得僅記錄警告後繼續，亦不得猜測式修正。
+ 未通過驗證的輸入不得進入內部狀態：必須在邊界將原始文字或位元組轉換為驗證後的型別，該型別的建構子為 `private`，只能經由執行驗證的靜態函式建立。
+ 文字轉數值必須以 `std::from_chars` 檢查錯誤碼，並確認全部字元皆已消耗；不得使用無法回報錯誤的 `std::atoi`，亦不得忽略 `std::stoi` 對尾端多餘字元的容許。
+ 不得以 `assert` 驗證外部輸入，因為定義 `NDEBUG` 後檢查即消失；不得將未驗證的整數以 `static_cast` 轉為 `enum class` 或較窄的型別。
+ 以 `reinterpret_cast` 或 `std::memcpy` 解讀外部位元組前，必須先檢查長度。
+ 未知的擴充欄位可安全忽略；已知欄位違反型別、範圍或格式時一律快速失敗（AR-1）。

```cpp
#include <charconv>
#include <chrono>
#include <cstddef>
#include <stdexcept>
#include <string>
#include <string_view>
#include <system_error>

class RequestTimeout final {
public:
    [[nodiscard]] static RequestTimeout parse(std::string_view text) {
        const bool hasValidLength = !text.empty() && text.size() <= kMaxTextLength;
        if (!hasValidLength) {
            throw createError("長度不符", text);
        }

        int seconds = 0;
        const char* const textEnd = text.data() + text.size();
        const auto [parsedEnd, errorCode] = std::from_chars(text.data(), textEnd, seconds);
        const bool isInteger = errorCode == std::errc{} && parsedEnd == textEnd;
        if (!isInteger) {
            throw createError("不是整數", text);
        }

        const bool isInRange = seconds >= kMinSeconds && seconds <= kMaxSeconds;
        if (!isInRange) {
            throw createError("超出允許範圍", text);
        }
        return RequestTimeout(std::chrono::seconds{seconds});
    }

    [[nodiscard]] std::chrono::seconds getSeconds() const noexcept { return value_; }

private:
    static constexpr std::size_t kMaxTextLength = 4;
    static constexpr int kMinSeconds = 1;
    static constexpr int kMaxSeconds = 3'600;

    explicit RequestTimeout(std::chrono::seconds value) : value_(value) {}

    [[nodiscard]] static std::invalid_argument createError(std::string_view reason,
                                                           std::string_view text) {
        return std::invalid_argument("requestTimeout " + std::string(reason) +
                                     "，實際值=" + std::string(text));
    }

    std::chrono::seconds value_;
};
```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 絕不撰寫空的 `catch` 區塊，包含 `catch (...) {}`。
+ 捕捉異常後，至少須記錄完整上下文日誌，或轉換為具備業務語意的領域異常向上傳遞；不得只回傳 `nullptr`、`std::nullopt` 或預設值。
+ 轉換異常時須以 `std::throw_with_nested` 保留原始異常；原樣重新拋出須使用 `throw;`，不得使用會切割物件的 `throw e;`。
+ 異常須以值拋出、以 `const&` 捕捉；領域異常須衍生自 `std::exception` 的子類別。
+ 不得讓異常隨未取得的結果消失：`std::async` 與 `std::packaged_task` 的 `std::future` 必須呼叫 `get()`；以 `std::exception_ptr` 保存的異常必須重新拋出或記錄。
+ 異常逸出執行緒進入點、解構子或 `noexcept` 函式會使程式終止；須在這些邊界內捕捉可能的異常，並記錄完整上下文。

```cpp
#include <exception>
#include <filesystem>
#include <stdexcept>

class OrderArchiveError : public std::runtime_error {
public:
    using std::runtime_error::runtime_error;
};

void archiveOrderFile(const std::filesystem::path& orderFile,
                      const std::filesystem::path& archiveDirectory) {
    try {
        std::filesystem::rename(orderFile, archiveDirectory / orderFile.filename());
    } catch (const std::filesystem::filesystem_error&) {
        std::throw_with_nested(
            OrderArchiveError("訂單檔案封存失敗，orderFile=" + orderFile.string()));
    }
}
```

### CW-5.3 不使用異常控制正常流程

+ 異常應僅用於非預期的錯誤狀況；不應以拋出與捕捉異常實作可預期的業務分支。
+ 查無資料應以 `std::optional<T>` 表達；可預期的失敗須附帶原因時，應以 `std::variant<成功型別, 失敗型別>` 表達。C++20 沒有 `std::expected`。
+ 失敗原因應以 `enum class` 或具名 `struct` 表達，避免以 `-1`、空字串等特殊值代表失敗。
+ 回傳上述型別的函式應標註 `[[nodiscard]]`；呼叫端應以 `std::get_if`、`std::holds_alternative` 或 `std::visit` 處理每一種結果，避免以捕捉 `std::bad_variant_access` 或 `std::bad_optional_access` 作為分支。
+ 查詢容器時應以 `find()` 或 `contains()` 判斷是否存在，避免以捕捉 `at()` 的 `std::out_of_range` 判斷。

```cpp
#include <cstdint>
#include <stdexcept>
#include <string>
#include <variant>

struct Account {
    std::string id;
    std::int64_t balanceInCents;
};

struct InsufficientBalance {
    std::int64_t shortageInCents;
};

using WithdrawResult = std::variant<Account, InsufficientBalance>;

[[nodiscard]] WithdrawResult withdraw(const Account& account, std::int64_t amountInCents) {
    if (amountInCents <= 0) {
        throw std::invalid_argument("amountInCents 必須大於 0，實際值=" +
                                    std::to_string(amountInCents));
    }
    if (amountInCents > account.balanceInCents) {
        return InsufficientBalance{.shortageInCents = amountInCents - account.balanceInCents};
    }
    return Account{.id = account.id, .balanceInCents = account.balanceInCents - amountInCents};
}

[[nodiscard]] std::string describeWithdrawal(const WithdrawResult& result) {
    if (const auto* const insufficient = std::get_if<InsufficientBalance>(&result)) {
        return "餘額不足，差額（分）：" + std::to_string(insufficient->shortageInCents);
    }
    return "扣款後餘額（分）：" + std::to_string(std::get<Account>(result).balanceInCents);
}
```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 檔案控制代碼、資料庫連線、網路 Socket 與互斥鎖等非記憶體資源，必須以 RAII 物件管理，由解構子釋放；資源釋放必須在發生異常時仍獲得保證。
+ 資源取得後必須立即交由 RAII 物件持有，不得在取得與交付之間執行可能拋出異常的敘述。
+ 必須優先使用標準函式庫的 RAII 型別：檔案用 `std::fstream` 系列、鎖用 `std::scoped_lock`、`std::unique_lock` 或 `std::shared_lock`、執行緒用 `std::jthread`；C API 的指標型控制代碼用附自訂刪除器的 `std::unique_ptr`。
+ 不得直接呼叫 `mutex.lock()`／`unlock()`，不得以函式末行的 `close()` 作為唯一的釋放手段。
+ 自訂 RAII 類別必須刪除複製操作，或正確定義其語意，避免同一資源重複釋放；解構子不得拋出異常。其他類別由成員的 RAII 型別承擔釋放，不自行定義解構子與複製、移動操作（Rule of Zero）。
+ 寫入檔案後須確認資料已寫出時，必須先呼叫 `flush()` 或 `close()` 並檢查串流狀態，因為解構子無法回報失敗；解構子仍負責異常路徑的釋放。

```cpp
#include <cstdio>
#include <memory>
#include <stdexcept>
#include <string>

struct FileCloser {
    // 唯讀檔案沒有待寫出的緩衝資料，關閉失敗不影響已讀取的內容，故不處理回傳值
    void operator()(std::FILE* file) const noexcept { std::fclose(file); }
};

using ReadOnlyFile = std::unique_ptr<std::FILE, FileCloser>;

[[nodiscard]] ReadOnlyFile openReadOnlyFile(const std::string& path) {
    ReadOnlyFile file(std::fopen(path.c_str(), "rb"));
    if (!file) {
        throw std::runtime_error("無法開啟檔案，path=" + path);
    }
    return file;
}
```

### CW-5.5 併發安全與執行緒紀律

+ 避免多執行緒共享可變狀態；應讓各執行緒處理各自的資料，再經由 `std::future` 或佇列彙整結果。
+ 傳入執行緒的資料應以值或移動傳遞；以參考傳遞時，應為 `const` 且生命週期涵蓋執行緒的執行期間。
+ 執行緒應使用 `std::jthread`，並以 `std::stop_token` 協調停止；避免 `std::thread::detach()`。
+ 必須共享的單一數值應使用 `std::atomic`；避免以 `volatile` 作為執行緒同步手段，`volatile` 不提供原子性與順序保證。
+ 必須共享多個相關值時，應將互斥鎖與其保護的資料封裝於同一類別的 `private` 成員，並依下列三項細則處理。

```cpp
#include <cstdint>
#include <future>
#include <numeric>
#include <vector>

using Partition = std::vector<std::int64_t>;

[[nodiscard]] std::int64_t sumPartition(const Partition& partition) {
    return std::accumulate(partition.begin(), partition.end(), std::int64_t{0});
}

[[nodiscard]] std::int64_t sumPartitionsInParallel(const std::vector<Partition>& partitions) {
    std::vector<std::future<std::int64_t>> partialSums;
    partialSums.reserve(partitions.size());
    for (const Partition& partition : partitions) {
        partialSums.push_back(std::async(
            std::launch::async, [&partition] { return sumPartition(partition); }));
    }

    std::int64_t total = 0;
    for (std::future<std::int64_t>& partialSum : partialSums) {
        total += partialSum.get();
    }
    return total;
}
```

#### 鎖的取得順序

+ 必須共享可變狀態時，所有程式路徑的鎖取得順序應一致。
+ 同時需要多把鎖時，應以單一 `std::scoped_lock` 一次取得全部的鎖，且各路徑以相同順序列出；避免分次取得。`std::scoped_lock` 對多把鎖採用避免死鎖的取得演算法。
+ 無法一次取得時，應於互斥鎖的宣告處以註解記載順序，所有路徑依該順序取得。

```cpp
#include <cstdint>
#include <mutex>

class Inventory final {
public:
    void addStock(std::int64_t quantity) {
        const std::scoped_lock lock(stockMutex_);
        stockQuantity_ += quantity;
    }

    void shipReserved(std::int64_t quantity) {
        const std::scoped_lock lock(stockMutex_, reservationMutex_);
        stockQuantity_ -= quantity;
        reservedQuantity_ -= quantity;
    }

    [[nodiscard]] std::int64_t calculateAvailableQuantity() const {
        const std::scoped_lock lock(stockMutex_, reservationMutex_);
        return stockQuantity_ - reservedQuantity_;
    }

private:
    mutable std::mutex stockMutex_;
    mutable std::mutex reservationMutex_;
    std::int64_t stockQuantity_ = 0;
    std::int64_t reservedQuantity_ = 0;
};
```

#### 臨界區範圍

+ 臨界區應縮小至最低限度：以大括號區塊限定鎖物件的作用域，只包含讀寫共享狀態的敘述。
+ 與共享狀態無關的計算、記憶體配置與格式化應移至鎖外；需處理大量共享資料時，應於鎖內複製或 `std::swap` 取出，再於鎖外處理。
+ 避免持有鎖時呼叫外部傳入的回呼或虛擬函式，其執行時間與鎖的使用不受本類別控制。

```cpp
#include <mutex>
#include <string>
#include <utility>
#include <vector>

class AuditBuffer final {
public:
    void appendEntry(std::string entry) {
        const std::scoped_lock lock(mutex_);
        entries_.push_back(std::move(entry));
    }

    [[nodiscard]] std::string drainAsText() {
        std::vector<std::string> drainedEntries;
        {
            const std::scoped_lock lock(mutex_);
            std::swap(drainedEntries, entries_);
        }

        std::string text;
        for (const std::string& entry : drainedEntries) {
            text += entry;
            text += '\n';
        }
        return text;
    }

private:
    std::mutex mutex_;
    std::vector<std::string> entries_;
};
```

#### 持有鎖期間的 I/O（NON-NEGOTIABLE）

+ 絕不在持有鎖的期間執行耗時的外部網路 I/O；必須在鎖外完成呼叫，取得結果後才進入臨界區更新共享狀態。
+ 不得在持有鎖時等待由網路 I/O 完成的結果，包含呼叫 `std::future::get()`、`std::future::wait()` 或 `co_await`；協程可能於另一個執行緒恢復，而 `std::mutex` 只能由取得它的執行緒釋放。

```cpp
#include <functional>
#include <mutex>
#include <optional>
#include <utility>

class ExchangeRateCache final {
public:
    explicit ExchangeRateCache(std::function<double()> fetchRate)
        : fetchRate_(std::move(fetchRate)) {}

    void refreshRate() {
        const double latestRate = fetchRate_();
        const std::scoped_lock lock(mutex_);
        cachedRate_ = latestRate;
    }

    [[nodiscard]] std::optional<double> readRate() const {
        const std::scoped_lock lock(mutex_);
        return cachedRate_;
    }

private:
    std::function<double()> fetchRate_;
    mutable std::mutex mutex_;
    std::optional<double> cachedRate_;
};
```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 進行任何結構重構前，必須先具備自動化單元測試保護網；目標程式碼缺少測試時，須先補齊。
+ 重構必須以小步提交進行，每次提交後皆須重新建置並執行測試。
+ 重構不得改變外部可觀察行為；在 C++ 中，公開函式的回傳值與副作用、拋出的異常型別、`noexcept` 與 `const` 標註皆屬外部可觀察行為。
+ 重構 `constexpr` 函式時，可另以 `static_assert` 固定邊界值，使行為改變時無法編譯；`static_assert` 不取代執行期的自動化單元測試。
+ 測試的撰寫方式由測試框架的框架規約規範。

```cpp
#include <cstdint>

inline constexpr std::int64_t kFreeShippingThresholdInCents = 100'000;
inline constexpr std::int64_t kStandardShippingFeeInCents = 8'000;

[[nodiscard]] constexpr std::int64_t calculateShippingFee(std::int64_t subtotalInCents) {
    const bool isFreeShipping = subtotalInCents >= kFreeShippingThresholdInCents;
    return isFreeShipping ? std::int64_t{0} : kStandardShippingFeeInCents;
}

static_assert(calculateShippingFee(kFreeShippingThresholdInCents) == 0);
static_assert(calculateShippingFee(kFreeShippingThresholdInCents - 1) ==
              kStandardShippingFeeInCents);
```

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

+ 輸出編碼 : 資料輸出至其他直譯情境（如 HTML、JSON、命令列）前，必須依該情境編碼；標準函式庫未提供這類編碼函式，必須集中於單一具名函式實作，不得在各輸出處自行拼接。
+ 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
  - 不得以 `+`、`std::format` 或串流將外部資料拼接為查詢敘述；查詢文字與參數必須分開傳遞。查詢文字的型別可用 `consteval` 建構子限制為編譯期常數，使執行期字串無法編譯。
  - 不得將含有外部資料的字串傳入 `std::system`。
  - 不得以外部資料作為格式字串：`std::printf` 系列與 `std::vformat` 的格式字串必須為程式內的常數；格式化應使用於編譯期檢查格式字串的 `std::format`。
+ 通過 CW-5.1 驗證的資料，用於查詢、指令或輸出時仍受本條約束。

```cpp
#include <cstddef>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

class SqlText final {
public:
    template <std::size_t Size>
    consteval explicit SqlText(const char (&literal)[Size]) : text_(literal, Size - 1) {}

    [[nodiscard]] constexpr std::string_view getView() const noexcept { return text_; }

private:
    std::string_view text_;
};

struct ParameterizedQuery {
    SqlText text;
    std::vector<std::string> parameters;
};

[[nodiscard]] ParameterizedQuery createCustomerQuery(std::string email) {
    std::vector<std::string> parameters;
    parameters.push_back(std::move(email));
    return ParameterizedQuery{
        .text = SqlText("SELECT id FROM customer WHERE email = ?"),
        .parameters = std::move(parameters),
    };
}

[[nodiscard]] std::string escapeHtml(std::string_view text) {
    std::string escapedText;
    escapedText.reserve(text.size());
    for (const char character : text) {
        switch (character) {
            case '&': escapedText += "&amp;"; break;
            case '<': escapedText += "&lt;"; break;
            case '>': escapedText += "&gt;"; break;
            case '"': escapedText += "&quot;"; break;
            case '\'': escapedText += "&#39;"; break;
            default: escapedText += character; break;
        }
    }
    return escapedText;
}
```

## 設計模式

共通引入時機（CW-3.4、SD-2.3、SD-2.6、AR-3），適用於本章所有模式：

+ 應先寫出直接清晰的實作，不應為尚未出現的變化預先引入模式；預期、假設或「未來可能」出現的變體不計入。
+ 「業務規則確實出現第二或第三種變體」與「導致既有程式碼頻繁修改」同時成立時，才應以重構既有實作的方式引入模式；僅變體數量達到時，優先維持直接實作。
+ 所選模式應對應已識別的變化點；變化點尚未明確時，優先維持直接實作，避免為套用模式而套用。
+ 符合時機後，應依 SD-2.6 引入抽象，並依 SD-2.3 使後續變體以新增程式碼的方式加入。
+ 引入模式的重構受 CW-5.6 約束。

各模式條目的「變化點」說明該模式對應的變化；以下範例的前提皆為已符合共通引入時機。標示「實踐」的內容為描述，不是要求。

### CW-3.1 創建型模式（Creational）

+ 變化點 : 建立哪一個具體型別，或如何組裝物件。
+ 符合時機前，應直接以建構子、聚合初始化或 `std::make_unique` 建立物件；符合後，應將建立細節集中於工廠或組裝處，業務邏輯只依賴產品的抽象。

依據 : 設計模式應用原理知識「CW-3.1 創建型模式」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Factory Method / Abstract Factory（工廠方法／抽象工廠）

+ 變化點 : Factory Method 為單一產品的具體型別；Abstract Factory 為一組須搭配使用的產品家族。
+ 引入時機 : 產品型別已出現第二或第三種，且每次新增都修改使用端的建立程式碼時，應引入工廠；只有單一產品變化時不應引入 Abstract Factory。
+ 寫法 : 工廠應回傳 `std::unique_ptr<產品介面>` 表達所有權移轉；應優先以注入的可呼叫物件取代「以子類別覆寫工廠方法」的繼承形式（SD-2.10）。
+ 實踐 : Abstract Factory 以含多個建立函式的抽象類別表達，每個具體工廠對應一個產品家族。

```cpp
#include <cstddef>
#include <cstdint>
#include <functional>
#include <memory>
#include <string>
#include <utility>
#include <vector>

class IdGenerator {
public:
    virtual ~IdGenerator() = default;
    [[nodiscard]] virtual std::string generateId() = 0;
};

class SequentialIdGenerator final : public IdGenerator {
public:
    [[nodiscard]] std::string generateId() override {
        ++lastNumber_;
        return std::to_string(lastNumber_);
    }

private:
    std::uint64_t lastNumber_ = 0;
};

class PrefixedIdGenerator final : public IdGenerator {
public:
    explicit PrefixedIdGenerator(std::string prefix) : prefix_(std::move(prefix)) {}

    [[nodiscard]] std::string generateId() override {
        return prefix_ + sequence_.generateId();
    }

private:
    std::string prefix_;
    SequentialIdGenerator sequence_;
};

using IdGeneratorFactory = std::function<std::unique_ptr<IdGenerator>()>;

[[nodiscard]] std::vector<std::string> generateBatchIds(
    std::size_t count, const IdGeneratorFactory& createIdGenerator) {
    const std::unique_ptr<IdGenerator> idGenerator = createIdGenerator();
    std::vector<std::string> ids;
    ids.reserve(count);
    for (std::size_t i = 0; i < count; ++i) {
        ids.push_back(idGenerator->generateId());
    }
    return ids;
}
```

依據 : 設計模式應用原理知識「Factory Method / Abstract Factory」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.10 組合優於繼承」

#### Builder（建造者）

+ 變化點 : 可選參數的組合與跨欄位的不變條件，或相同步驟產生的不同表示。
+ 引入時機 : 可選參數的組合已出現第二或第三種，且每次新增都修改建構子多載與既有呼叫端時，應引入 Builder；欄位之間沒有不變條件時，優先使用聚合型別搭配指定初始化（見「命令式」的參數物件）。
+ 寫法 : 目標型別應不提供 setter，由 `build()` 檢查不變條件後一次產生；Builder 的可變狀態應限於組裝期間（CW-2.3）。

```cpp
#include <chrono>
#include <optional>
#include <stdexcept>
#include <string>
#include <utility>

class ReportQuery final {
public:
    class Builder;

    [[nodiscard]] bool isInPeriod(std::chrono::sys_days date) const {
        const bool isAfterStart = !startDate_ || date >= *startDate_;
        const bool isBeforeEnd = !endDate_ || date <= *endDate_;
        return isAfterStart && isBeforeEnd;
    }

    [[nodiscard]] bool isForCustomer(const std::string& customerId) const {
        return customerId_ == customerId;
    }

private:
    ReportQuery(std::string customerId,
                std::optional<std::chrono::sys_days> startDate,
                std::optional<std::chrono::sys_days> endDate)
        : customerId_(std::move(customerId)), startDate_(startDate), endDate_(endDate) {}

    std::string customerId_;
    std::optional<std::chrono::sys_days> startDate_;
    std::optional<std::chrono::sys_days> endDate_;
};

class ReportQuery::Builder final {
public:
    explicit Builder(std::string customerId) : customerId_(std::move(customerId)) {}

    Builder& startFrom(std::chrono::sys_days date) {
        startDate_ = date;
        return *this;
    }

    Builder& endAt(std::chrono::sys_days date) {
        endDate_ = date;
        return *this;
    }

    [[nodiscard]] ReportQuery build() const {
        const bool hasBothDates = startDate_.has_value() && endDate_.has_value();
        if (hasBothDates && *startDate_ > *endDate_) {
            throw std::invalid_argument("ReportQuery 的起始日不得晚於結束日，customerId=" +
                                        customerId_);
        }
        return ReportQuery(customerId_, startDate_, endDate_);
    }

private:
    std::string customerId_;
    std::optional<std::chrono::sys_days> startDate_;
    std::optional<std::chrono::sys_days> endDate_;
};
```

依據 : 設計模式應用原理知識「Builder」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、函式、控制流與局部結構原理憲章「CW-2.3 最小化狀態與變數生命週期」

#### Singleton（單例）

+ 變化點 : 實例的數量與存取方式；此模式不封裝業務規則的變體。
+ 引入時機 : 應先於組裝處建立單一實例並以參數注入；僅需要「只有一個實例」時，不應引入全域存取點。各使用端取得實例的方式已出現第二或第三種，且導致既有程式碼頻繁修改時，才應引入。
+ 寫法 : 引入時應以回傳 `const` 參考的函式與函式內 `static const` 變數實作，其初始化由語言保證只執行一次且具執行緒安全，不需雙重檢查鎖定；避免以全域存取點公開可變狀態（CW-2.2、CW-2.3、CW-5.5）。使用端仍應以參數接收實例，避免在核心計算內呼叫全域存取點。

```cpp
#include <chrono>

struct AppSettings {
    std::chrono::seconds requestTimeout;
};

inline constexpr std::chrono::seconds kDefaultRequestTimeout{30};

class RequestScheduler final {
public:
    explicit RequestScheduler(const AppSettings& settings)
        : requestTimeout_(settings.requestTimeout) {}

    [[nodiscard]] std::chrono::steady_clock::time_point calculateDeadline(
        std::chrono::steady_clock::time_point startTime) const {
        return startTime + requestTimeout_;
    }

private:
    std::chrono::seconds requestTimeout_;
};

[[nodiscard]] const AppSettings& getAppSettings() {
    static const AppSettings settings{.requestTimeout = kDefaultRequestTimeout};
    return settings;
}

[[nodiscard]] RequestScheduler createRequestScheduler() {
    return RequestScheduler(getAppSettings());
}
```

依據 : 設計模式應用原理知識「Singleton」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」「CW-2.3 最小化狀態與變數生命週期」、防禦性編程、錯誤處理與資源安全原理憲章「CW-5.5 併發安全與執行緒紀律」

### CW-3.2 結構型模式（Structural）

+ 變化點 : 既有型別的介面、附加職責的組合、子系統的組成或存取控制的方式。
+ 符合時機前，應直接呼叫既有型別；符合後，應以物件組合包裝，並由 `std::unique_ptr` 或參考表明是否擁有被包裝物件（SD-2.6、SD-2.10）。

依據 : 設計模式應用原理知識「CW-3.2 結構型模式」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.6 DIP」「SD-2.10 組合優於繼承」

#### Adapter（轉接器）

+ 變化點 : 外部型別的介面。
+ 引入時機 : 同一用途已出現第二或第三種介面不相容的外部型別，且每次替換都修改使用端時，應引入 Adapter；只有一種外部型別時，優先以單一轉換函式處理。
+ 寫法 : 應採用以組合持有外部型別的物件轉接器，避免以多重繼承取得外部型別實作的類別轉接器（SD-2.10）；外部的錯誤碼、單位與型別應在轉接器內轉換為內部型別，不外洩至 Target 介面。

```cpp
#include <cstdint>
#include <string>

enum class ChargeResult { Approved, Declined };

class PaymentGateway {
public:
    virtual ~PaymentGateway() = default;
    [[nodiscard]] virtual ChargeResult chargeCustomer(const std::string& customerId,
                                                      std::int64_t amountInCents) = 0;
};

class LegacyPaymentClient final {
public:
    static constexpr int kApprovedCode = 0;
    static constexpr int kDeclinedCode = 1;

    [[nodiscard]] int submitCharge(const std::string& customerId, double amount) {
        const bool isApproved = !customerId.empty() && amount > 0.0;
        return isApproved ? kApprovedCode : kDeclinedCode;
    }
};

class LegacyPaymentAdapter final : public PaymentGateway {
public:
    explicit LegacyPaymentAdapter(LegacyPaymentClient& client) : client_(client) {}

    [[nodiscard]] ChargeResult chargeCustomer(const std::string& customerId,
                                              std::int64_t amountInCents) override {
        const double amount = static_cast<double>(amountInCents) / kCentsPerUnit;
        const int resultCode = client_.submitCharge(customerId, amount);
        const bool isApproved = resultCode == LegacyPaymentClient::kApprovedCode;
        return isApproved ? ChargeResult::Approved : ChargeResult::Declined;
    }

private:
    static constexpr double kCentsPerUnit = 100.0;

    LegacyPaymentClient& client_;
};
```

依據 : 設計模式應用原理知識「Adapter」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.10 組合優於繼承」

#### Decorator（裝飾者）

+ 變化點 : 附加於同一介面的橫切職責及其組合。
+ 引入時機 : 日誌、快取、重試等附加職責已出現第二或第三種組合，且每次新增都修改原類別時，應引入 Decorator；只有一種固定職責時，優先直接寫於呼叫處。
+ 寫法 : 裝飾者應實作與被裝飾物件相同的介面，以 `std::unique_ptr` 持有下一層並委派，不改變介面契約（SD-2.4）。
+ 實踐 : 職責的順序由組裝處的包裝順序決定。

```cpp
#include <memory>
#include <ostream>
#include <string>
#include <utility>

class MessageSender {
public:
    virtual ~MessageSender() = default;
    virtual void sendMessage(const std::string& recipient, const std::string& body) = 0;
};

class LoggingMessageSender final : public MessageSender {
public:
    LoggingMessageSender(std::unique_ptr<MessageSender> innerSender, std::ostream& log)
        : innerSender_(std::move(innerSender)), log_(log) {}

    void sendMessage(const std::string& recipient, const std::string& body) override {
        innerSender_->sendMessage(recipient, body);
        log_ << "訊息已送出，位元組數=" << body.size() << '\n';
    }

private:
    std::unique_ptr<MessageSender> innerSender_;
    std::ostream& log_;
};
```

依據 : 設計模式應用原理知識「Decorator」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.4 LSP」「SD-2.10 組合優於繼承」

#### Facade（外觀）

+ 變化點 : 子系統的組成與呼叫順序。
+ 引入時機 : 相同的子系統呼叫順序已出現於第二或第三處使用端，且子系統變動時須逐處修改時，應引入 Facade；只有一處使用端時，優先直接呼叫子系統。
+ 寫法 : Facade 應只協調子系統物件，不加入業務計算（SD-2.2）；介面應只使用使用端的型別，避免回傳子系統物件（SD-2.11）。
+ 實踐 : 子系統的標頭檔僅由 Facade 的 `.cpp` 引入時，使用端不會因子系統變動而重新編譯。

```cpp
#include <cstdint>
#include <map>
#include <string>
#include <vector>

class StockLedger final {
public:
    void addStock(const std::string& sku, std::int64_t quantity) {
        quantityBySku_[sku] += quantity;
    }

    [[nodiscard]] bool hasStock(const std::string& sku) const {
        const auto stock = quantityBySku_.find(sku);
        return stock != quantityBySku_.end() && stock->second > 0;
    }

    void removeOne(const std::string& sku) { --quantityBySku_.at(sku); }

private:
    std::map<std::string, std::int64_t> quantityBySku_;
};

class ShippingQueue final {
public:
    void enqueueSku(const std::string& sku) { pendingSkus_.push_back(sku); }

private:
    std::vector<std::string> pendingSkus_;
};

enum class FulfillmentResult { Queued, OutOfStock };

class FulfillmentFacade final {
public:
    FulfillmentFacade(StockLedger& stockLedger, ShippingQueue& shippingQueue)
        : stockLedger_(stockLedger), shippingQueue_(shippingQueue) {}

    [[nodiscard]] FulfillmentResult fulfillItem(const std::string& sku) {
        if (!stockLedger_.hasStock(sku)) {
            return FulfillmentResult::OutOfStock;
        }
        shippingQueue_.enqueueSku(sku);
        stockLedger_.removeOne(sku);
        return FulfillmentResult::Queued;
    }

private:
    StockLedger& stockLedger_;
    ShippingQueue& shippingQueue_;
};
```

依據 : 設計模式應用原理知識「Facade」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.2 SRP」「SD-2.11 最小知識原則」

#### Proxy（代理）

+ 變化點 : 存取真實物件的控制方式，如快取、延遲建立、權限檢查或遠端通訊。
+ 引入時機 : 存取控制已出現第二或第三種，且每次新增都修改使用端或真實物件時，應引入 Proxy；延遲建立單一物件時，優先以 `std::optional` 成員於首次使用時建立。
+ 寫法 : 代理應實作與真實物件相同的介面並維持其契約（SD-2.4）；快取等可變狀態跨執行緒使用時依 CW-5.5 處理。
+ 實踐 : `std::shared_ptr` 與 `std::unique_ptr` 即為語言提供的智慧參照。

```cpp
#include <map>
#include <memory>
#include <string>
#include <utility>

class DocumentSource {
public:
    virtual ~DocumentSource() = default;
    [[nodiscard]] virtual std::string loadDocument(const std::string& documentId) = 0;
};

class CachingDocumentSource final : public DocumentSource {
public:
    explicit CachingDocumentSource(std::unique_ptr<DocumentSource> realSource)
        : realSource_(std::move(realSource)) {}

    [[nodiscard]] std::string loadDocument(const std::string& documentId) override {
        if (const auto cached = contentById_.find(documentId); cached != contentById_.end()) {
            return cached->second;
        }
        const std::string content = realSource_->loadDocument(documentId);
        contentById_.emplace(documentId, content);
        return content;
    }

private:
    std::unique_ptr<DocumentSource> realSource_;
    std::map<std::string, std::string> contentById_;
};
```

依據 : 設計模式應用原理知識「Proxy」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.4 LSP」、防禦性編程、錯誤處理與資源安全原理憲章「CW-5.5 併發安全與執行緒紀律」

### CW-3.3 行為型模式（Behavioral）

+ 變化點 : 演算法、狀態相依的行為、通知對象或請求的執行方式。
+ 符合時機前，應以 `if` 或 `switch` 直接實作，對 `enum class` 的 `switch` 應列出所有列舉值且不寫 `default`，使編譯器能警告遺漏；符合後，應以注入的可呼叫物件或介面實作取代條件分支。

依據 : 設計模式應用原理知識「CW-3.3 行為型模式」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Strategy（策略）

+ 變化點 : 可互換的演算法。
+ 引入時機 : 演算法已出現第二或第三種，且每次新增都修改同一段條件分支時，應引入 Strategy。
+ 寫法 : 只有單一操作的策略應以 `std::function` 或受 `concept` 約束的樣板參數表達；含多個操作時才定義抽象類別。屬於業務計算的策略應為純函式（CW-2.2）。
+ 實踐 : 執行期替換使用 `std::function` 或虛擬函式，編譯期決定時使用樣板參數。

```cpp
#include <cstdint>
#include <functional>
#include <utility>

using PricingRule = std::function<std::int64_t(std::int64_t)>;

inline constexpr std::int64_t kPercentBase = 100;
inline constexpr std::int64_t kMemberPricePercent = 90;
inline constexpr std::int64_t kClearancePricePercent = 50;

[[nodiscard]] constexpr std::int64_t applyMemberPrice(std::int64_t subtotalInCents) {
    return subtotalInCents * kMemberPricePercent / kPercentBase;
}

[[nodiscard]] constexpr std::int64_t applyClearancePrice(std::int64_t subtotalInCents) {
    return subtotalInCents * kClearancePricePercent / kPercentBase;
}

class PriceCalculator final {
public:
    explicit PriceCalculator(PricingRule pricingRule) : pricingRule_(std::move(pricingRule)) {}

    [[nodiscard]] std::int64_t calculatePrice(std::int64_t subtotalInCents) const {
        return pricingRule_(subtotalInCents);
    }

private:
    PricingRule pricingRule_;
};

[[nodiscard]] PriceCalculator createMemberPriceCalculator() {
    return PriceCalculator(applyMemberPrice);
}
```

依據 : 設計模式應用原理知識「Strategy」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

#### State（狀態）

+ 變化點 : 隨內部狀態改變的行為與轉移規則。
+ 引入時機 : 狀態已出現第二或第三種，且新增狀態須修改多個操作中重複的條件分支時，應引入 State；只有一個操作依狀態分支時，優先使用 `enum class` 搭配 `switch`。
+ 寫法 : 每個狀態的行為應集中於一個類別，轉移應以回傳新的狀態物件並替換 `std::unique_ptr` 表達，避免以多個布林成員組合出狀態。
+ 實踐 : 狀態集合封閉且各狀態帶有不同資料時，可用 `std::variant` 搭配 `std::visit` 表達；未處理的狀態會使編譯失敗。

```cpp
#include <memory>
#include <string>

class OrderState {
public:
    virtual ~OrderState() = default;
    [[nodiscard]] virtual std::unique_ptr<OrderState> createNextState() const = 0;
    [[nodiscard]] virtual std::string describeState() const = 0;
};

class ShippedState final : public OrderState {
public:
    // 已出貨為終止狀態，再次推進時維持原狀態
    [[nodiscard]] std::unique_ptr<OrderState> createNextState() const override {
        return std::make_unique<ShippedState>();
    }
    [[nodiscard]] std::string describeState() const override { return "已出貨"; }
};

class PaidState final : public OrderState {
public:
    [[nodiscard]] std::unique_ptr<OrderState> createNextState() const override {
        return std::make_unique<ShippedState>();
    }
    [[nodiscard]] std::string describeState() const override { return "已付款"; }
};

class PendingState final : public OrderState {
public:
    [[nodiscard]] std::unique_ptr<OrderState> createNextState() const override {
        return std::make_unique<PaidState>();
    }
    [[nodiscard]] std::string describeState() const override { return "待付款"; }
};

class OrderProgress final {
public:
    OrderProgress() : state_(std::make_unique<PendingState>()) {}

    void advance() { state_ = state_->createNextState(); }
    [[nodiscard]] std::string describeProgress() const { return state_->describeState(); }

private:
    std::unique_ptr<OrderState> state_;
};
```

依據 : 設計模式應用原理知識「State」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Observer（觀察者）

+ 變化點 : 受通知的對象與數量。
+ 引入時機 : 受通知的對象已出現第二或第三種，且每次新增都修改主題的程式碼時，應引入 Observer；只有一個對象時，優先直接呼叫。
+ 寫法 : 訂閱必須以 RAII 物件表達，由其銷毀取消訂閱（CW-5.4，NON-NEGOTIABLE）；跨執行緒使用時，應於鎖內複製觀察者清單、於鎖外通知（CW-5.5）。
+ 實踐 : 主題以 `std::weak_ptr` 保存觀察者，不延長其生命週期；推送模型以回呼參數傳遞變化內容。

```cpp
#include <cstdint>
#include <functional>
#include <memory>
#include <utility>
#include <vector>

using PriceObserver = std::function<void(std::int64_t)>;
using PriceSubscription = std::shared_ptr<const PriceObserver>;

class PricePublisher final {
public:
    [[nodiscard]] PriceSubscription subscribe(PriceObserver observer) {
        const PriceSubscription subscription =
            std::make_shared<const PriceObserver>(std::move(observer));
        observers_.push_back(subscription);
        return subscription;
    }

    void publishPrice(std::int64_t priceInCents) {
        std::erase_if(observers_, [](const auto& observer) { return observer.expired(); });
        // 觀察者可能在回呼中新增訂閱而使迭代器失效，故走訪複本
        const std::vector<std::weak_ptr<const PriceObserver>> currentObservers = observers_;
        for (const auto& observer : currentObservers) {
            if (const PriceSubscription activeObserver = observer.lock()) {
                (*activeObserver)(priceInCents);
            }
        }
    }

private:
    std::vector<std::weak_ptr<const PriceObserver>> observers_;
};
```

依據 : 設計模式應用原理知識「Observer」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、防禦性編程、錯誤處理與資源安全原理憲章「CW-5.4 確定性資源管理」「CW-5.5 併發安全與執行緒紀律」

#### Command（命令）

+ 變化點 : 請求的種類，以及請求執行的時間與方式。
+ 引入時機 : 需排隊、記錄或撤銷的請求已出現第二或第三種，且每次新增都修改發出端時，應引入 Command；請求立即執行且不需撤銷時，優先直接呼叫函式。
+ 寫法 : 不含撤銷的命令應以 `std::function<void()>` 或 `std::packaged_task` 表達；含撤銷時才定義抽象類別，並以 `std::unique_ptr` 保存於歷史清單。延後執行的命令應以值捕捉資料；捕捉參考時，被參考物件的生命週期應涵蓋命令。

```cpp
#include <memory>
#include <string>
#include <utility>
#include <vector>

class EditCommand {
public:
    virtual ~EditCommand() = default;
    virtual void execute() = 0;
    virtual void undo() = 0;
};

class AppendTextCommand final : public EditCommand {
public:
    AppendTextCommand(std::string& document, std::string text)
        : document_(document), text_(std::move(text)) {}

    void execute() override { document_ += text_; }
    void undo() override { document_.resize(document_.size() - text_.size()); }

private:
    std::string& document_;
    std::string text_;
};

class EditHistory final {
public:
    void executeCommand(std::unique_ptr<EditCommand> command) {
        command->execute();
        executedCommands_.push_back(std::move(command));
    }

    void undoLastCommand() {
        if (executedCommands_.empty()) {
            return;
        }
        executedCommands_.back()->undo();
        executedCommands_.pop_back();
    }

private:
    std::vector<std::unique_ptr<EditCommand>> executedCommands_;
};
```

依據 : 設計模式應用原理知識「Command」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」

#### Template Method（模板方法）

+ 變化點 : 固定流程中的個別步驟。
+ 引入時機 : 步驟順序相同的流程已出現第二或第三種，且調整順序時須逐一修改各流程時，應引入 Template Method。
+ 寫法 : 應優先將步驟定義為介面並注入固定流程的函式（SD-2.10）；組合無法表達時才採用繼承形式，此時骨架應為 `public` 的非虛擬函式，步驟應為 `private` 的純虛擬函式，使子類別無法改變順序。
+ 實踐 : 繼承形式在 C++ 稱為非虛擬介面（Non-Virtual Interface, NVI）；掛鉤操作以具預設空實作的虛擬函式表達。

```cpp
#include <string>
#include <vector>

class ImportSteps {
public:
    virtual ~ImportSteps() = default;
    [[nodiscard]] virtual std::vector<std::string> readRecords() = 0;
    [[nodiscard]] virtual bool isValidRecord(const std::string& record) const = 0;
    virtual void storeRecord(const std::string& record) = 0;
};

struct ImportSummary {
    int storedCount;
    int rejectedCount;
};

[[nodiscard]] ImportSummary importRecords(ImportSteps& steps) {
    int storedCount = 0;
    int rejectedCount = 0;
    for (const std::string& record : steps.readRecords()) {
        if (!steps.isValidRecord(record)) {
            ++rejectedCount;
            continue;
        }
        steps.storeRecord(record);
        ++storedCount;
    }
    return ImportSummary{.storedCount = storedCount, .rejectedCount = rejectedCount};
}
```

依據 : 設計模式應用原理知識「Template Method」 × 設計模式應用原理憲章「CW-3.4 模式選用準則」、模組、元件與物件導向設計原理憲章「SD-2.10 組合優於繼承」

## 治理

+ 效力 : 本指南依據所列憲章展開；同一事項另有規約規範時，以規約為準；規約未規範的事項依本指南，本指南未規範的事項依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目與細則不適用「以較細的一層為準」，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離本指南強度為應的要求時，須說明衝突與理由；可選手法與實踐可自行取捨，無須說明。
+ 知識來源 : 實踐與術語來自知識文件，不是要求；須成為要求時，先補入憲章再重新生成本指南。
+ 修訂程序 : 修訂先更新來源憲章、知識文件或指南定義，再重新生成本指南，並經開發人員確認；其後重跑依本指南展開的規約與程式撰寫。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其展開未經說明不偏離本指南；撰寫程式時，於虛擬碼新舊比對與風險評估核對變更是否符合本指南，並優先核對 `NON-NEGOTIABLE` 條目。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄適用等級、範式、通用寫法與設計模式四個章節。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。

**Version**: 1.0.1 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
