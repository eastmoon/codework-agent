# C++ 程式摘要指南

+ 依據 : 抽象層級提升原理憲章, 資料流、狀態變遷與副作用追蹤原理憲章, 控制流簡化與邊界條件捕捉原理憲章, 設計模式與程式慣用法還原原理憲章, 結構化表達與事實忠實度原理憲章, 設計模式應用原理知識

## 範疇

+ 本指南規範如何將既有的 C++20 程式碼解讀並還原為邏輯描述，不規範程式碼的撰寫方式。
+ 條目編號與 `NON-NEGOTIABLE` 標示沿用憲章。標示 `NON-NEGOTIABLE` 的條目強度為必須，未標示者為應。
+ 同一事項由多個條目規範時只寫於一處，並於該項要求末尾以括號列出所有條目編號；其他條目以「見 SM-x.x」指引。
+ 範例的程式碼是解讀對象，不是建議寫法，可能含有待揭露的缺陷；含缺陷者於「註」說明。範例的「失敗反應」依 SM-3.3 的三個問題作答。

## 抽象層級

### SM-1.1 從「How（語法操作）」轉向「What & Why（業務意圖）」

+ 鐵律 :
  - 摘要應以業務意圖陳述程式碼所做的事，避免描述宣告、遍歷、條件判斷與寫入容器等機械動作。
  - 迭代器、範圍 for、演算法呼叫與 lambda 應合併為其共同達成的目的，不應逐一轉述。
+ 辨識與表述 :

| C++20 語法或標準函式庫 | 摘要的表述 |
| --- | --- |
| 範圍 `for` 搭配 `if` 與 `push_back` / `emplace`、`std::copy_if`、`std::views::filter` | 「篩選出符合〈業務條件〉的〈對象〉」 |
| `std::transform`、`std::views::transform` | 「將每筆〈對象〉轉為〈目標〉」 |
| `std::accumulate`、`std::reduce`、迴圈內累加 | 「加總／彙整〈度量〉」 |
| `std::map`、`std::unordered_map` 的建立與填入 | 「依〈鍵的業務意義〉建立查詢索引」或「依〈鍵〉分組」 |
| `std::sort`、`std::ranges::sort` 搭配比較器或投影 | 「依〈業務欄位〉由小到大／由大到小排序」 |
| `std::erase_if`、erase–remove 寫法 | 「移除符合〈業務條件〉的〈對象〉」 |
| `std::any_of`、`std::all_of`、`std::none_of` | 「任一／全部／沒有〈對象〉符合〈業務條件〉」 |
| `std::move`、`reserve`、`auto`、`static_cast` | 不影響行為時不提及；影響所有權、精度或效能時，分別依 SM-2.3、SM-3.4、SM-1.2 陳述 |

+ 細則 :
  - 列舉值應表達為領域狀態，如 `status == OrderStatus::Paid` 表達為「已付款」。
  - `std::views` 的管線在迭代時才求值；函式回傳視圖而非容器時，應寫明「回傳延遲求值的篩選條件，走訪時才執行」，避免寫成已完成篩選。
+ 範例 :

```cpp
#include <string>
#include <unordered_map>
#include <vector>

enum class OrderStatus { Pending, Paid, Cancelled };
struct Order { std::string id; OrderStatus status; };

std::unordered_map<std::string, Order> indexPaidOrders(const std::vector<Order>& orders) {
    std::unordered_map<std::string, Order> index;
    for (const auto& order : orders) {
        if (order.status == OrderStatus::Paid) {
            index.emplace(order.id, order);
        }
    }
    return index;
}
```

  - 摘要 :
    - 篩選出所有已付款的訂單，並依訂單編號建立查詢索引；索引保存訂單的複本。
    - 副作用：無。
    - 失敗反應：降級處理：無；重試或補償：無；向上拋出：複製訂單或配置索引失敗時的標準例外（如 `std::bad_alloc`）。
    - 邊界行為：訂單編號重複時保留先出現者，後者靜默忽略（依據：`emplace` 不覆寫既有鍵）。
+ 反例 : 「宣告一個空的 `unordered_map`，以範圍 `for` 走訪 `orders`，若 `status` 等於 `Paid` 就呼叫 `emplace`，最後回傳」。

### SM-1.2 分層金字塔摘要（Hierarchical Pyramidal Summarization）

+ 鐵律 :
  - 摘要應依閱讀者需求決定展開到哪一層，並由外而內展開；避免略過外層直接陳述內層細節。
  - 各層應限於該層的內容，避免將內層細節混入外層。
+ 辨識與表述 :

| 層次 | C++20 的資訊來源 | 摘要的表述 |
| --- | --- | --- |
| 系統／模組層 | `namespace`、`export module` 介面、標頭檔的公開宣告、`#include` / `import` 的外部相依、建構子接收的介面 | 模組的角色、核心職責與外部相依 |
| 介面／公開契約層 | `public` 成員與自由函式的簽章、`const`、`noexcept`、`[[nodiscard]]`、`concept` / `requires` 約束、參數與回傳型別的所有權語意 | 輸入、輸出、前置與後置條件、所有權移轉、失敗的回報方式 |
| 執行流程層 | 函式主體的區塊、分支與狀態更新 | 關鍵階段、決策分支與狀態轉換 |
| 演算法與實作細節層 | 容器選用、`reserve`、自訂配置器、`alignas`、`memory_order`、`[[likely]]`、`#if` 平台分支、變通寫法 | 選用的目的、效能考量或規避的問題 |

+ 細則 :
  - 簽章的所有權語意應於契約層以文字表達：`std::unique_ptr<T>` 以值傳入為「取得所有權」；`std::shared_ptr<T>` 以值傳入為「共同持有」；`T&`、`T*`、`std::span`、`std::string_view` 為「借用，不持有」。裸指標的所有權無法由型別確認時，應依 SM-5.4 標註。
  - `requires` 與 `concept` 約束應寫為「可接受的型別條件」，並註明於編譯期檢查。
  - `private` 成員、匿名命名空間與 `detail` 命名空間的內容應歸入內層，避免寫入契約層。
  - 依 `#if` / `#ifdef` 編譯出不同行為時，應列出各條件對應的行為，避免只描述其中一支。
+ 範例 :

```cpp
#include <algorithm>
#include <optional>
#include <stdexcept>
#include <string>
#include <string_view>
#include <vector>

class PriceCatalog {
    struct Entry { std::string sku; long cents; };

    static auto locate(auto& entries, std::string_view sku) {
        return std::ranges::lower_bound(entries, sku, {}, [](const Entry& e) {
            return std::string_view(e.sku);
        });
    }

public:
    void update(std::string_view sku, long cents) {
        if (cents < 0) throw std::invalid_argument("negative price");
        const auto pos = locate(entries_, sku);
        if (pos != entries_.end() && pos->sku == sku) {
            pos->cents = cents;
        } else {
            entries_.insert(pos, Entry{std::string(sku), cents});
        }
    }

    std::optional<long> find(std::string_view sku) const {
        const auto pos = locate(entries_, sku);
        if (pos == entries_.end() || pos->sku != sku) return std::nullopt;
        return pos->cents;
    }

private:
    std::vector<Entry> entries_;
};
```

  - 摘要 :
    - 系統／模組層：價格目錄，在記憶體中保存商品編號與價格的對應；無外部系統相依。在整體系統中的使用者無法由此片段確認。
    - 介面／公開契約層：
      - 更新價格（`update`）：輸入商品編號與價格，價格為負時拒絕並拋出 `std::invalid_argument`；完成後該商品的價格為新值。〔副作用〕修改目錄物件本身的內容。
      - 查詢價格（`find`）：輸入商品編號，回傳其價格，查無時回傳無值（`std::nullopt`）；不修改目錄。
    - 執行流程層：更新時，商品已存在則覆寫價格，不存在則新增。
    - 演算法與實作細節層：以依商品編號排序的連續陣列保存，查找採二分搜尋；新增時插入排序位置以維持順序。
    - 失敗反應：降級處理：無；重試或補償：無；向上拋出：`std::invalid_argument`，以及新增時配置失敗的標準例外（如 `std::bad_alloc`）。
    - 隱含假設：呼叫端不會在更新的同時由其他執行緒存取同一目錄（依據：類別內無同步機制）。
+ 反例 : 「以 `lower_bound` 在 `vector` 中找到位置後 `insert`」作為摘要的第一句，未交代類別的角色與對外契約。

### SM-1.3 語意分塊（Semantic Chunking）

+ 鐵律 :
  - 摘要應將連續的程式碼行依子目標切分為區塊，以區塊為單位歸納，避免逐行對應。
  - 區塊名稱應陳述子目標。
  - 線性的區塊序列應以編號步驟呈現，作為執行流程層的關鍵階段（SM-1.2、SM-1.3、SM-5.3）。
+ 辨識與表述 :

| C++20 語法 | 分塊的判斷 |
| --- | --- |
| 函式開頭連續的 `if (...) return` / `throw` | 合為「拒絕執行的條件」，見 SM-3.1 |
| 宣告變數後緊接填值的迴圈或演算法 | 變數宣告與填值合為一塊，以產出的業務資料命名 |
| 立即呼叫的 lambda（IIFE）初始化 `const` 變數 | 整個 lambda 視為一塊，以所得的值命名 |
| 以大括號限定範圍的鎖或資源 | 範圍內的操作合為一塊，依 SM-4.2 寫出其目的 |
| `if constexpr`、`std::visit` 的多載集合 | 視為單一分派區塊，各分支為其選項 |

+ 細則 :
  - 空行、註解與大括號只能作為切分的線索；子目標相同時應合併，不同時應拆開。
  - 單一子目標的函式應整段視為一個區塊，不應為分塊而拆分。
+ 範例 :

```cpp
#include <stdexcept>
#include <vector>

struct Line { long unitPrice; int quantity; };
struct Quote { long subtotal; long shipping; long total; };

Quote buildQuote(const std::vector<Line>& lines, bool isMember) {
    if (lines.empty()) throw std::invalid_argument("no lines");

    long subtotal = 0;
    for (const auto& line : lines) subtotal += line.unitPrice * line.quantity;

    long shipping = 80;
    if (isMember || subtotal >= 1000) shipping = 0;

    return {subtotal, shipping, subtotal + shipping};
}
```

  - 摘要 :
    - 拒絕執行的條件：沒有任何明細時拋出 `std::invalid_argument`。
    - 主流程：
      1. 計算小計：加總各明細的單價乘以數量。
      2. 決定運費：會員或小計達 1000 者免運，其餘為 80。
      3. 組成報價：由明細清單產出報價（`Quote`），含小計、運費與兩者合計。
    - 副作用：無。
    - 失敗反應：降級處理：無；重試或補償：無；向上拋出：`std::invalid_argument`。
    - 隱含假設：單價與數量不為負（依據：未檢查）；金額未超出 `long` 範圍，超出時為未定義行為（依據：有號整數的乘法與加法未檢查溢位）。
    - 〔未確認〕80 與 1000 的幣別與訂定依據無法由程式碼得知。
+ 反例 : 「第 1 行檢查 `empty()`；第 2 行宣告 `subtotal`；第 3 行走訪 `lines`；第 4 行宣告 `shipping` 為 80」。

## 資料流與副作用

### SM-2.1 輸入－轉換－輸出映射（IPO, Input-Process-Output Mapping）

+ 鐵律 :
  - 摘要應依序呈現核心資料結構的輸入形態、轉換步驟與輸出形態，並以具體型別名稱指稱各階段的資料。
  - 應優先追蹤核心資料結構，避免羅列迴圈索引、迭代器與暫存緩衝區。
+ 辨識與表述 :

| C++20 語法或標準函式庫 | 摘要的表述 |
| --- | --- |
| `const T&`、`T`、`std::span<const T>`、`std::string_view` 參數 | 列為輸入，寫出型別與內容 |
| 非 `const` 的 `T&` / `T*`、`std::span<T>`、輸出迭代器（如 `std::back_inserter`） | 依函式的讀寫列為輸入、輸出或兩者；寫入部分依 SM-2.3 標註 |
| `std::istream&`、`std::filesystem::path` | 輸入來源為串流或檔案，寫出其內容格式 |
| `std::from_chars`、`std::stoi`、`std::istringstream >>` | 「由文字解析為〈型別〉」，並列為轉換步驟 |
| 回傳值、結構化繫結接收的 `std::tuple` / `struct` | 列為輸出；多值時逐一寫出各成員的意義 |
| `std::optional<T>`、`std::variant<T, E>` 回傳 | 寫出每一種可能的形態及其出現條件 |
| 就地處理的 `std::ranges::sort`、`std::erase_if` | 「形態不變，內容改為〈變化〉」 |

+ 細則 :
  - 函式樣板的輸入與輸出型別隨具現化而定時，應以約束條件描述型別，而非只寫 `T`。
  - 函式只委派給其他函式且未改變形態時，應只簡述委派對象；被委派函式的副作用見 SM-2.3。
+ 範例 :

```cpp
#include <charconv>
#include <istream>
#include <string>
#include <system_error>
#include <vector>

struct Reading { std::string sensorId; int milliCelsius; };

std::vector<Reading> parseReadings(std::istream& in) {
    std::vector<Reading> readings;
    std::string line;
    while (std::getline(in, line)) {
        const auto comma = line.find(',');
        if (comma == std::string::npos) continue;
        int celsius = 0;
        const char* first = line.data() + comma + 1;
        const char* last = line.data() + line.size();
        if (std::from_chars(first, last, celsius).ec != std::errc{}) continue;
        readings.push_back({line.substr(0, comma), celsius * 1000});
    }
    return readings;
}
```

  - 摘要 :
    - 輸入：文字串流（`std::istream`），每列為「感測器代號,攝氏整數溫度」。
    - 轉換：
      1. 逐列以第一個逗號切分為代號與溫度文字。
      2. 將溫度文字解析為整數，並由攝氏度換算為千分之一度。
    - 輸出：感測讀數清單（`std::vector<Reading>`），順序同輸入。
    - 〔副作用〕讀取傳入的串流，改變其讀取位置與狀態。
    - 失敗反應：
      - 降級處理：缺少逗號、溫度無法解析或超出 `int` 範圍的列靜默忽略，呼叫端無從得知略過的列數。
      - 重試或補償：無。
      - 向上拋出：配置失敗的標準例外（如 `std::bad_alloc`）；串流已由外部啟用例外時的 `std::ios_base::failure`。
    - 邊界行為：溫度後的多餘字元被忽略，`25abc` 解析為 25（依據：`from_chars` 只解析可辨識的前綴，且未檢查結束位置）；讀取錯誤與讀到結尾未區分，兩者皆回傳已解析的部分（依據：迴圈結束後未檢查串流狀態）。
    - 隱含假設：換算結果未超出 `int` 範圍，超出時為未定義行為（依據：`celsius * 1000` 未檢查溢位）。
+ 反例 : 「讀取輸入資料，處理後回傳結果」，未寫出文字列到 `Reading` 的形態演變。

### SM-2.2 狀態變遷顯性化（Explicit State Transition Extraction）

+ 鐵律 :
  - 以多個旗標或欄位推進生命週期時，摘要應還原為狀態轉移，每則包含起始狀態、觸發條件、目標狀態與伴隨動作，並以狀態轉移表呈現（SM-2.2、SM-5.3）。
  - 維持原狀態的情形與終止條件應一併列出，避免逐行複述賦值。
+ 辨識與表述 :

| C++20 語法或標準函式庫 | 摘要的表述 |
| --- | --- |
| `enum class` 成員搭配 `switch` | 以列舉值對應的業務狀態為狀態名稱；未處理的列舉值列為維持原狀態或依 `default` 的行為 |
| 多個 `bool` 成員、計數成員 | 以旗標組合描述狀態，不自行命名 |
| `std::variant<StateA, StateB>` 搭配 `std::visit`、`emplace` 或賦值 | 以作用中的型別為狀態，賦值為轉移 |
| `std::optional` 成員由無值變為有值、`std::unique_ptr` 由空變為非空 | 「尚未建立」與「已建立」兩種狀態 |
| `std::atomic<State>` 的 `compare_exchange_strong` / `compare_exchange_weak` | 起始狀態為預期值；比較失敗列為「由其他執行緒先行轉移」 |
| 移動建構或移動賦值後的來源物件 | 類別有定義時寫出其狀態；標準函式庫型別未另行規定者為「有效但未指定」 |

+ 細則 :
  - `switch` 缺少 `break` 而落入下一個 `case` 時，應依實際執行的動作描述轉移。
  - 轉移伴隨的外部狀態變更必須依 SM-2.3 標註（SM-2.2、SM-2.3）。
+ 範例 :

```cpp
#include <string_view>

class AlertSink {
public:
    virtual ~AlertSink() = default;
    virtual void send(std::string_view message) = 0;
};

class DeliveryAttempt {
public:
    explicit DeliveryAttempt(AlertSink& alerts) : alerts_(alerts) {}

    void onTimeout() {
        if (isClosed_) return;
        if (++timeouts_ < 3) return;
        isClosed_ = true;
        isFailed_ = true;
        alerts_.send("delivery failed");
    }

    void onConfirmed() {
        if (!isClosed_) isClosed_ = true;
    }

private:
    AlertSink& alerts_;
    int timeouts_ = 0;
    bool isClosed_ = false;
    bool isFailed_ = false;
};
```

  - 摘要 : 追蹤單次投遞的生命週期，由逾時與確認兩種事件推進。

    | 起始狀態 | 觸發條件 | 目標狀態 | 伴隨動作 |
    | --- | --- | --- | --- |
    | 未結束（`isClosed_` 為否） | 第 1、2 次逾時 | 維持未結束 | 累計逾時次數 |
    | 未結束 | 第 3 次逾時 | 已結束且失敗（`isClosed_`、`isFailed_` 皆為是） | 〔副作用〕送出投遞失敗告警 |
    | 未結束 | 收到確認 | 已結束且未失敗（僅 `isClosed_` 為是） | 無 |
    | 已結束（不論是否失敗） | 逾時或確認 | 維持不變 | 無，事件靜默忽略 |

    - 〔副作用〕兩種事件皆修改投遞物件本身的狀態；〔未確認〕告警的實際送達方式由 `AlertSink` 的實作決定，不在此片段中。
    - 失敗反應：降級處理：無；重試或補償：類別只累計逾時次數，本身不執行重新投遞，補償為無；向上拋出：告警實作拋出的例外未被攔截，此時狀態已轉為失敗且不還原。
    - 隱含假設：`AlertSink` 的生命週期不短於本物件（依據：以參考成員保存）；事件不會由多個執行緒同時觸發（依據：無同步機制）。
+ 反例 : 「`timeouts_` 加一，若不小於 3 則把 `isClosed_` 與 `isFailed_` 設為 `true` 並呼叫 `send()`」。

### SM-2.3 副作用與純粹性隔離（Side-Effect Isolation）（NON-NEGOTIABLE）

+ 鐵律 :
  - 摘要必須區分純粹的記憶體運算與外部狀態變更，並以 `〔副作用〕` 標記逐項標註後者，不得遺漏；沒有時須寫明「副作用：無」。
  - 名稱、註解或 `const` 未反映的隱藏狀態修改必須標註（SM-2.3、SM-5.1）。
  - 未產生外部狀態變更的運算不得標註為副作用。
+ 辨識與表述 : 下列類別必須逐一辨識。

| 類別 | C++20 語法或標準函式庫 | 摘要的表述 |
| --- | --- | --- |
| 資料庫 | 執行 SQL 的呼叫、交易物件的建立與 `commit` / `rollback` | 「〔副作用〕於同一交易內更新〈業務資料〉」，並寫出交易的起訖與交易外的操作 |
| 檔案與主控台 I/O | `std::fstream`、`std::fopen`、`std::filesystem` 的建立、複製、刪除、更名；`std::cout`、`std::cerr` | 寫出讀寫對象與動作；讀取亦須標註 |
| 外部 API 與訊息 | Socket、行程、外部程式庫與介面類別的呼叫 | 寫出對象與送出的內容 |
| 傳入物件的就地修改 | 寫入非 `const` 的 `T&`、`T*`、`std::span<T>`、輸出迭代器；經 `std::shared_ptr<T>` 修改所指物件；`T&&` 參數被移走 | 「〔副作用〕就地修改傳入的〈對象〉的〈欄位〉」或「取走傳入的〈對象〉的內容」 |
| 物件本身的狀態 | 成員函式修改資料成員，含 `mutable` 成員 | 「〔副作用〕修改物件本身的〈狀態〉」 |
| 全域、靜態與快取 | 命名空間範圍變數、`static` 區域變數與成員、`thread_local`、`std::setlocale`、`std::srand`、`errno` | 寫出被改變的共享狀態與其範圍（行程或執行緒） |

+ 細則 :
  - `const` 不得作為無副作用的依據：`const` 成員函式可修改 `mutable` 成員與指標所指的物件；`const std::shared_ptr<T>&` 仍可修改 `T`。
  - 以值傳入的參數及函式內建立且未傳出的區域物件，其修改不得標註為副作用；該值內含指標、參考或 `std::shared_ptr` 且修改其所指物件時，仍必須標註。
  - 建構子與解構子的動作必須納入：RAII 物件離開範圍時的提交、回滾、寫出、刪除與解鎖，須寫出發生的時點。
  - `std::map` 與 `std::unordered_map` 的 `operator[]` 在鍵不存在時會插入預設值，必須視為修改。
  - 傳入 `std::views` 或演算法的可呼叫物件有副作用時，必須標註；延遲求值者須寫明於走訪時發生。
  - 委派呼叫、虛擬函式、`std::function` 與轉移伴隨的動作所間接產生的副作用，同樣必須標註；實作不在範圍內時，須標示為 `〔未確認〕`，不得標示為純粹運算（SM-2.1、SM-2.2、SM-2.3、SM-5.4）。
  - 日誌、指標與追蹤寫入外部時仍為副作用，必須標註，但與業務副作用分開列出（SM-2.3、SM-4.3）。
+ 範例 :

```cpp
#include <string_view>
#include <vector>

struct Item { long skuId; int quantity; bool reserved = false; };

class Connection {
public:
    virtual ~Connection() = default;
    virtual void begin() = 0;
    virtual void execute(std::string_view sql, int quantity, long skuId) = 0;
    virtual void commit() = 0;
    virtual void rollback() noexcept = 0;
};

class EventBus {
public:
    virtual ~EventBus() = default;
    virtual void publish(std::string_view event) = 0;
};

class Transaction {
public:
    explicit Transaction(Connection& db) : db_(db) { db_.begin(); }
    ~Transaction() { if (!committed_) db_.rollback(); }
    Transaction(const Transaction&) = delete;
    Transaction& operator=(const Transaction&) = delete;
    void commit() { db_.commit(); committed_ = true; }
private:
    Connection& db_;
    bool committed_ = false;
};

int reserveStock(Connection& db, EventBus& bus, std::vector<Item>& items) {
    int total = 0;
    for (auto& item : items) {
        item.reserved = true;
        total += item.quantity;
    }
    Transaction tx(db);
    for (const auto& item : items) {
        db.execute("UPDATE inventory SET qty = qty - ? WHERE sku_id = ?", item.quantity, item.skuId);
    }
    tx.commit();
    bus.publish("StockReserved");
    return total;
}
```

  - 摘要 : 為一批品項保留庫存，回傳保留的總數量。
    1. 加總各品項的數量（純粹運算）；〔副作用〕就地將傳入的每個品項標為已保留。
    2. 〔副作用〕於同一交易內，逐項自庫存（`inventory`）扣減對應數量，全部完成後提交。
    3. 〔副作用〕提交後，於交易之外發布 `StockReserved` 事件。
    - 失敗反應：
      - 降級處理：無。
      - 重試或補償：無重試；交易開始後至提交完成前拋出例外時，交易物件解構而回滾庫存扣減。回滾範圍不含品項的已保留標記。
      - 向上拋出：資料庫與事件發布所拋出的例外皆未被攔截，具體類型無法由此片段確認。發布失敗時庫存已扣減且不回滾。
    - 隱含假設：庫存足夠且商品存在（依據：未檢查庫存量與受影響的筆數）；總數量未超出 `int` 範圍，超出時為未定義行為（依據：累加未檢查溢位）。
    - 〔未確認〕實際寫入與發布的行為由 `Connection` 與 `EventBus` 的實作決定。
  - 註 : 解讀對象含有缺陷，扣減失敗時品項仍標為已保留。
+ 反例 : 「計算總數量並保留庫存」，未標註資料庫寫入、交易邊界、事件發布與傳入品項的就地修改。

## 控制流與邊界條件

### SM-3.1 守衛條件與主路徑分離（Guard Clauses vs. Happy Path Separation）

+ 鐵律 :
  - 摘要應先列出「拒絕執行的條件」，再集中描述主流程；不應依巢狀層次逐層轉述。
  - 每條拒絕條件應寫出觸發條件與結果。
+ 辨識與表述 :

| C++20 語法或標準函式庫 | 摘要的表述 |
| --- | --- |
| 函式開頭的 `if (...) return` / `throw` / `co_return` | 「〈條件〉時回傳〈值〉／拋出〈例外類型〉」 |
| `if (ptr != nullptr) { ... }`、`if (opt) { ... }`、`if (auto it = m.find(k); it != m.end())` 包覆主流程 | 反轉為「〈對象〉不存在時〈結果〉」 |
| 迴圈開頭的 `if (...) continue` | 「略過〈條件〉的項目」，列為該迴圈的篩選條件，不列為函式的拒絕條件 |
| `assert(...)` | 「僅於未定義 `NDEBUG` 時檢查，不成立時中止程式」，並依 SM-3.4 列為假設 |
| `static_assert`、`requires`、`concept`、`= delete` | 「不符合〈型別條件〉時無法編譯」，列於契約，不列為執行期拒絕條件 |

+ 細則 :
  - 外層條件包覆主流程且 `else` 或函式結尾回傳失敗值時，應將各層條件反轉後列為拒絕條件，順序與原判斷順序一致。
  - 依業務狀態分派的 `switch`、`std::visit` 屬於主流程，不應列為拒絕條件。
+ 範例 :

```cpp
#include <numeric>
#include <optional>
#include <stdexcept>
#include <vector>

struct Customer { bool isMember; int discountPercent; };
struct Cart { Customer customer; std::vector<long> prices; };

std::optional<long> memberTotal(const Cart* cart) {
    if (cart != nullptr) {
        if (!cart->prices.empty()) {
            if (!cart->customer.isMember) throw std::domain_error("not a member");
            const long subtotal = std::accumulate(cart->prices.begin(), cart->prices.end(), 0L);
            return subtotal * (100 - cart->customer.discountPercent) / 100;
        }
        return 0;
    }
    return std::nullopt;
}
```

  - 摘要 :
    - 拒絕執行的條件：
      - 未提供購物車（空指標）時回傳無值。
      - 購物車沒有品項時回傳 0。
      - 顧客非會員時拋出 `std::domain_error`。
    - 主流程：由購物車（`Cart`）的品項價格加總出小計，套用會員折扣百分比後回傳折後金額。
    - 副作用：無。
    - 失敗反應：降級處理：無；重試或補償：無；向上拋出：`std::domain_error`。未提供購物車以無值回報，不拋出例外。
    - 邊界行為：折後金額的小數部分捨去（依據：整數除法向零截斷）。
    - 隱含假設：折扣百分比介於 0 至 100（依據：未檢查）；金額計算未超出 `long` 範圍，超出時為未定義行為（依據：未檢查溢位）。
+ 反例 : 「若指標不為空，則檢查價格是否為空；若不為空，再檢查是否為會員；若是則加總……」。

### SM-3.2 布林邏輯正規化與業務規則還原（Boolean Predicate De-Morgan & Simplification）

+ 鐵律 :
  - 摘要應將複雜、多重否定或位元運算的條件還原為正面的業務規則，不應逐字轉述運算子。
  - 還原後的敘述應與原條件式邏輯等價。
+ 辨識與表述 :

| C++20 語法或標準函式庫 | 解讀方式與表述 |
| --- | --- |
| `!`、`&&`、`\|\|` 混用，含替代記號 `not`、`and`、`or` | 依 `!`、`&&`、`\|\|` 的優先順序補上括號，以德摩根定律展開否定後寫為正面敘述 |
| `flags & kMask`、`flags & ~kMask`、`std::bitset::test` | 「具備〈旗標代表的狀態〉」 |
| `flags & kMask == 0` | `==` 先於 `&` 結合，實際為 `flags & (kMask == 0)`；依實際結果描述，並依 SM-5.1 判斷是否與名稱或註解矛盾 |
| 指標、`std::optional`、串流置於條件 | 「〈對象〉存在」「有值」「串流未失敗」；`std::optional<bool>` 的條件只判斷有無值，不判斷其內容 |
| `std::ranges::none_of`、`!std::ranges::any_of` | 「沒有任何〈對象〉符合〈條件〉」 |
| 有號與無號整數比較 | 有號數可能先轉為無號數；影響結果時寫出實際行為。`std::cmp_less` 等以數學值比較，直述即可 |
| `<=>` 與 `= default` 的比較 | 「依宣告順序逐一比較成員」 |

+ 細則 :
  - 短路求值使後段運算式不執行，且該運算式有副作用或前提時，應寫出其執行條件；多載的 `&&` 與 `||` 不具短路行為。
  - 旗標或常數意義不明時見 SM-5.4。
+ 範例 :

```cpp
constexpr unsigned kLocked = 1u << 0;
constexpr unsigned kVerified = 1u << 1;
constexpr unsigned kAdmin = 1u << 2;

bool canEdit(unsigned accountFlags, bool isExpired) {
    return !(isExpired || (accountFlags & kLocked) != 0 ||
             (!(accountFlags & kVerified) && (accountFlags & kAdmin) == 0));
}
```

  - 摘要 :
    - 帳號未過期且未鎖定，並且已通過驗證或具管理者身分時，可以編輯。
    - 副作用：無。
    - 失敗反應：降級處理：無；重試或補償：無；向上拋出：無。
+ 反例 :
  - 「不是『已過期或已鎖定，或未驗證且不是管理者』時回傳真」，逐字轉述運算子。
  - 「帳號未過期、未鎖定、已驗證且為管理者時可以編輯」，將「或」誤寫為「且」，與原條件不等價。

### SM-3.3 異常路徑與容錯語意解讀（Exception & Fallback Semantics）（NON-NEGOTIABLE）

+ 鐵律 :
  - 摘要必須同時寫出正常情況與失敗時的具體反應，不得以「處理錯誤」等字眼帶過。
  - 摘要必須逐一回答下列三個問題，不存在時須寫「無」：
    1. 降級處理：攔截哪些錯誤，改用什麼預設值或替代行為。攔截後未處理即繼續者，須寫明靜默忽略（SM-3.3、SM-3.4）。
    2. 重試或補償：觸發條件；有定義時寫出次數、間隔與補償或回滾的範圍。
    3. 向上拋出：例外類型，含未被攔截而向上傳遞者。
+ 辨識與表述 :

| C++20 語法或標準函式庫 | 必須寫出的內容 |
| --- | --- |
| `catch (const E&)` | 攔截的類型 `E` 及其衍生類別，與後續行為；多個 `catch` 依序比對，須寫出先後造成的差異 |
| `catch (...)` | 「攔截所有例外」；主體為空時寫明靜默忽略 |
| `throw;`、`throw Other(...)`、`std::throw_with_nested` | 原樣重新拋出，或轉換後的例外類型；是否保留原例外 |
| 解構子內的還原動作、copy-and-swap | 補償的範圍，與未還原的部分 |
| `noexcept` 函式或解構子內有例外逸出 | 「呼叫 `std::terminate` 終止程式」，不得寫為向上拋出；解構子預設為 `noexcept` |
| `std::thread` / `std::jthread` 的執行函式有例外逸出 | 「呼叫 `std::terminate` 終止程式」 |
| `std::async`、`std::packaged_task`、`std::promise::set_exception` | 例外保存於 `std::future`，於 `get()` 時重新拋出；未呼叫 `get()` 者，錯誤不會被得知 |
| 協程的 `promise_type::unhandled_exception` | 例外於恢復端或等待端的處理方式；承諾型別不在範圍內時標示 `〔未確認〕` |
| `std::optional`、`std::variant`、`std::error_code`、錯誤碼、`nullptr` 回傳 | 各失敗值代表的失敗，以及呼叫端檢查或忽略 |
| `std::error_code&` 多載、`std::from_chars`、`new (std::nothrow)` | 失敗不拋例外，改以回傳值或輸出參數回報；未檢查時寫明靜默忽略 |
| `iostream` 讀寫 | 預設只設定失敗狀態而不拋例外；未檢查時寫明靜默忽略 |
| `at()`、`std::stoi`、`std::optional::value()`、`std::get<T>(variant)`、參考的 `dynamic_cast` | 依序可能拋出 `std::out_of_range`；`std::invalid_argument` 或 `std::out_of_range`；`std::bad_optional_access`；`std::bad_variant_access`；`std::bad_cast` |
| `std::abort`、`std::exit`、`std::terminate` | 「終止程式」；`std::abort` 與 `std::exit` 不會解構自動變數 |

+ 細則 :
  - 未定義行為不是例外，不得寫為「拋出」或「失敗時回傳」；依 SM-3.4 列出觸發條件。
  - 記憶體配置失敗的例外可合併為一句，不得省略；範圍內另有攔截或位於 `noexcept` 函式時，須依實際反應個別寫出。
  - 被呼叫函式可能拋出的例外無法由範圍內確認時，須寫明類型未確認，不得寫「無」。
  - C++ 沒有 `finally`；無論成功與否都執行的清理由解構子達成，須寫出清理的內容。
+ 範例 :

```cpp
#include <chrono>
#include <filesystem>
#include <stdexcept>
#include <system_error>
#include <thread>

namespace fs = std::filesystem;

class StoreBusy : public std::runtime_error {
public:
    using std::runtime_error::runtime_error;
};

class ArchiveStore {
public:
    virtual ~ArchiveStore() = default;
    virtual void upload(const fs::path& file) = 0;
};

bool archiveReport(ArchiveStore& store, const fs::path& source, const fs::path& staging) {
    fs::copy_file(source, staging, fs::copy_options::overwrite_existing);
    std::error_code ignored;
    for (int attempt = 1; attempt <= 3; ++attempt) {
        try {
            store.upload(staging);
            fs::remove(staging, ignored);
            return true;
        } catch (const StoreBusy&) {
            std::this_thread::sleep_for(std::chrono::milliseconds(200 * attempt));
        } catch (...) {
            fs::remove(staging, ignored);
            throw;
        }
    }
    return false;
}
```

  - 摘要 : 將報表上傳至歸檔儲存區，回傳是否成功。
    1. 〔副作用〕將來源報表複製到暫存路徑，覆寫既有檔案。
    2. 〔副作用〕上傳暫存檔至儲存區；〔未確認〕實際行為由 `ArchiveStore` 的實作決定。
    3. 〔副作用〕上傳成功後刪除暫存檔，回傳成功。
    - 降級處理：三次皆遇儲存區忙碌（`StoreBusy`）時回傳失敗，不拋出例外；刪除暫存檔失敗時靜默忽略。
    - 重試或補償：`StoreBusy` 觸發重試，最多嘗試三次，各次失敗後等待 200、400、600 毫秒，第三次失敗後仍會等待才回傳。補償為遇其他例外時刪除暫存檔。
    - 向上拋出：複製失敗時的 `std::filesystem::filesystem_error`，此時不進行上傳；上傳時 `StoreBusy` 以外的例外於刪除暫存檔後原樣拋出，類型未確認；配置失敗的 `std::bad_alloc`。
    - 邊界行為：三次皆忙碌時，暫存檔保留未刪除（依據：迴圈結束後直接回傳，無清理動作）。
  - 註 : 解讀對象含有缺陷，忙碌而放棄時未清理暫存檔。
+ 反例 : 「複製報表並上傳，失敗時重試並處理例外」，未寫出重試條件、次數、間隔、暫存檔的去留與拋出的類型。

### SM-3.4 隱含假設與邊界行為識別（Implicit Assumptions & Edge Cases）

+ 鐵律 :
  - 摘要應列出程式碼未檢查但依賴的假設，以及以不報錯的方式改變結果的邊界行為，並各自註明依據的程式碼細節。
  - 已檢查並拒絕的條件見 SM-3.1，不應重複列為假設（SM-3.1、SM-3.4）。
+ 辨識與表述 :

| 面向 | C++20 語法或標準函式庫 | 應寫出的假設或行為 |
| --- | --- | --- |
| 順序與結構 | `std::lower_bound`、`std::binary_search`、`std::set_intersection`、`std::merge` | 假設輸入已依相同準則排序 |
| 順序與結構 | `std::unique` | 只移除相鄰的重複項；未排序時重複項會保留 |
| 順序與結構 | 走訪 `std::unordered_map` | 走訪順序未指定 |
| 範圍 | `operator[]`、`front()`、`back()`、解參考 `end()`、`std::span` 索引 | 假設索引有效或容器非空；違反時為未定義行為 |
| 空值 | 解參考裸指標、智慧指標，`*optional` | 假設非空或有值；違反時為未定義行為 |
| 空值 | `value_or`、`map::operator[]` | 無值時採用的預設值；後者同時插入該鍵 |
| 數值 | 整數 `/`、`%`、浮點數轉整數 | 向零截斷；整數除以零為未定義行為 |
| 數值 | 有號整數溢位、無號整數溢位 | 前者為未定義行為，後者為模數迴繞 |
| 數值 | 窄化轉換、`std::accumulate` 的初始值型別 | 結果型別的範圍與精度，如初始值 `0` 會使浮點數加總逐次截斷為整數 |
| 時間 | `std::chrono::system_clock`、`sys_time` | 以 Unix 時間計算，視為 UTC |
| 時間 | `std::localtime`、`std::mktime`、`std::chrono::current_zone` | 依執行環境的時區轉換 |
| 時間 | `duration_cast` 與 `floor` | 前者向零截斷，後者向負無限大取整 |
| 生命週期 | 保存 `std::string_view`、`std::span`、參考或以參考捕捉的 lambda | 假設來源物件的生命週期不短於使用者 |
| 並行 | 存取共享資料而無同步 | 假設由呼叫端序列化存取；違反時為資料競爭，屬未定義行為 |

+ 細則 :
  - 未定義行為應寫為「〈條件〉時為未定義行為」，避免描述其具體結果，如崩潰或回傳零。
  - 結果隨平台或編譯設定而異時（如 `long` 的寬度、`char` 的正負號），應寫明由實作定義；影響結果時才列出。
+ 範例 :

```cpp
#include <algorithm>
#include <span>

struct Sample { long long epochSeconds; int value; };

int averageSince(std::span<const Sample> samples, long long from) {
    const auto first = std::ranges::lower_bound(samples, from, {}, &Sample::epochSeconds);
    long long total = 0;
    for (auto it = first; it != samples.end(); ++it) total += it->value;
    return static_cast<int>(total / (samples.end() - first));
}
```

  - 摘要 :
    - 由取樣清單（`std::span<const Sample>`）取出指定時間（含）之後的樣本，回傳其數值的平均。
    - 副作用：無。
    - 失敗反應：降級處理：無；重試或補償：無；向上拋出：無。
    - 隱含假設：
      - 樣本已依時間由早到晚排序（依據：以 `lower_bound` 尋找起點）。
      - 指定時間之後至少有一筆樣本，否則除以零，為未定義行為（依據：未檢查筆數）。
      - 指定時間與樣本時間採用相同的單位與起算點（依據：兩者直接比較）。
    - 邊界行為：平均值的小數部分向零截斷（依據：整數除法）。
+ 反例 : 「計算指定時間之後的平均值；沒有樣本時回傳 0」，未指出排序前提，並對未定義行為臆測結果。

## 模式與慣用法

### SM-4.1 設計模式反向識別（Reverse Design Pattern Mapping）

+ 鐵律 :
  - 識別出設計模式時，應以「中文名稱（英文原名）」摘要結構，並接續其在此處的用途；不應逐一展開子類別的呼叫細節。
  - 識別應依據結構，避免僅憑類別或檔案命名推定；未識別出模式時，不應附會模式名稱。
+ 辨識與表述 : 模式名稱採用設計模式應用原理知識的術語。

| 模式名稱 | C++20 的結構特徵 |
| --- | --- |
| 工廠方法（Factory Method） | 基底類別宣告回傳 `std::unique_ptr<Product>` 的虛擬函式，由衍生類別覆寫決定具體類別 |
| 抽象工廠（Abstract Factory） | 抽象類別宣告多個建立函式，每個衍生類別建立同一家族的產品 |
| 建造者（Builder） | 設定函式回傳 `*this` 的參考以串接，最後由 `build()` 產生目標物件；或由 Director 經抽象建造介面依固定步驟建構 |
| 單例（Singleton） | 私有建構子、刪除複製，以 `static` 區域變數或靜態成員提供唯一實例 |
| 轉接器（Adapter） | 實作目標介面並持有（或私有繼承）介面不同的既有類別，轉譯其呼叫 |
| 裝飾者（Decorator） | 實作與所持有物件相同的介面，轉送呼叫並增添職責，可層層包裝 |
| 外觀（Facade） | 單一類別協調多個子系統物件，提供較高層次的操作 |
| 代理（Proxy） | 實作與真實物件相同的介面，控制其存取、延遲建立或快取 |
| 策略（Strategy） | 持有抽象介面的指標或 `std::function`，由外部決定並可替換演算法 |
| 狀態（State） | 持有目前狀態物件或 `std::variant`，由內部依轉移規則替換，行為隨之改變 |
| 觀察者（Observer） | 保存回呼或觀察者介面的清單，狀態改變時逐一通知 |
| 命令（Command） | 將請求封裝為具執行操作的物件或 `std::function`，存入佇列或歷史清單 |
| 模板方法（Template Method） | 非虛擬的公開函式依固定順序呼叫 `private` 或 `protected` 虛擬函式 |

+ 細則 :
  - 演算法以樣板參數或 CRTP 於編譯期選定時，應寫明「於編譯期選定，執行期不可替換」。
  - 回傳具體產品的自由函式或依參數分支的建立函式，不符合工廠方法的結構，應描述為「依〈條件〉建立〈產品〉」。
  - 裝飾者與代理、策略與狀態的結構相近，應依職責增添或存取控制、外部替換或內部轉移區分；無法區分時，應依 SM-5.4 標註。
  - 以模式名稱取代子類別細節時，各實作的副作用與失敗反應仍必須依 SM-2.3、SM-3.3 寫出。
+ 範例 :

```cpp
#include <memory>
#include <utility>

class ShippingRule {
public:
    virtual ~ShippingRule() = default;
    virtual long feeFor(long grams) const = 0;
};

class FlatRule final : public ShippingRule {
public:
    long feeFor(long) const override { return 100; }
};

class WeightRule final : public ShippingRule {
public:
    long feeFor(long grams) const override { return 60 + grams / 500 * 10; }
};

class ShippingCalculator {
public:
    explicit ShippingCalculator(std::unique_ptr<const ShippingRule> rule) : rule_(std::move(rule)) {}
    void use(std::unique_ptr<const ShippingRule> rule) { rule_ = std::move(rule); }
    long quote(long grams) const { return rule_->feeFor(grams); }
private:
    std::unique_ptr<const ShippingRule> rule_;
};
```

  - 摘要 :
    - 採用策略模式（Strategy Pattern），使運費計價規則可於執行期替換；現有規則為固定費用與依重量計費。
    - 運費計算器取得計價規則的所有權，由使用端於建立時指定。報價時輸入重量、回傳運費，不修改計算器。
    - 〔副作用〕更換規則（`use`）修改計算器本身的狀態，並銷毀原規則。
    - 失敗反應：降級處理：無；重試或補償：無；向上拋出：現有兩種規則皆無，其他規則的實作未確認。
    - 隱含假設：規則不為空指標，否則報價時為未定義行為（依據：未檢查 `rule_`）；重量不為負（依據：未檢查）。
    - 邊界行為：依重量計費時，未滿 500 公克的部分不計費（依據：整數除法向零截斷）。
    - 〔未確認〕運費的幣別與費率依據無法由程式碼得知。
+ 反例 : 「規則為 `FlatRule` 時呼叫其 `feeFor` 回傳 100；為 `WeightRule` 時呼叫其 `feeFor` 計算……」。

### SM-4.2 語言慣用法與並發原語抽象（Language Idioms & Concurrency Primitives）

+ 鐵律 :
  - 摘要應將同步與資源管理語法解讀為工程目的，寫出受保障的對象與性質，並保留原語名稱作為手段；不應僅複述操作步驟（SM-1.1、SM-4.2）。
  - 所防止的後果能由程式碼判斷時，應一併寫出；上下文無法支撐的目的不應寫入。
+ 辨識與表述 :

| C++20 語法或標準函式庫 | 工程目的的表述 |
| --- | --- |
| `std::mutex` 搭配 `std::scoped_lock`、`std::lock_guard`、`std::unique_lock` | 「以互斥鎖確保〈對象〉的〈操作〉不被其他執行緒交錯」；`std::scoped_lock` 同時鎖定多個互斥鎖時，加註避免死結 |
| `std::shared_mutex` 搭配 `std::shared_lock` | 「允許並行讀取，寫入時獨占」 |
| `std::atomic` 的 `fetch_add`、`compare_exchange_*` | 「以原子操作確保〈計數／狀態〉更新不遺失」；比較交換迴圈為「更新期間值已改變時重新計算」 |
| `std::condition_variable`、`std::atomic::wait` | 「等待〈條件〉成立而不忙碌輪詢」 |
| `std::counting_semaphore`、`std::latch`、`std::barrier` | 「限制同時進行的〈工作〉數量」「等待〈N〉項工作完成」「使各執行緒於每一階段同步」 |
| `std::call_once`、`static` 區域變數 | 「〈對象〉只初始化一次，且初始化為執行緒安全」 |
| `std::jthread`、`std::stop_token` | 「可要求停止，並於物件解構時要求停止且等待執行緒結束」 |
| 互斥鎖加條件變數與佇列 | 「執行緒間傳遞〈工作〉的佇列」；C++20 標準函式庫沒有 Channel，此組合達成相同目的 |
| `std::unique_ptr`、含自訂刪除器者、自訂 RAII 類別 | 「確保〈資源〉在所有離開路徑（含例外）皆釋放」 |
| `std::shared_ptr`、`std::weak_ptr` | 「由最後一個持有者釋放」「觀察而不延長生命週期」 |
| copy-and-swap | 「更新失敗時保留原內容」 |
| `co_await`、`co_yield` | 「於〈等待對象〉完成前暫停」「逐項產生〈對象〉」；恢復的執行緒無法確認時，依 SM-5.4 標註 |

+ 細則 :
  - `std::shared_ptr` 只保證參考計數的執行緒安全，不應寫為所指物件的存取為執行緒安全。
  - 鎖的範圍未涵蓋全部相關存取時，應寫出未受保護的部分，不應概括為「執行緒安全」。
  - 指定 `std::memory_order_relaxed` 時，應寫明只保證原子性，不保證與其他記憶體存取的順序。
+ 範例 :

```cpp
#include <condition_variable>
#include <deque>
#include <mutex>
#include <optional>
#include <stop_token>
#include <string>
#include <utility>

class JobQueue {
public:
    void push(std::string job) {
        {
            std::scoped_lock lock(mutex_);
            jobs_.push_back(std::move(job));
        }
        ready_.notify_one();
    }

    std::optional<std::string> pop(std::stop_token stop) {
        std::unique_lock lock(mutex_);
        if (!ready_.wait(lock, stop, [this] { return !jobs_.empty(); })) return std::nullopt;
        std::string job = std::move(jobs_.front());
        jobs_.pop_front();
        return job;
    }

private:
    std::mutex mutex_;
    std::condition_variable_any ready_;
    std::deque<std::string> jobs_;
};
```

  - 摘要 : 供多個執行緒傳遞工作的先進先出佇列。
    - 以互斥鎖確保工作的加入與取出不被交錯，防止同一工作被重複取出。
    - 以條件變數使取出端在佇列為空時等待，不忙碌輪詢；停止請求（`std::stop_token`）可中斷等待。
    - 〔副作用〕加入（`push`）將工作置於佇列尾端並喚醒一個等待者；取出（`pop`）自佇列前端移除工作並回傳。
    - 失敗反應：降級處理：無；重試或補償：無；向上拋出：互斥鎖操作失敗的 `std::system_error`、配置失敗的標準例外（如 `std::bad_alloc`）。要求停止且佇列為空時，取出回傳無值，不拋出例外。
    - 邊界行為：已要求停止但佇列仍有工作時，取出照常回傳工作（依據：`wait` 的回傳值為佇列非空的判斷結果）；佇列長度無上限（依據：加入時未檢查數量）。
+ 反例 : 「先鎖定 `mutex_`，將工作 `push_back`，解鎖後呼叫 `notify_one`」，未說明工程目的。

### SM-4.3 橫切關注點過濾（Cross-Cutting Concerns Filtering）

+ 鐵律 :
  - 摘要核心業務邏輯時，應將日誌、指標、追蹤等基礎設施程式碼與業務規則區隔，不應穿插於主流程。
  - 需要提及時應獨立列出；其副作用的標註見 SM-2.3。
+ 辨識與表述 :

| C++20 語法或標準函式庫 | 處理方式 |
| --- | --- |
| `std::clog`、`std::cerr`、`std::ostream&` 的診斷輸出、日誌巨集 | 獨立列為「基礎設施：記錄〈事件〉」 |
| `std::source_location`、`__FILE__`、`__LINE__` | 視為診斷資訊，不寫入主流程 |
| `std::chrono::steady_clock` 計時並送出耗時 | 獨立列為「基礎設施：量測〈操作〉的耗時」；計時結果決定業務分支（如逾時）時，屬於主流程 |
| 建構時開始、解構時結束的追蹤或計時物件 | 獨立列出涵蓋範圍 |
| `#ifdef` 控制的除錯輸出 | 獨立列出啟用條件 |

+ 細則 :
  - 日誌或指標只在部分路徑執行時，應於基礎設施項目中寫明。
  - 日誌引數內含有改變業務狀態的運算式時，該運算式屬於業務行為，應寫入主流程。
  - 摘要對象本身即為日誌、指標或追蹤元件時，不適用本條。
  - 鎖與資源管理不屬於本條區隔的對象，見 SM-4.2。
+ 範例 :

```cpp
#include <chrono>
#include <ostream>
#include <string>
#include <string_view>

struct Booking { std::string id; int paid; int hoursLeft; bool cancelled = false; };

class Metrics {
public:
    virtual ~Metrics() = default;
    virtual void observe(std::string_view name, double value) = 0;
};

int cancelBooking(Booking& booking, std::ostream& log, Metrics& metrics) {
    log << "cancel begin " << booking.id << '\n';
    const auto start = std::chrono::steady_clock::now();
    if (booking.hoursLeft <= 0) {
        log << "cancel rejected " << booking.id << '\n';
        return 0;
    }
    const int refund = booking.hoursLeft >= 48 ? booking.paid : booking.paid / 2;
    booking.cancelled = true;
    const std::chrono::duration<double> elapsed = std::chrono::steady_clock::now() - start;
    metrics.observe("cancel_seconds", elapsed.count());
    log << "cancel done " << booking.id << '\n';
    return refund;
}
```

  - 摘要 : 取消訂位並回傳退款金額。
    - 拒絕執行的條件：剩餘時數為 0 或以下時不取消，回傳 0。
    - 主流程：
      1. 決定退款：剩餘 48 小時以上全額退款，不足 48 小時退半額。
      2. 〔副作用〕就地將傳入的訂位標為已取消。
    - 基礎設施：〔副作用〕於開始、拒絕與完成時寫入日誌串流；〔副作用〕完成時送出取消耗時指標，拒絕時不送出。〔未確認〕指標的送出方式由 `Metrics` 的實作決定。
    - 失敗反應：降級處理：日誌寫入失敗時靜默忽略（預設的串流設定下）；重試或補償：無；向上拋出：指標實作拋出的例外未被攔截，類型未確認，此時訂位已標為取消；日誌串流已由外部啟用例外時的 `std::ios_base::failure`。
    - 邊界行為：半額退款的小數部分捨去（依據：整數除法向零截斷）。
    - 隱含假設：訂位尚未取消，重複呼叫會再次回傳退款金額（依據：未檢查 `cancelled`）；剩餘時數為距離服務開始的時數，此意義由欄位名稱推測（依據：`hoursLeft` 無其他說明）。
+ 反例 : 「寫入開始日誌、記錄起始時間、檢查剩餘時數、計算退款、送出指標、寫入完成日誌」。

## 忠實度與表達

### SM-5.1 嚴格忠於實作（Code Grounding / No Hallucination）（NON-NEGOTIABLE）

+ 鐵律 :
  - 摘要必須完全基於程式碼的實際行為；函式名稱與註解只能作為線索，不得作為行為的依據。
  - 名稱、註解或宣告與實際邏輯不符時，摘要必須描述實際行為，並以 `〔矛盾〕` 標記指出不符之處。
  - 隱藏的狀態修改見 SM-2.3。
+ 辨識與表述 : 下列情形的實際行為容易與名稱或外觀不符，必須依語言規則確認後描述。

| C++20 語法或標準函式庫 | 必須確認的實際行為 |
| --- | --- |
| 名為 `get`、`find`、`is`、`contains` 的函式 | 是否修改成員、插入鍵或執行 I/O |
| 多載運算子（`operator+`、`operator==`、`operator bool`） | 實作的行為，不得假定與內建運算子相同 |
| 同名但參數不同、未標 `override` 的成員函式 | 是隱藏還是覆寫基底類別的函式；經由基底參考呼叫時實際執行何者 |
| 以值傳遞或以值攔截多型物件 | 物件切割（Slicing），只保留基底部分 |
| `std::move(x)` | 只是轉型；目標沒有移動操作或 `x` 為 `const` 時，實際執行複製 |
| `std::remove`、`std::remove_if` | 只搬移元素，不縮減容器；未接 `erase` 時容器大小不變 |
| 建構子與解構子內呼叫虛擬函式 | 執行目前建構中類別的版本，而非衍生類別的覆寫 |
| 巨集 | 展開後的程式碼，含重複求值的引數 |
| `// 執行緒安全`、`// 不拋例外` 等註解 | 是否有對應的同步原語或 `noexcept` |

+ 細則 :
  - 呼叫的定義不在範圍內時，必須描述呼叫本身並依 SM-5.4 標註，不得依名稱補足其行為。
  - 以隱含轉換、引數相依查找（ADL）或樣板特化決定呼叫對象時，須確認實際選中的多載；無法確認時須標註。
+ 範例 :

```cpp
#include <string>
#include <unordered_map>

struct Session { int hits = 0; };

class SessionStore {
public:
    // 查詢連線階段是否存在，不會修改資料
    bool contains(const std::string& token) {
        return ++sessions_[token].hits > 0;
    }
private:
    std::unordered_map<std::string, Session> sessions_;
};
```

  - 摘要 :
    - 將指定憑證的連線階段命中次數加一；憑證不存在時先建立新的連線階段。一律回傳真。
    - 〔副作用〕修改儲存區本身：新增連線階段（憑證不存在時）並累加命中次數。
    - 〔矛盾〕函式名稱與註解表示「查詢是否存在且不修改資料」；實際上會新增並修改資料，且回傳值無法用於判斷憑證是否存在。
    - 失敗反應：降級處理：無；重試或補償：無；向上拋出：新增時配置失敗的標準例外（如 `std::bad_alloc`）。
    - 隱含假設：命中次數未超出 `int` 範圍，超出時為未定義行為（依據：遞增未檢查溢位）。
  - 註 : 解讀對象含有缺陷，名稱與註解皆與行為不符。
+ 反例 : 「檢查連線階段是否存在，回傳布林值」，依名稱與註解推測，遺漏插入與累加。

### SM-5.2 通用語言對齊（Ubiquitous Language Alignment）

+ 鐵律 :
  - 摘要應以領域的業務術語取代變數、型別、欄位與資料表名稱，避免堆砌未解釋的縮寫。
  - 術語應與 SA-3.3「通用語言」的領域術語（Glossary）一致；不一致時以 SA-3.3 為準。
  - 核心資料結構應以業務術語敘述，並於首次出現時以括號附註型別名稱，兼顧術語與形態追蹤（SM-2.1、SM-5.2）。
+ 辨識與表述 :

| C++20 的識別名稱 | 摘要的表述 |
| --- | --- |
| 前綴與後綴：`m_`、`_`、`k`、`p`、`_t`、`_ptr` | 去除後再對應業務術語 |
| `using` / `typedef` 別名、強型別包裝（如 `struct OrderId { long value; };`） | 採用別名或包裝型別所表達的業務概念，而非底層型別 |
| `enum class` 的列舉值 | 對應的業務狀態或類別 |
| `namespace` 與類別名稱 | 作為判斷領域的線索 |
| 字串內的 SQL 資料表與欄位名稱 | 對應的業務資料，可附註原名 |
| 樣板參數 `T`、`It`、`Pred` | 以其角色描述，如「可比較的元素型別」「篩選條件」 |

+ 細則 :
  - 對應關係應以註解、型別、列舉或使用情境為依據；無法確認時應依 SM-5.4 標註，不應自行杜撰術語。
  - 標準函式庫的名稱屬於技術名詞，需要提及時應保留原名。
+ 範例 :

```cpp
#include <string>
#include <vector>

// 庫存明細：倉庫代碼、品項編號、在庫量、已保留量
struct inv_dtl { std::string whs_cd; long itm_no; int oh_qty; int rsv_qty; };

long calc_avl(const std::vector<inv_dtl>& v, const std::string& w) {
    long r = 0;
    for (const auto& d : v) {
        if (d.whs_cd == w) r += d.oh_qty - d.rsv_qty;
    }
    return r;
}
```

  - 摘要 :
    - 由庫存明細清單（`inv_dtl`）加總指定倉庫所有品項的可用量，可用量為在庫量減去已保留量。
    - 副作用：無。
    - 失敗反應：降級處理：無；重試或補償：無；向上拋出：無。
    - 邊界行為：倉庫沒有任何明細時回傳 0，與可用量恰為 0 無法區分（依據：初始值為 0 且未記錄是否有符合的明細）；已保留量大於在庫量時，差額為負並抵減總和（依據：未檢查大小）。
    - 隱含假設：數量的相減與加總未超出型別範圍，超出時為未定義行為（依據：未檢查溢位）。
    - 〔未確認〕倉庫、在庫量與已保留量的名稱取自程式碼註解；「可用量」由函式名稱 `calc_avl` 與計算式推測，尚待與領域術語核對。
+ 反例 : 「走訪 `v`，若 `whs_cd` 等於 `w`，則 `r` 加上 `oh_qty` 減 `rsv_qty`」。

### SM-5.3 多模態邏輯呈現（Structured Representation）

+ 鐵律 :
  - 摘要應依邏輯特性選擇表達形式，避免將多分支、多狀態或跨元件的邏輯擠成一段純文字。
+ 辨識與表述 :

| 邏輯特性 | C++20 的語法線索 | 表達形式 |
| --- | --- | --- |
| 線性流程 | 依序執行的區塊、`std::views` 管線 | 編號步驟，見 SM-1.3 |
| 多條件組合規則 | 巢狀 `if`、多個 `bool` 或列舉的組合、三元運算子、對 `std::tuple` 或多個 `std::variant` 的 `std::visit` | 決策表 |
| 生命週期演變 | 狀態列舉、旗標組合、狀態型別的 `std::variant` | 狀態轉移表，見 SM-2.2 |
| 跨元件互動 | 多個介面物件間的呼叫、回呼、執行緒或協程間的傳遞 | 循序描述，列出發送者、接收者與訊息 |
| 單一行為 | 無分支的單一運算式 | 敘述句 |

+ 細則 :
  - 決策表應涵蓋所有條件組合；不影響結果的條件以「不限」表示，並依程式碼的判斷順序確認各列互斥。
  - 循序描述應區分同步呼叫與非同步執行（如 `std::async`、`std::jthread`）；沒有同步關係的操作，不應寫成固定的先後順序。
  - 編譯期分派（`if constexpr`、多載、樣板特化）與執行期分支並存時，應分開呈現。
+ 範例 :

```cpp
enum class Route { Auto, Manual, Reject };

Route routeClaim(long amount, bool hasReceipt, bool isRepeat) {
    if (!hasReceipt) return isRepeat ? Route::Reject : Route::Manual;
    if (amount > 5000 || isRepeat) return Route::Manual;
    return Route::Auto;
}
```

  - 摘要 : 依收據、是否重複申請與金額，決定理賠申請的處理方式。

    | 有收據 | 重複申請 | 金額 | 處理方式 |
    | --- | --- | --- | --- |
    | 否 | 是 | 不限 | 拒絕 |
    | 否 | 否 | 不限 | 人工審核 |
    | 是 | 是 | 不限 | 人工審核 |
    | 是 | 否 | 大於 5000 | 人工審核 |
    | 是 | 否 | 5000 以下 | 自動處理 |

    - 副作用：無。
    - 失敗反應：降級處理：無；重試或補償：無；向上拋出：無。
    - 邊界行為：金額為負時視同 5000 以下（依據：未檢查下限）。
    - 〔未確認〕「理賠」與「重複申請」由名稱 `routeClaim`、`isRepeat` 推測；5000 的幣別與訂定依據無法由程式碼得知。
+ 反例 : 「沒有收據時若重複則拒絕否則人工，有收據時金額超過 5000 或重複也是人工，其他自動」，擠成一段而難以核對。

### SM-5.4 不確定性顯性標註（Explicit Ambiguity Flagging）

+ 鐵律 :
  - 行為無法由當前上下文確認時，摘要應以 `〔未確認〕` 標記標註，區分已確認與推測的行為，並寫出無法確認的原因。
  - 避免對無法驗證的外部行為給予保證。
  - 旗標、常數、魔術數字或識別名稱的業務意義無法確認時，應保留原名稱或數值並註明意義未明，不應臆測業務名稱（SM-3.2、SM-5.2、SM-5.4）。
+ 辨識與表述 :

| C++20 語法或標準函式庫 | 無法確認的原因與表述 |
| --- | --- |
| 只有宣告的函式、`extern "C"` 介面、預先編譯的程式庫 | 「實作不在範圍內」；寫出傳入的引數與對回傳值的處理 |
| 虛擬函式、函式指標、`std::function`、樣板參數的呼叫 | 「實際執行的實作由〈來源〉決定」 |
| 執行期載入程式庫並以名稱取得符號（作業系統介面） | 「載入的實作於執行期決定」 |
| `std::any`、`void*`、`reinterpret_cast` | 「實際型別由呼叫端保證，無法由此確認」 |
| 字面值，如 `0.73`、`0x1F` | 如實寫出數值，註明業務意義未明 |
| 未提供定義的巨集、`#if` 條件 | 「展開內容或啟用條件未知」 |
| 由實作定義或未指定的行為，如引數的求值順序 | 「結果由編譯器決定」；不應寫成固定順序 |

+ 細則 :
  - 標準函式庫的行為由標準規定，不屬於黑箱，應依規定描述；結果取決於執行環境者（如檔案是否存在）除外。
  - 推測應附依據，如「依參數名稱推測」。
  - 可由程式碼確認的行為仍必須依 SM-5.1 描述，不得以標註取代。
+ 範例 :

```cpp
#include <string>

extern "C" int vendor_score(const char* applicant_id, double* out_score);

bool isEligible(const std::string& applicantId) {
    double score = 0.0;
    if (vendor_score(applicantId.c_str(), &score) != 0) return false;
    return score >= 0.73;
}
```

  - 摘要 :
    - 以申請人編號向外部評分函式取得分數，分數達 0.73 時判定為符合資格。
    - 〔副作用〕呼叫外部評分函式 `vendor_score`；〔未確認〕其實作不在範圍內，是否存取網路、檔案或改變其他狀態無法得知。
    - 失敗反應：
      - 降級處理：評分函式回傳非 0 時判定為不符合資格，與分數不足無法區分；錯誤碼未保留。
      - 重試或補償：無。
      - 向上拋出：本函式未主動拋出；〔未確認〕評分函式是否有例外逸出無法得知。
    - 隱含假設：回傳 0 時評分函式已寫入分數，否則以初始值 0.0 判定為不符合資格（依據：未另行確認分數已寫入）；申請人編號不含空字元，否則編號於該處被截斷（依據：以 C 字串傳遞）。
    - 〔未確認〕門檻 0.73 的業務意義與分數範圍無法由程式碼得知；回傳非 0 代表失敗，係依呼叫端的處理方式推測。
+ 反例 : 「呼叫供應商的信用評分服務取得信用分數，成功後判斷是否達到核貸門檻」，對服務內容、分數性質與門檻意義皆無依據。

## Governance

+ 效力 : 本指南依憲章展開；同一事項另有規約規範時，以規約為準，規約未規範的事項依本指南，再依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目（SM-2.3、SM-3.3、SM-5.1）不適用「以較細的一層為準」，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離強度為應的條目時，須說明衝突與理由，並於規約中制定規範。
+ 修訂程序 : 修訂視同設計規則變更，須重跑依本指南展開的規約與後續步驟；所依據的憲章或知識文件修訂時，須重新生成本指南。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 審查摘要時，核對下列事項：
  - 副作用已逐項標註，或寫明「副作用：無」（SM-2.3）。
  - 失敗反應的三個問題皆已回答（SM-3.3）。
  - 名稱、註解與行為的矛盾已揭露（SM-5.1）。
  - 其餘條目未經說明不偏離。
+ 版本紀錄 :
  - 1.0.0 : 初版，依五份憲章展開 SM-1.1～SM-5.4 於 C++20 的辨識對象與表述方式。

**Version**: 1.0.0 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
