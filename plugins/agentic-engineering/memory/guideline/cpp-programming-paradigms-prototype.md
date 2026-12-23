# C++ 語言範式指南（原型）

+ 依據 : 模組、元件與物件導向設計原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 軟體設計原則與程式設計範式知識

## 適用等級

### 等級與用途

+ 等級 : 原型。
+ 用途 : 用於驗證想法與一次性腳本，以最直接的寫法完成功能。
+ 語言版本 : C++20；範例只使用 C++20 的語法與標準函式庫。
+ 選用 : 同一次產出只指定一個等級，不同時指定其他等級的 C++ 語言範式指南；專案可存放多個等級。

### 不採用的條目

+ 下列憲章條目於本等級不採用：
  - SD-2.1、SD-2.2、SD-2.3、SD-2.5、SD-2.6、SD-2.10、SD-2.11
  - CW-1.1、CW-1.2、CW-1.3、CW-1.4、CW-1.5、CW-1.6
  - CW-2.1、CW-2.2、CW-2.3、CW-2.4
  - CW-3.4
  - CW-5.3
  - CW-5.5 除細則「持有鎖期間的 I/O」以外的內容
+ 理由 : 程式生命週期短，結構與可讀性的投入難以回收。
+ 界線 : 標示 `NON-NEGOTIABLE` 的條目與細則不因等級而放寬，見「範式」的 SD-2.4 與「安全底線」。

## 範式

各條目的「實踐」描述 C++20 的常見寫法，不具約束力；「要求」具約束力。

### 命令式（Imperative）

以循序陳述、分支與迴圈逐步改寫狀態，是原型等級最直接的寫法。

+ 實踐 :
  - 可變狀態 : 變數於首次使用處宣告並初始化；不再改寫的值標示 `const`，編譯期已知的值標示 `constexpr`，其餘變數即為計算過程中的狀態。
  - 控制流程 : 走訪容器採用範圍 `for`；只在分支內使用的變數以 `if (init; condition)` 限縮於該敘述。
  - 程序抽象 : 一次性腳本的步驟可全部寫在 `main`；重複出現的步驟抽成自由函式，僅供單一 `.cpp` 使用者置於匿名命名空間。
  - 記憶體 : 連續資料以 `std::vector`、`std::array` 與 `std::string` 持有，函式以 `std::span` 或 `std::string_view` 檢視資料而不取得所有權。

```cpp
#include <iostream>
#include <vector>

int main() {
    const std::vector<int> samples{3, 8, 5, 12};

    int total = 0;
    int peak = samples.front();
    for (const int sample : samples) {
        total += sample;
        if (sample > peak) {
            peak = sample;
        }
    }

    std::cout << "total=" << total << " peak=" << peak << '\n';
}
```

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）」

### 物件導向（Object-Oriented Programming, OOP）

以類別結合狀態與行為，並以虛擬函式或樣板達成多型。

+ 要求 : SD-2.4 LSP（里氏替換原則）（NON-NEGOTIABLE）
  - 以 `public` 繼承建立的子型別必須能完全替換其父型別，且不得破壞程式原有的行為語意。
  - 覆寫虛擬函式時，不得加嚴父類別的前置條件，不得放寬父類別的後置條件，亦不得拋出父類別契約未涵蓋的異常。
  - C++ 的型別系統不檢查異常契約（`noexcept` 除外），父類別的虛擬函式須以註解寫明前置條件、後置條件與可能拋出的異常型別。
  - 覆寫的函式須標示 `override`，使簽章不符時編譯失敗，而非靜默地宣告另一個函式。
  - 供多型使用的父類別須以參考或指標傳遞，不得以值傳遞；以值傳遞會發生物件切割（Object Slicing），子型別的行為隨之遺失。
  - 透過父類別指標刪除子型別物件時，父類別的解構函式必須為 `virtual`，否則為未定義行為。
  - 覆寫的函式不得改變父類別宣告的預設引數；預設引數依靜態型別決定，改變後同一物件經不同型別呼叫會得到不同行為。
  - 理由 : 呼叫端依父型別的契約撰寫；子型別違反該契約時，呼叫端會在不知情的情況下取得錯誤的行為。
+ 實踐 :
  - 封裝 : 需維持不變條件的型別採用 `class` 與 `private` 成員，於建構函式建立不變條件；只承載資料的型別採用 `struct`。
  - 繼承 : 「is-a」關係以 `public` 繼承表達；不再衍生的類別標示 `final`。
  - 多型 : 執行期才決定型別時採用虛擬函式與 `std::unique_ptr<Base>`；編譯期已知型別時採用樣板，並以 `concept` 描述所需操作；同一操作對應不同參數型別時採用函式多載。
  - 複製既有物件 : C++ 以類別定義結構，沒有原型物件；由既有物件產生新物件時採用複製建構函式，多型物件則以回傳 `std::unique_ptr<Base>` 的虛擬函式 `clone()` 替代。
  - 只有單一實作且無替換需求時，直接使用具體類別，不另建介面。

```cpp
#include <iostream>
#include <map>
#include <optional>
#include <stdexcept>
#include <string>
#include <utility>

class StorageError : public std::runtime_error {
public:
    using std::runtime_error::runtime_error;
};

class Storage {
public:
    virtual ~Storage() = default;

    // 前置條件：無，任何 key 皆可查詢。
    // 後置條件：回傳 key 對應的值；查無時回傳 std::nullopt。
    // 異常：讀取失敗時拋出 StorageError；記憶體不足時拋出 std::bad_alloc。
    virtual std::optional<std::string> load(const std::string& key) const = 0;
};

class MemoryStorage final : public Storage {
public:
    explicit MemoryStorage(std::map<std::string, std::string> values)
        : values_(std::move(values)) {}

    std::optional<std::string> load(const std::string& key) const override {
        const auto found = values_.find(key);
        if (found == values_.end()) {
            return std::nullopt;
        }
        return found->second;
    }

private:
    std::map<std::string, std::string> values_;
};

void print_title(const Storage& storage) {
    std::cout << storage.load("title").value_or("(none)") << '\n';
}

int main() {
    const MemoryStorage storage({{"title", "prototype"}});
    print_title(storage);
}
```

依據 : 軟體設計原則與程式設計範式知識「物件導向（Object-Oriented Programming, OOP）」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

### 函數式（Functional Programming, FP）

以純函數、不可變資料與高階函數描述資料轉換，C++20 以 lambda、`<algorithm>` 與 `<ranges>` 支援。

+ 實踐 :
  - 純函數 : 計算寫成只依參數求值並回傳結果的自由函式；可於編譯期求值者標示 `constexpr`。C++ 沒有檢查純函數的語言機制，是否無副作用由撰寫者維持。
  - 不可變性 : 輸入以 `const&`、`std::span<const T>` 或 `std::string_view` 傳入，結果以新值回傳。`const` 不遞迴作用於指標所指的物件，`std::shared_ptr<const T>` 可表達共享的唯讀資料。
  - 高階函數 : 以樣板參數接收可呼叫物件；需儲存於容器或成員時採用 `std::function`。部分套用採用 `std::bind_front` 或回傳 lambda 的函式，作為柯里化的替代寫法。
  - map 與 filter : 採用 `std::views::transform` 與 `std::views::filter`，以 `|` 組合；view 為惰性求值，走訪時才計算。
  - reduce : 採用 `std::accumulate`；`std::ranges::fold_left` 與 `std::ranges::to` 屬於 C++23，C++20 以 `std::accumulate` 與容器的迭代器建構函式替代。
  - 單子 : 語言沒有單子語法，以 `std::optional` 表達可能無值、以 `std::variant` 表達多種結果，並以 `if` 逐步檢查；`std::optional::and_then` 與 `std::expected` 屬於 C++23。
  - 副作用 : 檔案、網路與主控台的讀寫集中於 `main` 或呼叫端，計算函式只接收已讀入的資料。
  - 生命週期 : view 與以參考擷取的 lambda 不持有資料，使用範圍限於來源物件存活期間；需回傳或延後執行時改以值擷取。

```cpp
#include <iostream>
#include <numeric>
#include <ranges>
#include <vector>

struct Reading {
    int sensor;
    double value;
};

auto above(double limit) {
    return [limit](const Reading& reading) { return reading.value > limit; };
}

double total_above(const std::vector<Reading>& readings, double limit) {
    auto values = readings
        | std::views::filter(above(limit))
        | std::views::transform(&Reading::value);
    return std::accumulate(values.begin(), values.end(), 0.0);
}

int main() {
    const std::vector<Reading> readings{{1, 20.5}, {2, 31.0}, {3, 42.5}};
    std::cout << total_above(readings, 30.0) << '\n';
}
```

依據 : 軟體設計原則與程式設計範式知識「函數式（Functional Programming, FP）」

### 響應式（Reactive）

以資料流與訂閱描述變化的傳播。C++20 標準函式庫沒有可觀察序列、排程器與背壓的型別，下列為以標準函式庫組成的替代寫法。

+ 要求 : 以繼承介面的方式實作訂閱者時，適用 SD-2.4。
+ 實踐 :
  - 資料流與訂閱 : 以持有 `std::vector<std::function<void(const T&)>>` 的類別替代可觀察序列；`subscribe` 加入回呼，`emit` 逐一推送。錯誤與完成訊號以另外的回呼表達。
  - 運算子組合 : 推送式的 map 與 filter 以「訂閱上游、轉換後推送至下游」的回呼替代；merge 以多個上游推送至同一下游替代；debounce 以 `std::condition_variable::wait_for` 等待靜止時間替代。資料已全部到齊時，直接採用 `std::views` 管線。
  - 非同步傳播 : 以 `std::jthread` 執行消費迴圈，搭配 `std::queue`、`std::mutex` 與 `std::condition_variable_any` 替代排程器與事件迴圈；`std::stop_token` 傳達停止要求。
  - 背壓 : 以容量固定的佇列搭配 `std::counting_semaphore` 替代需求訊號，佇列已滿時生產端等待；容量數值由規約決定。
  - 協程 : C++20 提供 `co_await` 與 `co_yield` 語法，但標準函式庫未提供對應的任務或產生器型別（`std::generator` 屬於 C++23），原型採用回呼或佇列較為直接。
  - 生命週期 : 回呼以參考擷取物件時，該物件的存活期間涵蓋資料流的推送期間。
  - 單次、同步的計算以一般函式呼叫完成，不建立資料流。
  - 執行緒內的異常處理見 CW-5.2，鎖的釋放見 CW-5.4，持有鎖期間的網路 I/O 見 CW-5.5。

```cpp
#include <functional>
#include <iostream>
#include <utility>
#include <vector>

template <typename T>
class Subject {
public:
    using Handler = std::function<void(const T&)>;

    void subscribe(Handler handler) {
        handlers_.push_back(std::move(handler));
    }

    void emit(const T& value) const {
        for (const auto& handler : handlers_) {
            handler(value);
        }
    }

private:
    std::vector<Handler> handlers_;
};

int main() {
    Subject<double> celsius;
    Subject<double> fahrenheit;

    celsius.subscribe([&fahrenheit](double value) {
        fahrenheit.emit(value * 9.0 / 5.0 + 32.0);
    });
    fahrenheit.subscribe([](double value) { std::cout << value << '\n'; });

    celsius.emit(25.0);
    celsius.emit(30.0);
}
```

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

## 安全底線

本章條目於原型等級同樣適用，不得以程式為一次性用途為由略過。

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 要求 :
  - 來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式，四項缺一不可。命令列引數、環境變數與標準輸入比照辦理。
  - 輸入違反前置條件時，必須立即中止執行並回報明確錯誤，錯誤訊息須指出欄位名稱與實際值；不得改為預設值、猜測格式或僅記錄警告後繼續。
  - 未通過驗證的輸入不得進入內部狀態；驗證函式須回傳轉換後的型別（如 `int`、`enum class`），不得將原始字串傳入後續計算。
  - 只有未定義的擴充欄位可忽略；已定義的欄位違反型別、範圍或格式時一律快速失敗。
  - 長度與範圍的數值由規約決定。
+ C++ 寫法 :
  - 字串轉整數須使用 `std::from_chars`，並同時檢查 `ec` 與 `ptr` 是否到達結尾。不得使用 `std::atoi`（無法分辨錯誤）；`std::stoi` 會接受 `12abc`，未檢查已處理字元數時不得使用。
  - 以 `>>` 讀取後須檢查串流狀態；讀入無號型別時負數會被轉換為大數值，須先以有號型別讀入再檢查範圍。
  - 不得以 `assert` 驗證外部輸入；定義 `NDEBUG` 時 `assert` 會被移除。
  - 整數轉為 `enum class` 前須確認其值屬於已定義的列舉值；`static_cast` 不做檢查。
  - 以外部提供的長度或索引存取緩衝區前，須先與實際大小比較；`operator[]` 不檢查邊界，越界為未定義行為。
+ 理由 : 避免髒資料污染內部狀態；C++ 的越界與溢位屬未定義行為，錯誤未必立即顯現。

```cpp
#include <charconv>
#include <cstddef>
#include <cstdlib>
#include <format>
#include <iostream>
#include <stdexcept>
#include <string>
#include <string_view>
#include <system_error>

// 將控制字元與反斜線跳脫，使外部資料可安全寫入日誌（見 CW-5.8）。
std::string printable(std::string_view text) {
    std::string result;
    for (const char raw : text) {
        const auto code = static_cast<unsigned char>(raw);
        if (code < 0x20 || code == 0x7f || raw == '\\') {
            result += std::format("\\x{:02x}", static_cast<unsigned int>(code));
        } else {
            result += raw;
        }
    }
    return result;
}

// 以下數值為示意，實際數值由規約決定。
constexpr std::size_t kMaxTimeoutLength = 5;
constexpr int kMinTimeoutMs = 1;
constexpr int kMaxTimeoutMs = 60000;

int parse_timeout_ms(std::string_view text) {
    if (text.empty() || text.size() > kMaxTimeoutLength) {
        throw std::invalid_argument(
            std::format("timeout_ms 長度不符：'{}'", printable(text)));
    }

    int value = 0;
    const char* const end = text.data() + text.size();
    const auto [parsed_end, error] = std::from_chars(text.data(), end, value);
    if (error != std::errc{} || parsed_end != end) {
        throw std::invalid_argument(
            std::format("timeout_ms 不是整數：'{}'", printable(text)));
    }
    if (value < kMinTimeoutMs || value > kMaxTimeoutMs) {
        throw std::invalid_argument(
            std::format("timeout_ms 超出範圍：{}", value));
    }
    return value;
}

int main(int argc, char* argv[]) {
    if (argc != 2) {
        std::cerr << "需提供一個引數：timeout_ms\n";
        return EXIT_FAILURE;
    }
    try {
        const int timeout_ms = parse_timeout_ms(argv[1]);
        std::cout << "timeout_ms=" << timeout_ms << '\n';
    } catch (const std::invalid_argument& error) {
        std::cerr << "解析命令列引數失敗：" << error.what() << '\n';
        return EXIT_FAILURE;
    }
}
```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 要求 :
  - 絕不撰寫空的 `catch` 區塊，包含 `catch (...) {}` 與 `catch (const std::exception&) {}`。
  - 捕捉異常後，至少須記錄完整上下文日誌（異常內容、操作名稱與相關識別碼），或轉換為具備業務語意的領域異常向上傳遞。
  - 捕捉後直接回傳 `nullptr`、`std::nullopt` 或預設值，既無日誌也未向上傳遞者，屬吞沒異常。
+ C++ 寫法 :
  - 異常須以 `const&` 捕捉；以值捕捉會切割衍生型別的內容。
  - 原樣向上傳遞時須使用 `throw;`，不得使用 `throw error;`，後者會依靜態型別重新複製。
  - 轉換為領域異常時須使用 `std::throw_with_nested` 保留原始異常，記錄時以 `std::rethrow_if_nested` 展開。
  - `catch (...)` 只能用於記錄後結束程式，或記錄、清理後以 `throw;` 繼續傳遞。
  - 異常離開 `std::jthread` 或 `std::thread` 的執行函式時會呼叫 `std::terminate`；須在該函式內捕捉並記錄，或以 `std::exception_ptr` 傳回啟動端後重新拋出。
  - 使用 `std::async` 時須對回傳的 `std::future` 呼叫 `get()`；未呼叫時，工作中的異常隨 `std::future` 解構而消失。
  - 以錯誤碼回報失敗的函式（如帶 `std::error_code` 參數的 `std::filesystem` 函式）不拋出異常，呼叫後須檢查錯誤碼，並比照異常記錄或向上傳遞。
+ 理由 : 異常被吞沒後，錯誤狀況不再可見，程式在錯誤狀態下繼續執行。

```cpp
#include <cstddef>
#include <cstdint>
#include <cstdlib>
#include <exception>
#include <filesystem>
#include <iostream>
#include <stdexcept>
#include <string>

class DatasetError : public std::runtime_error {
public:
    using std::runtime_error::runtime_error;
};

std::uintmax_t dataset_size(const std::filesystem::path& path) {
    try {
        return std::filesystem::file_size(path);
    } catch (const std::filesystem::filesystem_error&) {
        std::throw_with_nested(DatasetError("資料集無法讀取：" + path.string()));
    }
}

void log_error(const std::exception& error, std::size_t depth = 0) {
    std::cerr << std::string(depth * 2, ' ') << error.what() << '\n';
    try {
        std::rethrow_if_nested(error);
    } catch (const std::exception& nested) {
        log_error(nested, depth + 1);
    }
}

int main() {
    try {
        std::cout << dataset_size("samples.csv") << '\n';
    } catch (const std::exception& error) {
        std::cerr << "計算資料集大小失敗\n";
        log_error(error);
        return EXIT_FAILURE;
    }
}
```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 要求 :
  - 檔案控制代碼、資料庫連線、網路 Socket 與互斥鎖等非記憶體資源，必須以 RAII 物件管理，由解構函式釋放。
  - 資源釋放必須在發生異常時仍獲得保證；不得只在函式結尾手動呼叫 `close()`、`fclose()` 或 `unlock()`。
+ C++ 寫法 :
  - 檔案使用 `std::ifstream` 或 `std::ofstream`。
  - 互斥鎖使用 `std::scoped_lock`；需搭配條件變數或提前解鎖時使用 `std::unique_lock`。不得直接呼叫 `std::mutex::lock()` 與 `unlock()`。鎖物件須具名，`std::scoped_lock{mutex};` 建立的暫時物件會立即釋放。
  - 執行緒使用 `std::jthread`，解構時自動要求停止並等待結束；`std::thread` 未 `join` 即解構會呼叫 `std::terminate`。
  - C API 傳回的控制代碼須於取得的同一敘述交給 RAII 物件；指標型別使用帶自訂刪除器的 `std::unique_ptr`，非指標型別撰寫解構時釋放且禁止複製的小型類別。
  - 解構函式不得讓異常離開；`std::ofstream` 解構時的寫入失敗不會回報，因此寫檔完成後須明確呼叫 `close()` 並檢查串流狀態，釋放的保證仍由解構函式提供。
  - `std::exit`、`std::abort` 與 `std::_Exit` 不會解構區域物件；持有上述資源時，須以拋出異常或自 `main` 回傳的方式結束程式。
  - 未捕捉的異常是否展開堆疊由實作決定，`main` 須捕捉異常，使區域物件的解構函式確實執行；捕捉後的處理見 CW-5.2。
+ 理由 : 若釋放動作只存在於正常執行路徑，異常發生時釋放即被跳過，資源持續被佔用。

```cpp
#include <cstdio>
#include <cstdlib>
#include <exception>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <memory>
#include <stdexcept>
#include <vector>

void write_values(const std::filesystem::path& path, const std::vector<int>& values) {
    std::ofstream file(path);
    if (!file) {
        throw std::runtime_error("無法開啟輸出檔：" + path.string());
    }
    for (const int value : values) {
        file << value << '\n';
    }
    file.close();
    if (!file) {
        throw std::runtime_error("寫入輸出檔失敗：" + path.string());
    }
}

// C API 的控制代碼以自訂刪除器交由 std::unique_ptr 釋放。
struct FileCloser {
    void operator()(std::FILE* file) const noexcept { std::fclose(file); }
};
using FileHandle = std::unique_ptr<std::FILE, FileCloser>;

FileHandle make_temporary_file() {
    FileHandle file(std::tmpfile());
    if (!file) {
        throw std::runtime_error("無法建立暫存檔");
    }
    return file;
}

int main() {
    try {
        const FileHandle scratch = make_temporary_file();
        write_values("values.txt", {1, 2, 3});
    } catch (const std::exception& error) {
        std::cerr << "輸出數值失敗：" << error.what() << '\n';
        return EXIT_FAILURE;
    }
}
```

### CW-5.5 持有鎖期間的 I/O（NON-NEGOTIABLE）

+ 要求 :
  - 絕不在持有鎖的期間執行外部網路 I/O，不論預期耗時長短。
  - 須在鎖外完成外部網路呼叫，取得結果後才進入臨界區更新共享狀態。
+ C++ 寫法 :
  - `std::scoped_lock`、`std::unique_lock`、`std::shared_lock` 與 `std::lock_guard` 的存活範圍內，不得呼叫傳送、接收、連線或名稱解析的函式。
  - 等待網路結果等同執行網路 I/O；持有鎖時不得對執行網路呼叫的工作呼叫 `std::future::get()`、`wait()` 或 `join()`，亦不得跨越等待網路結果的 `co_await` 持有鎖。
  - 請求內容取自共享狀態時，須先在鎖內複製所需資料，離開鎖的區塊後再發出請求。
  - 持有鎖時不得呼叫內容未知的回呼，回呼可能執行網路 I/O；須先複製回呼，於鎖外執行。
+ 理由 : 避免其他等待同一把鎖的執行緒因外部回應時間而停滯。

```cpp
#include <cmath>
#include <concepts>
#include <iostream>
#include <mutex>
#include <stdexcept>
#include <string>
#include <type_traits>

class RateCache {
public:
    // fetch 代表外部網路呼叫，回傳最新匯率。
    template <typename Fetch>
        requires std::invocable<Fetch&> &&
                 std::same_as<std::invoke_result_t<Fetch&>, double>
    void refresh(Fetch fetch) {
        const double latest = fetch();  // 鎖外執行網路 I/O
        if (!std::isfinite(latest) || latest <= 0.0) {
            throw std::runtime_error("rate 超出範圍：" + std::to_string(latest));
        }

        const std::scoped_lock lock(mutex_);
        rate_ = latest;
    }

    double rate() const {
        const std::scoped_lock lock(mutex_);
        return rate_;
    }

private:
    mutable std::mutex mutex_;
    double rate_ = 1.0;
};

int main() {
    RateCache cache;
    cache.refresh([] { return 31.5; });  // 以固定值替代網路呼叫
    std::cout << cache.rate() << '\n';
}
```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 要求 :
  - 進行任何結構重構前，必須先確保具備自動化單元測試保護網；目標程式碼缺少測試時，須先補齊測試再重構。
  - 重構必須以小步提交進行，每次提交前須重新編譯並執行測試。
  - 重構指不改變外部可觀察行為的內部結構改善；改變行為的變更不屬於重構，不得與重構放在同一次提交。
+ C++ 寫法 :
  - 標準函式庫沒有測試框架；`constexpr` 函式的測試可寫為 `static_assert`，於每次編譯時驗證。
  - 執行期行為的測試可寫為獨立的測試執行檔，失敗時回傳非零結束碼。以 `assert` 撰寫時，須確保測試建置未定義 `NDEBUG`，否則檢查會被移除而測試恆為通過。
  - 外部可觀察行為包含回傳值、輸出內容與拋出的異常型別，測試須涵蓋重構所觸及的部分。
  - 尚無測試的原型可直接改寫功能；只有要改善結構時，才受本條的測試前提約束。
+ 理由 : 自動化單元測試是驗證重構未改變行為的依據，小步提交使每一步的驗證範圍可控。

```cpp
#include <iostream>

constexpr int percent(int part, int whole) {
    return whole == 0 ? 0 : part * 100 / whole;
}

// 重構 percent 之前先具備的測試；行為改變時編譯失敗。
static_assert(percent(1, 4) == 25);
static_assert(percent(1, 3) == 33);
static_assert(percent(0, 5) == 0);
static_assert(percent(5, 0) == 0);

int main() {
    std::cout << percent(3, 4) << '\n';
}
```

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

+ 要求 :
  - 撰寫程式時必須落實安全編碼，包含輸出編碼與注入防禦。
  - 輸出編碼 : 資料輸出至其他直譯情境（如 HTML、JSON、終端機、日誌）前，須依該情境編碼。
  - 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
  - 已通過 CW-5.1 驗證的資料，用於查詢、指令或輸出時仍受本條約束。
+ C++ 寫法 :
  - 不得將外部資料組入 `std::system` 的字串；`std::system` 交由命令直譯器執行，且沒有分離引數的形式。檔案操作須改用 `std::filesystem`；必須啟動外部程式時，須使用作業系統提供的引數陣列介面，不經命令直譯器。
  - 不得以 `+`、`std::format` 或串流將外部資料拼入 SQL 敘述；標準函式庫沒有資料庫介面，須使用所選驅動程式的參數繫結。
  - 外部資料不得作為格式字串；須寫為 `std::printf("%s", text.c_str())` 或 `std::format("{}", text)`，不得將外部資料傳入 `std::vformat` 或 `printf` 系列的格式參數。
  - 外部資料不得直接作為 `std::regex` 的樣式；須比對固定文字時使用 `std::string_view::find`。
  - `std::quoted` 只處理引號與跳脫字元，不得作為 SQL、命令列或 HTML 的編碼方式。
  - 不得以 `reinterpret_cast` 或 `std::memcpy` 將外部位元組直接還原為含指標、虛擬函式或非平凡複製型別的物件；須逐欄讀取，並依 CW-5.1 驗證。
  - 寫入日誌的外部資料須跳脫換行與控制字元，寫法見 CW-5.1 範例的 `printable`。
+ 理由 : 未編碼的輸出與未隔離的外部資料會被當成程式碼或指令執行，造成注入與跨站腳本等漏洞。

```cpp
#include <iostream>
#include <string>
#include <string_view>

// 適用於 HTML 元素內容與以引號包住的屬性值。
std::string escape_html(std::string_view text) {
    std::string result;
    result.reserve(text.size());
    for (const char symbol : text) {
        switch (symbol) {
            case '&': result += "&amp;"; break;
            case '<': result += "&lt;"; break;
            case '>': result += "&gt;"; break;
            case '"': result += "&quot;"; break;
            case '\'': result += "&#39;"; break;
            default: result += symbol; break;
        }
    }
    return result;
}

int main() {
    const std::string comment = "<script>alert('x')</script>";
    std::cout << "<p>" << escape_html(comment) << "</p>\n";
}
```

## Governance

+ 效力 : 本指南由憲章展開；同一事項另有規約規範時，以規約為準；規約與本指南皆未規範的事項，依憲章。「不採用的條目」所列條目於本等級不適用此項回溯。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目不適用「以較細的一層為準」，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 本指南不採用的憲章條目，於規約設計時說明衝突與理由，並於規約中制定規範。
+ 實踐 : 標為「實踐」的內容為 C++20 的寫法描述，不作為合規審查的依據；須成為要求時，先補入憲章再重新生成本指南。
+ 修訂 : 修訂本指南須記錄變更內容與理由，並經開發人員確認；所依據的憲章或知識文件修訂時，須重新生成本指南，並重跑依本指南展開的規約與其後的程式撰寫。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更，包含變更等級或移除條目。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其展開未放寬本指南的要求；撰寫與審查程式時，逐條核對 SD-2.4 與「安全底線」各條目。
+ 版本紀錄 :
  - 1.0.0 : 初版。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。

**Version**: 1.0.1 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
