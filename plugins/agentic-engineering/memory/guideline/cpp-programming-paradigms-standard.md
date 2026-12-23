# C++ 語言範式指南（標準）

+ 依據 : 模組、元件與物件導向設計原理憲章, 函式、控制流與局部結構原理憲章, 整潔程式碼與可讀性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 軟體設計原則與程式設計範式知識

## 適用等級

### 等級與用途

+ 等級 : 標準。
+ 用途 : 一般工具與內部服務，要求行為穩定且易於局部理解與修改。
+ 語言版本 : C++20；範例只使用 C++20 的語法與標準函式庫，`std::expected`、`std::optional::and_then`、`std::ranges::to`、`std::generator` 等 C++23 構件不在範圍內。
+ 選用 : 同一次產出只指定一個等級，不同時指定其他等級的 C++ 語言範式指南；專案可存放多個等級。

### 不採用的條目

下列條目強度皆為應，本等級不採用；理由為規模與變動頻率尚不足以回收抽象與解耦的成本。

| 編號 | 條目 |
| --- | --- |
| SD-2.1 | 高內聚、低耦合 |
| SD-2.2 | SRP（單一職責原則） |
| SD-2.3 | OCP（開放封閉原則） |
| SD-2.5 | ISP（介面隔離原則） |
| SD-2.6 | DIP（依賴反轉原則） |
| SD-2.10 | 組合優於繼承 |
| SD-2.11 | 最小知識原則／迪米特法則 |
| CW-3.4 | 模式選用準則 |

## 範式

條目分為兩種：列有「要求」者依憲章強度遵循；只列「實踐」者描述 C++20 的慣用寫法，不構成要求。同一項要求只寫於最先出現的條目，其後以「適用條目」列出編號。

### 命令式

#### 可變狀態：最小化狀態與變數生命週期（CW-2.3）

+ 強度 : 應
+ 要求 :
  - 區域變數、參考參數與指標指向的對象應預設宣告為 `const`；編譯期可決定的值應宣告為 `constexpr`。僅在確實需要變更時才使用非 `const` 變數。
  - 不修改物件狀態的成員函式應標示 `const`。
  - 變數應宣告在最接近首次使用的位置並同時初始化；只供單一判斷使用的變數，優先以 `if`、`switch` 的初始化敘述限縮作用域。
  - 可變變數的作用域應限縮至需要變更的區塊。
  - 修改資料結構或值物件時，應回傳新實例，不應直接修改既有實例。
+ 適用邊界 :
  - 需要移動（`std::move`）的物件屬於確實需要變更的情形；`const` 區域物件於 `return` 時無法隱式移動，未發生複製省略即退化為複製。
  - 不以 `const` 資料成員表達不可變，因其會停用指派並使移動退化為複製；改以 `private` 成員搭配 `const` 成員函式，或於使用端宣告 `const` 物件。
+ 理由 : 降低意外修改的風險。
+ 範例 :
  ```cpp
  struct Address {
      std::string city;
      std::string street;
  };

  [[nodiscard]] Address withCity(const Address& address, std::string city) {
      return Address{.city = std::move(city), .street = address.street};
  }

  [[nodiscard]] std::int64_t sumPaidCents(std::span<const Order> orders) {
      std::int64_t totalCents = 0;  // 累加值確實需要變更，作用域限於本函式
      for (const Order& order : orders) {
          if (order.isPaid) {
              totalCents += order.amountCents;
          }
      }
      return totalCents;
  }
  ```
+ 反例 :
  ```cpp
  std::int64_t totalCents;     // 未初始化，且宣告遠離首次使用位置
  // ……數十行無關邏輯……
  address.city = newCity;      // 直接修改既有實例
  ```

依據 : 軟體設計原則與程式設計範式知識「命令式」 × 函式、控制流與局部結構原理憲章「CW-2.3 最小化狀態與變數生命週期」

#### 控制流程：消除魔術數字與字串（CW-2.4）

+ 強度 : 應
+ 要求 :
  - 具備業務含義的常數與閾值應定義為具名的 `constexpr` 常數；置於標頭檔時應宣告為 `inline constexpr`。不應以 `#define` 定義常數。
  - 狀態碼與有限選項應定義為 `enum class`，條件分支以列舉值比較，不應以整數或字串字面值比較。
  - 同一業務值於多處使用時，應引用同一具名常數或列舉。
+ 適用邊界 : 不具業務含義的字面值（如迴圈起始的 `0`）不在約束範圍。
+ 理由 : 確保單一修改點與語意清晰；`enum class` 不隱式轉換為整數，型別不符的比較於編譯期即被拒絕。
+ 實踐 :
  - 對 `enum class` 的 `switch` 省略 `default`，編譯器可在新增列舉值而漏寫分支時提出警告；`switch` 之後處理列舉範圍外的值。
  - 走訪容器使用範圍 `for`，只有需要索引時才使用計數迴圈。
+ 範例 :
  ```cpp
  inline constexpr int maxLoginAttempts = 5;

  enum class OrderStatus { pending, shipped };

  [[nodiscard]] constexpr bool isLockRequired(int failedAttempts) {
      return failedAttempts >= maxLoginAttempts;
  }

  [[nodiscard]] std::string_view describeStatus(OrderStatus status) {
      switch (status) {
          case OrderStatus::pending: return "待出貨";
          case OrderStatus::shipped: return "已出貨";
      }
      throw std::logic_error("未定義的訂單狀態");
  }
  ```
+ 反例 :
  ```cpp
  if (failedAttempts >= 5) { lockAccount(); }            // 閾值未具名
  if (order.status == "SHIPPED") { notifyShipment(); }   // 狀態碼為字串字面值
  ```

依據 : 軟體設計原則與程式設計範式知識「命令式」 × 函式、控制流與局部結構原理憲章「CW-2.4 消除魔術數字與字串」

#### 程序抽象：短小且單一職責的函式（CW-2.1）

+ 強度 : 應
+ 要求 :
  - 每個函式應只完成一件事。
  - 函式的結果應以回傳值傳出；多個結果以具名 `struct` 回傳，避免以非 `const` 參考作為輸出參數。
+ 適用邊界 : 串接流程的函式將各步驟委派給單一職責的函式、本身不實作步驟細節時，視為完成一件事。
+ 理由 : 閱讀者僅需檢視該函式本身即可掌握其行為。
+ 實踐 : 只在單一翻譯單元使用的輔助函式置於匿名命名空間，使其影響範圍限於該檔案；回傳值不可忽略者標示 `[[nodiscard]]`。
+ 範例 :
  ```cpp
  void validateInvoice(const Invoice& invoice);
  [[nodiscard]] Money calculateTotal(std::span<const InvoiceLine> lines);
  void saveTotal(const InvoiceId& invoiceId, const Money& total);

  void processInvoice(const Invoice& invoice) {
      validateInvoice(invoice);
      const Money total = calculateTotal(invoice.lines);
      saveTotal(invoice.id, total);
  }
  ```
+ 反例 : `processInvoice` 內同時實作欄位檢查、金額累加與檔案寫入的細節。

依據 : 軟體設計原則與程式設計範式知識「命令式」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」

##### 參數數量（CW-2.1）（可選手法）

+ 強度 : 建議
+ 要求 : 函式的參數數量盡量控制在 0～3 個以內。
+ 實踐 : 指標加長度的成對參數以 `std::span` 或 `std::string_view` 合併為一個參數。
+ 理由 : 參數愈少，呼叫端與閱讀者須同時掌握的輸入愈少。

##### 參數物件（CW-2.1）

+ 強度 : 應
+ 要求 : 參數過多時，應封裝為聚合 `struct` 的參數物件，以 `const` 參考或傳值方式單一傳入；呼叫端優先以指定初始化（designated initializers）逐欄具名。
+ 適用邊界 :
  - 「參數過多」的具體門檻由規約決定。
  - 指定初始化的欄位順序須與宣告順序一致，否則無法編譯。
+ 理由 : C++ 沒有具名引數，指定初始化使呼叫端不需依賴參數位置辨識各引數的意義。
+ 範例 :
  ```cpp
  struct CreateOrderParams {
      std::string customerId;
      std::vector<OrderItem> items;
      Address shippingAddress;
      std::optional<std::string> couponCode = std::nullopt;
  };

  [[nodiscard]] Order createOrder(const CreateOrderParams& params);

  const Order order = createOrder({
      .customerId = customerId,
      .items = items,
      .shippingAddress = shippingAddress,
  });
  ```
+ 反例 : `createOrder(customerId, items, shippingAddress, billingAddress, couponCode, note)`，相同型別的相鄰引數對調後仍可編譯。

##### 布林旗標參數（CW-2.1）

+ 強度 : 應
+ 要求 : 避免以 `bool` 參數切換函式的執行路徑，包含帶有預設值的 `bool` 參數；應拆分為兩個語意明確的函式。
+ 適用邊界 : 針對以布林引數切換執行路徑的情形；作為資料儲存的布林值不在此限。
+ 理由 : 布林旗標使單一函式完成兩件事；指標與整數可隱式轉換為 `bool`，傳錯引數時編譯器未必提示。
+ 範例 :
  ```cpp
  [[nodiscard]] std::string renderForPrint(const Report& report);
  [[nodiscard]] std::string renderForScreen(const Report& report);
  ```
+ 反例 : `std::string render(const Report& report, bool isPrint = false);`

#### 執行模型：記憶體配置與循序存取

+ 實踐 :
  - 循序走訪的資料以 `std::vector` 或 `std::array` 連續存放，符合循序指令與快取的運作方式；其他容器用於有查找或穩定位址需求的情境。
  - 元素數量已知時先呼叫 `reserve`，減少重新配置；重新配置會使既有的指標、參考與迭代器失效。
  - 物件優先採自動儲存期或由容器持有，生命週期隨作用域結束，不直接撰寫 `new` 與 `delete`。
+ 範例 :
  ```cpp
  [[nodiscard]] std::vector<double> scaleSamples(std::span<const double> samples, double factor) {
      std::vector<double> scaledSamples;
      scaledSamples.reserve(samples.size());
      for (const double sample : samples) {
          scaledSamples.push_back(sample * factor);
      }
      return scaledSamples;
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「命令式」

### 物件導向

#### 封裝

+ 實踐 :
  - 具有不變條件的型別以 `class` 宣告，資料成員為 `private`，不變條件由建構子建立、由成員函式維持；沒有不變條件的資料集合以 `struct` 宣告。
  - 單一引數的建構子標示 `explicit`，避免隱式轉換繞過呼叫端的意圖。
  - 成員函式不回傳內部資料的非 `const` 參考或指標，外部無法繞過介面修改狀態。
+ 範例 :
  ```cpp
  class Percentage {
  public:
      explicit Percentage(int value) : value_(value) {
          const bool isInRange = value >= minValue && value <= maxValue;
          if (!isInRange) {
              throw std::invalid_argument(std::format("百分比超出範圍: {}", value));
          }
      }

      [[nodiscard]] int value() const noexcept { return value_; }

  private:
      static constexpr int minValue = 0;
      static constexpr int maxValue = 100;
      int value_;
  };
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向」

#### 繼承：里氏替換原則（SD-2.4）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 以 `public` 繼承建立的子型別必須能夠完全替換其父型別，且不得破壞程式原有的行為語意。
  - 子類別不得加嚴父類別的前置條件、不得放寬父類別的後置條件，亦不得拋出父類別契約未涵蓋的異常。
  - 覆寫虛擬函式必須標示 `override`（或 `final`）；不得以同名函式遮蔽父類別的非虛擬函式，否則行為會隨參考的靜態型別而不同。
  - 覆寫函式不得更改父類別宣告的預設引數；預設引數依靜態型別決定，函式本體依動態型別決定。
  - 供多型使用的基底類別，其解構子必須為 `public virtual` 或 `protected` 非虛擬。
  - 多型物件必須以參考或指標傳遞，不得以基底型別傳值，以免物件切割（slicing）遺失子型別的行為。
+ 理由 : 呼叫端依父型別的契約撰寫；子型別違反該契約時，呼叫端會在不知情的情況下取得錯誤的行為。
+ 實踐 :
  - 契約中無法由型別表達的前置條件、後置條件與可能拋出的異常，以註解寫於基底類別的虛擬函式宣告處。
  - 契約承諾不拋出異常的虛擬函式標示 `noexcept`，覆寫函式未標示時無法編譯。
+ 範例 :
  ```cpp
  class DocumentStore {
  public:
      DocumentStore() = default;
      DocumentStore(const DocumentStore&) = delete;
      DocumentStore& operator=(const DocumentStore&) = delete;
      virtual ~DocumentStore() = default;

      // 契約：接受任意識別碼；查無文件時回傳 std::nullopt，儲存體無法存取時拋出 StorageError
      [[nodiscard]] virtual std::optional<std::string> find(std::string_view documentId) const = 0;
  };

  class InMemoryDocumentStore final : public DocumentStore {
  public:
      using Documents = std::map<std::string, std::string, std::less<>>;

      explicit InMemoryDocumentStore(Documents documents) : documents_(std::move(documents)) {}

      [[nodiscard]] std::optional<std::string> find(std::string_view documentId) const override {
          const auto entry = documents_.find(documentId);
          if (entry == documents_.end()) {
              return std::nullopt;
          }
          return entry->second;
      }

  private:
      Documents documents_;
  };
  ```
+ 反例 :
  ```cpp
  std::optional<std::string> find(std::string_view documentId) const override {
      if (documentId.empty()) {
          throw std::invalid_argument("識別碼不可為空");  // 加嚴前置條件，且異常不在契約內
      }
      // ……
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

#### 多型

+ 適用條目 : SD-2.4（NON-NEGOTIABLE）
+ 實踐 :
  - 子型別多型（虛擬函式）用於具體型別於執行期才決定的情境。
  - 參數多型（樣板）用於型別於編譯期已知的情境，以 `concept` 寫明型別需具備的操作，使不符合的型別在呼叫處即產生診斷。
  - 特設多型（函式多載）用於同一操作對不同型別有不同實作的情境，各多載維持相同語意。
  - 具體型別的集合固定時，`std::variant` 搭配 `std::visit` 可取代繼承階層。
+ 範例 :
  ```cpp
  struct Circle {
      double radius;
  };
  struct Rectangle {
      double width;
      double height;
  };

  [[nodiscard]] double calculateArea(const Circle& circle) {
      return std::numbers::pi * circle.radius * circle.radius;
  }
  [[nodiscard]] double calculateArea(const Rectangle& rectangle) {
      return rectangle.width * rectangle.height;
  }

  template <typename Candidate>
  concept AreaMeasurable = requires(const Candidate& candidate) {
      { calculateArea(candidate) } -> std::convertible_to<double>;
  };

  template <AreaMeasurable Shape>
  [[nodiscard]] double calculatePaintCost(const Shape& shape, double costPerUnit) {
      return calculateArea(shape) * costPerUnit;
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

#### 類別與原型

+ 實踐 :
  - C++ 以類別定義結構再建立實例；不需自訂資源管理的類別不宣告任何特殊成員函式（Rule of Zero），需自訂其一時一併定義或刪除其餘的複製、移動與解構函式（Rule of Five）。
  - C++ 沒有以原型為基礎的物件建立機制；由既有物件複製產生新物件的替代寫法為虛擬 `clone()` 函式，以 `std::unique_ptr` 傳回所有權。
+ 範例 :
  ```cpp
  class Widget {
  public:
      virtual ~Widget() = default;
      Widget& operator=(const Widget&) = delete;
      [[nodiscard]] virtual std::unique_ptr<Widget> clone() const = 0;

  protected:
      Widget() = default;
      Widget(const Widget&) = default;
  };

  class Button final : public Widget {
  public:
      explicit Button(std::string label) : label_(std::move(label)) {}

      [[nodiscard]] std::unique_ptr<Widget> clone() const override {
          return std::make_unique<Button>(*this);
      }

  private:
      std::string label_;
  };
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向」

### 函數式

#### 純函數：副作用隔離與純函式優先（CW-2.2）

+ 強度 : 應
+ 要求 :
  - 核心業務計算應寫成純函式：相同輸入永遠產生相同輸出，且不修改外部狀態。以傳值、`const` 參考、`std::span<const ...>` 或 `std::string_view` 接收輸入，以回傳值傳出結果。
  - 核心業務計算不應讀寫全域變數、可變的 `static` 區域變數與 `mutable` 成員，亦不應呼叫 `std::chrono::system_clock::now()`、`std::random_device`、`std::getenv` 或串流 I/O。
  - 資料庫讀寫、網路請求、系統時間讀取與檔案 I/O 應集中推移至程式邊界。
+ 適用邊界 :
  - 位於程式邊界的外殼層負責執行副作用，不要求寫成純函式。
  - 核心業務計算需要系統時間、資料庫或檔案內容時，優先由程式邊界取得後以參數傳入。
+ 理由 : 純函式的結果僅取決於輸入，閱讀與驗證時不需追蹤外部狀態。
+ 實踐 : C++ 沒有標示純函式的關鍵字；可於編譯期求值的計算標示 `constexpr` 後，以 `static_assert` 驗證時編譯器會拒絕其中的 I/O 與時間讀取。
+ 範例 :
  ```cpp
  inline constexpr std::int64_t percentBase = 100;

  struct DiscountRate {
      std::int64_t percent;
      std::chrono::sys_days validUntil;
  };

  // 核心：純函式
  [[nodiscard]] constexpr std::int64_t calculateDiscountCents(
      std::int64_t totalCents, const DiscountRate& rate, std::chrono::sys_days today) {
      if (today > rate.validUntil) {
          return 0;
      }
      return totalCents * rate.percent / percentBase;
  }

  // 邊界：集中執行副作用
  void printDiscount(std::int64_t totalCents, const DiscountRate& rate) {
      const auto today = std::chrono::floor<std::chrono::days>(std::chrono::system_clock::now());
      const std::int64_t discountCents = calculateDiscountCents(totalCents, rate, today);
      std::cout << std::format("折扣金額（分）: {}\n", discountCents);
  }
  ```
+ 反例 :
  ```cpp
  std::int64_t calculateDiscountCents(Order& order) {
      const auto now = std::chrono::system_clock::now();  // 核心計算內讀取系統時間
      order.discountCents = computeAmount(order, now);    // 修改外部狀態
      return order.discountCents;
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

#### 不可變性

+ 適用條目 : CW-2.3
+ 實踐 :
  - 多個持有者共用同一份不可變資料時，以 `std::shared_ptr<const Snapshot>` 傳遞，共用而不複製內容。
  - `const` 只約束經由該名稱的存取；`std::string_view` 與 `std::span` 不持有資料，來源被修改或銷毀後即失效，儲存於物件中時改存 `std::string` 或 `std::vector`。
+ 範例 :
  ```cpp
  struct Snapshot {
      std::vector<std::string> activeUserIds;
  };

  [[nodiscard]] std::shared_ptr<const Snapshot> createSnapshot(std::vector<std::string> activeUserIds) {
      return std::make_shared<const Snapshot>(Snapshot{.activeUserIds = std::move(activeUserIds)});
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式」 × 函式、控制流與局部結構原理憲章「CW-2.3 最小化狀態與變數生命週期」

#### 高階函數

+ 實踐 :
  - map 與 filter 以 `std::views::transform` 與 `std::views::filter` 表達，reduce 以 `std::accumulate` 或 `std::reduce` 表達；視圖為惰性求值，且不持有來源資料。
  - 只於呼叫期間使用的函式參數以樣板搭配 `std::invocable`、`std::predicate` 等 concept 接收；需要儲存的函式以 `std::function` 持有。
  - 部分套用以 `std::bind_front` 或回傳 lambda 的函式表達，作為柯里化的替代寫法。
  - 生命週期超出目前作用域的 lambda 以傳值方式捕捉，避免懸置參考。
+ 範例 :
  ```cpp
  struct Invoice {
      std::string id;
      std::chrono::sys_days dueDate;
  };

  [[nodiscard]] std::vector<std::string> collectOverdueIds(
      std::span<const Invoice> invoices, std::chrono::sys_days today) {
      const auto isOverdue = [today](const Invoice& invoice) { return invoice.dueDate < today; };
      // filter_view 的 begin() 會快取位置，故視圖不宣告為 const
      auto overdueIds = invoices
          | std::views::filter(isOverdue)
          | std::views::transform(&Invoice::id);
      return std::vector<std::string>(overdueIds.begin(), overdueIds.end());
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式」

#### 無副作用

+ 適用條目 : CW-2.2
+ 實踐 :
  - 可能沒有結果或可能失敗的計算，以 `std::optional` 或 `std::variant` 於回傳型別顯式表達。
  - C++20 的 `std::optional` 沒有 `and_then`、`transform` 等單子操作；替代寫法為逐步檢查並提早回傳。
+ 範例 :
  ```cpp
  using ManagerIds = std::map<std::string, std::string, std::less<>>;

  [[nodiscard]] std::optional<std::string> findManagerId(
      const ManagerIds& managerIds, std::string_view employeeId) {
      const auto entry = managerIds.find(employeeId);
      if (entry == managerIds.end()) {
          return std::nullopt;
      }
      return entry->second;
  }

  [[nodiscard]] std::optional<std::string> findSecondLevelManagerId(
      const ManagerIds& managerIds, std::string_view employeeId) {
      const std::optional<std::string> managerId = findManagerId(managerIds, employeeId);
      if (!managerId) {
          return std::nullopt;
      }
      return findManagerId(managerIds, *managerId);
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

### 響應式

C++20 標準函式庫沒有可觀察序列、運算子與排程器；以下為以標準函式庫構件組成的替代寫法。

#### 資料流

+ 實踐 :
  - 以三個回呼（新元素、錯誤、完成）組成觀察者，以「接受觀察者的函式」表達可觀察序列。
  - 每次訂閱各自從頭發送元素者為冷流；多個訂閱者共用同一來源者為熱流，寫法見「訂閱與推送」。
+ 範例 :
  ```cpp
  template <typename Element>
  struct Observer {
      std::function<void(const Element&)> onNext;
      std::function<void(std::exception_ptr)> onError;
      std::function<void()> onCompleted;
  };

  template <typename Element>
  using Observable = std::function<void(const Observer<Element>&)>;

  [[nodiscard]] Observable<int> createReadingStream(std::vector<int> readings) {
      return [readings = std::move(readings)](const Observer<int>& observer) {
          for (const int reading : readings) {
              observer.onNext(reading);
          }
          observer.onCompleted();
      };
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「響應式」

#### 訂閱與推送

+ 實踐 :
  - 訂閱以物件表示，訂閱者持有該物件期間才收到推送，物件銷毀即取消訂閱。
  - 事件來源以 `std::weak_ptr` 參照觀察者，不延長訂閱者的生命週期。
  - 下列範例限於單一執行緒使用；跨執行緒的推送經由「非同步事件傳播」的事件迴圈轉送。
+ 範例 :
  ```cpp
  template <typename Element>
  class EventSource {
  public:
      using Subscription = std::shared_ptr<const Observer<Element>>;

      [[nodiscard]] Subscription subscribe(Observer<Element> observer) {
          auto subscription = std::make_shared<const Observer<Element>>(std::move(observer));
          observers_.push_back(subscription);
          return subscription;
      }

      void publish(const Element& element) {
          std::erase_if(observers_, [](const auto& observer) { return observer.expired(); });
          const auto currentObservers = observers_;  // 回呼可能新增訂閱而使迭代器失效，故走訪複本
          for (const auto& observer : currentObservers) {
              if (const auto activeObserver = observer.lock()) {
                  activeObserver->onNext(element);
              }
          }
      }

  private:
      std::vector<std::weak_ptr<const Observer<Element>>> observers_;
  };
  ```

依據 : 軟體設計原則與程式設計範式知識「響應式」

#### 運算子組合

+ 適用條目 : CW-2.2
+ 實踐 :
  - 運算子寫為「接受可觀察序列、回傳新可觀察序列」的函式；錯誤與完成訊號原樣轉送至下游。
  - 觀察者與轉換函式以傳值方式捕捉，來源於訂閱呼叫返回後才發送元素時仍然有效。
  - merge 以同一觀察者訂閱多個來源表達，並在所有來源完成後才送出完成訊號；debounce 需要計時，以工作執行緒搭配 `std::condition_variable_any::wait_for` 表達。
+ 範例 :
  ```cpp
  template <typename Element, std::predicate<const Element&> Predicate>
  [[nodiscard]] Observable<Element> filterStream(Observable<Element> source, Predicate predicate) {
      return [source = std::move(source), predicate = std::move(predicate)](
                 const Observer<Element>& observer) {
          source(Observer<Element>{
              .onNext =
                  [observer, predicate](const Element& element) {
                      if (predicate(element)) {
                          observer.onNext(element);
                      }
                  },
              .onError = observer.onError,
              .onCompleted = observer.onCompleted,
          });
      };
  }

  const auto isPositive = [](int reading) { return reading > 0; };
  const Observable<int> positiveReadings = filterStream(createReadingStream({3, -1, 7}), isPositive);
  ```

依據 : 軟體設計原則與程式設計範式知識「響應式」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

#### 非同步事件傳播

+ 實踐 :
  - 以持有 `std::jthread` 與工作佇列的事件迴圈作為排程器；呼叫端將處理排入佇列後立即返回。
  - `std::jthread` 於解構時要求停止並等待執行緒結束，宣告為最後一個成員，使其他成員在執行緒結束前保持有效。
  - 協程（`co_await`）為 C++20 的語言機制，但標準函式庫未提供可直接使用的任務型別與排程器，故不以其為預設寫法。
+ 範例 :
  ```cpp
  class EventLoop {
  public:
      void post(std::function<void()> task) {
          {
              const std::scoped_lock lock(mutex_);
              tasks_.push(std::move(task));
          }
          taskAvailable_.notify_one();
      }

  private:
      void run(const std::stop_token& stopToken) {
          while (const auto task = takeTask(stopToken)) {
              runTask(*task);
          }
      }

      // 要求停止後仍取完佇列中的工作，佇列為空才回傳 std::nullopt
      [[nodiscard]] std::optional<std::function<void()>> takeTask(const std::stop_token& stopToken) {
          std::unique_lock lock(mutex_);
          const bool hasTask =
              taskAvailable_.wait(lock, stopToken, [this] { return !tasks_.empty(); });
          if (!hasTask) {
              return std::nullopt;
          }
          std::function<void()> task = std::move(tasks_.front());
          tasks_.pop();
          return task;
      }

      // 異常離開執行緒進入點會呼叫 std::terminate，故於此記錄
      static void runTask(const std::function<void()>& task) {
          try {
              task();
          } catch (const std::exception& error) {
              std::clog << std::format("事件迴圈的工作失敗: {}\n", error.what());
          } catch (...) {
              std::clog << "事件迴圈的工作失敗: 非標準異常型別\n";
          }
      }

      std::mutex mutex_;
      std::condition_variable_any taskAvailable_;
      std::queue<std::function<void()>> tasks_;
      std::jthread worker_{[this](const std::stop_token& stopToken) { run(stopToken); }};
  };
  ```

依據 : 軟體設計原則與程式設計範式知識「響應式」

#### 背壓

+ 實踐 :
  - 標準函式庫沒有需求訊號；替代寫法為有容量上限的佇列，佇列已滿時生產者等待，藉此限制發送速率。
  - 容量上限的數值由規約決定。
+ 範例 :
  ```cpp
  template <typename Element>
  class BoundedChannel {
  public:
      explicit BoundedChannel(std::size_t capacity) : capacity_(capacity) {
          if (capacity == 0) {
              throw std::invalid_argument("容量必須大於 0");
          }
      }

      // 停止前未取得空間時回傳 false
      [[nodiscard]] bool push(Element element, const std::stop_token& stopToken) {
          {
              std::unique_lock lock(mutex_);
              const bool hasSpace = spaceAvailable_.wait(
                  lock, stopToken, [this] { return elements_.size() < capacity_; });
              if (!hasSpace) {
                  return false;
              }
              elements_.push(std::move(element));
          }
          elementAvailable_.notify_one();
          return true;
      }

      // 停止且佇列為空時回傳 std::nullopt
      [[nodiscard]] std::optional<Element> pop(const std::stop_token& stopToken) {
          std::optional<Element> element;
          {
              std::unique_lock lock(mutex_);
              const bool hasElement = elementAvailable_.wait(
                  lock, stopToken, [this] { return !elements_.empty(); });
              if (!hasElement) {
                  return std::nullopt;
              }
              element.emplace(std::move(elements_.front()));
              elements_.pop();
          }
          spaceAvailable_.notify_one();
          return element;
      }

  private:
      const std::size_t capacity_;  // 類別持有互斥鎖，本即不可複製與移動
      std::mutex mutex_;
      std::condition_variable_any spaceAvailable_;
      std::condition_variable_any elementAvailable_;
      std::queue<Element> elements_;
  };
  ```

依據 : 軟體設計原則與程式設計範式知識「響應式」

## 通用寫法

### CW-1.1 意圖導向命名

+ 強度 : 應
+ 要求 :
  - 變數、函式與類別的名稱應直接說明「它代表什麼」與「它做什麼」，不應依賴註解解釋。
  - 類別、`struct`、`enum class` 與型別別名應使用名詞；函式應使用動詞或動詞片語；布林變數、成員與回傳 `bool` 的判斷函式應以 `is`、`has`、`can` 開頭。
  - 數值的單位無法由型別表達時，應寫入名稱（如 `totalCents`）；時間長度優先以 `std::chrono` 的型別表達單位。
  - 避免以 `data`、`info`、`temp`、`flag` 等空泛字眼命名。
+ 適用邊界 :
  - 極短迴圈索引可使用單字母變數（如 `i`、`j`）。
  - 標準函式庫要求固定名稱的成員（如 `begin`、`size`、`value_type`）與僅回傳成員值的存取函式（如 `value()`）沿用標準函式庫慣例。
  - 大小寫與底線等書寫樣式由規約決定。
+ 理由 : 名稱直接說明意圖時，讀者無需另查註解即可理解程式碼。
+ 範例 :
  ```cpp
  using namespace std::chrono_literals;

  class InvoiceCalculator;
  [[nodiscard]] std::vector<Invoice> findOverdueInvoices(std::span<const Invoice> invoices);
  const bool isEligibleForDiscount = customer.memberYears > minLoyalYears;
  constexpr std::chrono::milliseconds connectTimeout = 500ms;
  ```
+ 反例 :
  ```cpp
  class Data;
  std::vector<Invoice> invoices2(const std::vector<Invoice>& v);
  bool flag = true;
  int timeout = 500;  // 單位不明
  ```

### CW-1.3 早返回／衛語句

+ 強度 : 應
+ 要求 :
  - 函式應在開頭先檢查無效條件，並直接 `return` 或拋出異常；可預期的業務分支以回傳值離開，非預期的錯誤以異常離開（見 CW-5.3）。
  - 避免以層層巢狀的條件分支包覆主要流程。
  - 不接受空值的參數應宣告為參考而非指標，由型別排除空值檢查。
+ 理由 : 無效條件在開頭處理完畢後，讀者無需記住外層的條件分支；資源以 RAII 管理（見 CW-5.4）時，提早返回不需另寫清理程式碼。
+ 範例 :
  ```cpp
  enum class ShipmentRejection { unpaid, noItems };
  using ShipmentResult = std::variant<Shipment, ShipmentRejection>;

  [[nodiscard]] ShipmentResult createShipment(const Order& order) {
      if (!order.isPaid) {
          return ShipmentRejection::unpaid;
      }
      if (order.items.empty()) {
          return ShipmentRejection::noItems;
      }

      return Shipment{.orderId = order.id, .items = order.items};
  }
  ```
+ 反例 : 以 `if (order != nullptr) { if (order->isPaid) { if (!order->items.empty()) { /* 主要流程 */ } } }` 包覆主要流程。

### CW-1.4 單一抽象層級原則

+ 強度 : 應
+ 要求 :
  - 同一個函式內的所有敘述應處於相同的業務或技術抽象層級。
  - 位元運算、指標與迭代器運算、`reinterpret_cast` 及 C 介面呼叫等低階操作，應抽出為具名函式，不應與業務流程混寫。
+ 理由 : 讀者無需在業務流程與實作細節之間來回切換。
+ 範例 :
  ```cpp
  inline constexpr unsigned bitsPerByte = 8;
  inline constexpr unsigned lowByteMask = 0xFF;

  // 低階：位元組編碼
  [[nodiscard]] std::array<std::byte, 2> encodeLength(std::uint16_t length) {
      return {static_cast<std::byte>(length >> bitsPerByte),
              static_cast<std::byte>(length & lowByteMask)};
  }

  // 高階：業務流程
  void publishReport(const Report& report, std::ostream& output) {
      validateReport(report);
      const std::vector<std::byte> frame = encodeFrame(report);
      writeFrame(output, frame);
  }
  ```
+ 反例 : 在 `publishReport` 內於 `validateReport(report)` 之後直接以 `>>` 與 `&` 逐一組出長度位元組。

### CW-1.5 解釋性變數

+ 強度 : 應
+ 要求 :
  - 複雜的布林條件或數學運算式應拆解為具明確語意的 `const` 區域變數。
  - `std::pair`、`std::tuple` 與聚合的成員應以結構化綁定賦予名稱，避免以 `.first`、`.second` 或 `std::get<0>` 參與運算。
+ 適用邊界 : 右側運算元依賴左側檢查結果時（如先確認非空再取值），拆解後會失去 `&&`、`||` 的短路求值；此時將判斷抽為具名函式，或先以衛語句處理。
+ 理由 : 以具語意的變數名稱承載運算式的意圖，讀者無需逐項解讀運算式。
+ 範例 :
  ```cpp
  const bool isSeniorCustomer = customer.age >= seniorAge;
  const bool isLoyalMember = customer.memberYears > minLoyalYears;
  const bool isEligibleForDiscount = isSeniorCustomer && isLoyalMember;
  if (isEligibleForDiscount) {
      applyDiscount(order);
  }

  for (const auto& [productId, quantity] : stockByProduct) {
      reportStock(productId, quantity);
  }
  ```
+ 反例 : `if (customer.age >= seniorAge && customer.memberYears > minLoyalYears && entry.second > 0) { /* …… */ }`

### CW-1.6 自我文件化與有效註解

+ 強度 : 應
+ 要求 :
  - 註解應用於解釋 Why：背後的業務規則、演算法取捨、規避外部 Bug 的原因。
  - 註解不應重複描述 What；What 由程式碼本身表達。
  - 語言可表達的約束應以語言構件表達，不以註解代替：不可忽略的回傳值用 `[[nodiscard]]`，刻意貫穿的 `case` 用 `[[fallthrough]]`，編譯期前提用 `static_assert`，所有權用 `std::unique_ptr`。
+ 理由 : 過時或與程式碼矛盾的註解比沒有註解更具誤導性；語言構件由編譯器檢查，不會過時。
+ 範例 :
  ```cpp
  static_assert(sizeof(PacketHeader) == packetHeaderSize);

  // 外部金流 API 對金額 0 的請求回傳錯誤，故 0 元訂單不送出付款請求
  if (order.totalCents == 0) {
      return;
  }
  ```
+ 反例 :
  ```cpp
  // 將 retryCount 加 1
  ++retryCount;

  // 呼叫端必須 delete 回傳的指標
  Report* createReport();
  ```

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 所有來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式，四項缺一不可。
  - 一旦發現輸入違反前置條件，必須立即中止執行並回報明確錯誤。
  - 未通過邊界驗證的輸入不得進入內部狀態。
  - 已知欄位違反型別、範圍或格式時，一律快速失敗，不得做猜測式修正；寬容僅限可安全忽略的未知擴充欄位（AR-1）。
  - 文字轉數值時，必須同時檢查 `std::from_chars` 的錯誤碼與是否讀完整段文字；不得使用無法回報錯誤的 `std::atoi`。
  - 外部數值未經範圍檢查前，不得以 `static_cast` 縮窄型別，或作為索引、長度與配置大小使用。
  - 外部輸入的驗證不得以 `assert` 實作；定義 `NDEBUG` 時 `assert` 不會執行。
+ 理由 : 避免髒資料污染內部狀態；C++ 的越界存取與有號整數溢位為未定義行為，髒資料進入後不保證產生可觀察的錯誤。
+ 實踐 : 驗證通過後轉為專用型別（如 `std::chrono::seconds` 或建構子維持不變條件的類別），內部函式以該型別為參數，不需重複驗證。
+ 範例 :
  ```cpp
  inline constexpr std::size_t maxTimeoutTextLength = 3;
  inline constexpr int minTimeoutSeconds = 1;
  inline constexpr int maxTimeoutSeconds = 300;

  class ConfigError : public std::runtime_error {
  public:
      using std::runtime_error::runtime_error;
  };

  [[nodiscard]] std::chrono::seconds parseTimeout(std::string_view text) {
      const bool isLengthValid = !text.empty() && text.size() <= maxTimeoutTextLength;
      if (!isLengthValid) {
          throw ConfigError(std::format("timeout 長度不符，實際長度: {}", text.size()));
      }

      int timeoutSeconds = 0;
      const char* const textEnd = text.data() + text.size();
      const auto [parsedEnd, errorCode] = std::from_chars(text.data(), textEnd, timeoutSeconds);
      const bool isInteger = errorCode == std::errc{} && parsedEnd == textEnd;
      if (!isInteger) {
          throw ConfigError(std::format("timeout 不是整數，實際值: {}", text));
      }

      const bool isInRange =
          timeoutSeconds >= minTimeoutSeconds && timeoutSeconds <= maxTimeoutSeconds;
      if (!isInRange) {
          throw ConfigError(std::format("timeout 超出範圍，實際值: {}", timeoutSeconds));
      }
      return std::chrono::seconds{timeoutSeconds};
  }
  ```
+ 反例 :
  ```cpp
  const int timeoutSeconds = std::max(1, std::atoi(text.c_str()));  // 格式錯誤與負值皆被修正為 1
  ```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 絕不撰寫空的 `catch` 區塊，包含 `catch (...) {}`。
  - 捕捉異常後，至少須記錄完整上下文日誌，或轉換為具備業務語意的領域異常向上傳遞。
  - 原樣向上傳遞時須使用 `throw;`，不得使用 `throw error;`，以免切割為捕捉時的靜態型別。
  - 轉換為領域異常時，須以 `std::throw_with_nested` 保留原始異常。
  - 執行緒進入點不得讓異常離開，須於其中記錄或以 `std::promise`、`std::async` 傳回；`std::async` 取得的 `std::future` 須呼叫 `get()`，否則其中的異常被捨棄。
+ 理由 : 異常被吞沒後錯誤狀況不再可見，程式在錯誤狀態下繼續執行。
+ 實踐 :
  - 異常以值拋出、以 `const` 參考捕捉；自訂異常繼承 `std::runtime_error` 等標準異常型別。
  - 解構子預設為 `noexcept`，異常離開解構子會呼叫 `std::terminate`；解構期間的失敗於解構子內記錄。
+ 範例 :
  ```cpp
  class OrderSaveError : public std::runtime_error {
  public:
      using std::runtime_error::runtime_error;
  };

  void saveOrder(OrderGateway& gateway, const Order& order) {
      try {
          gateway.insert(order);
      } catch (const GatewayError&) {
          std::throw_with_nested(OrderSaveError(std::format("訂單儲存失敗: {}", order.id)));
      }
  }
  ```
+ 反例 :
  ```cpp
  try {
      gateway.insert(order);
  } catch (...) {
      return false;  // 既無日誌也未向上傳遞
  }
  ```

### CW-5.3 不使用異常控制正常流程

+ 強度 : 應
+ 要求 :
  - 異常機制應僅用於非預期的錯誤狀況。
  - 可預期的業務分支應透過明確的回傳型別表達：可能沒有結果時用 `std::optional`；需區分失敗原因時用 `std::variant` 或具名的結果型別。
  - 不應以拋出與捕捉異常實作可預期的業務分支。
  - 表達業務分支的回傳值應標示 `[[nodiscard]]`；不應以 `-1`、空字串或 `nullptr` 等特殊值代表失敗。
+ 適用邊界 :
  - 判準為該狀況是否屬可預期的業務分支；非預期的錯誤狀況仍以異常表達，並受 CW-5.2 約束。
  - `std::expected` 為 C++23 構件，C++20 以 `std::variant` 代替。
+ 理由 : 可預期的分支由回傳型別明確表達，異常的出現即代表非預期的錯誤狀況。
+ 範例 :
  ```cpp
  struct Account {
      std::int64_t balanceCents;
  };
  struct InsufficientBalance {
      std::int64_t shortageCents;
  };
  using WithdrawResult = std::variant<Account, InsufficientBalance>;

  [[nodiscard]] WithdrawResult withdraw(const Account& account, std::int64_t amountCents) {
      if (amountCents > account.balanceCents) {
          return InsufficientBalance{.shortageCents = amountCents - account.balanceCents};
      }
      return Account{.balanceCents = account.balanceCents - amountCents};
  }

  void printWithdrawal(const WithdrawResult& result) {
      if (const auto* const rejection = std::get_if<InsufficientBalance>(&result)) {
          std::cout << std::format("餘額不足（分）: {}\n", rejection->shortageCents);
          return;
      }
      std::cout << std::format("扣款後餘額（分）: {}\n", std::get<Account>(result).balanceCents);
  }
  ```
+ 反例 : 餘額不足時拋出異常，呼叫端再以 `catch` 轉為顯示訊息的正常分支。

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 檔案控制代碼、資料庫連線、網路 Socket 與互斥鎖等非記憶體資源，必須以 RAII 物件管理，由解構子釋放。
  - 資源釋放必須在發生異常時仍獲得保證；不得依賴函式末端的手動釋放。
  - 資源取得後必須立即交由 RAII 物件持有，兩者之間不得有可能拋出異常或提早返回的敘述。
  - 互斥鎖必須以 `std::scoped_lock`、`std::lock_guard`、`std::unique_lock` 或 `std::shared_lock` 持有，不得直接呼叫互斥鎖的 `lock()` 與 `unlock()`。
  - C 介面取得的控制代碼必須以帶自訂刪除器的 `std::unique_ptr` 或專用類別包裝。
+ 理由 : 若釋放動作只存在於正常執行路徑，異常發生時釋放即被跳過，資源持續被佔用。
+ 實踐 :
  - 檔案使用 `std::ifstream`、`std::ofstream`，執行緒使用 `std::jthread`，記憶體使用容器與智慧指標。
  - `std::ofstream` 的解構子不回報寫入失敗；寫入結果需要確認時，於解構前呼叫 `flush()` 並檢查串流狀態。
  - 鎖物件以具名變數宣告；`std::scoped_lock{mutex};` 形成的暫時物件於該敘述結束即釋放。
+ 範例 :
  ```cpp
  struct FileCloser {
      void operator()(std::FILE* file) const noexcept { std::fclose(file); }
  };
  using FileHandle = std::unique_ptr<std::FILE, FileCloser>;

  [[nodiscard]] FileHandle openForReading(const std::string& path) {
      FileHandle file(std::fopen(path.c_str(), "rb"));
      if (!file) {
          throw std::runtime_error(std::format("無法開啟檔案: {}", path));
      }
      return file;
  }
  ```
+ 反例 :
  ```cpp
  std::FILE* file = std::fopen(path.c_str(), "rb");
  parseHeader(file);  // 拋出異常時跳過 fclose
  std::fclose(file);
  ```

### CW-5.5 併發安全與執行緒紀律

+ 強度 : 應
+ 要求 :
  - 避免多執行緒共享可變狀態；優先將資料以傳值或移動方式交給執行緒，以 `std::future` 取回結果後再彙整。
  - 必須共享時，同一份可變狀態的所有存取應由同一把互斥鎖保護，或以 `std::atomic` 表示；不應以 `volatile` 作為執行緒同步手段。
  - 必須共享時，另依下列三項細則處理。
+ 理由 : 共享可變狀態是併發競爭的來源；C++ 的資料競爭為未定義行為。
+ 實踐 :
  - 互斥鎖與其保護的資料置於同一類別並設為 `private`，外部無法略過鎖直接存取。
  - 傳給執行緒的 lambda 不以參考捕捉生命週期較短的區域變數；`std::thread` 的停止與等待由 `std::jthread` 取代。
+ 範例 :
  ```cpp
  [[nodiscard]] std::int64_t sumAmounts(std::span<const std::int64_t> amounts) {
      return std::accumulate(amounts.begin(), amounts.end(), std::int64_t{0});
  }

  [[nodiscard]] std::int64_t sumInParallel(std::span<const std::int64_t> amounts) {
      const std::size_t middle = amounts.size() / 2;
      std::future<std::int64_t> firstHalfTotal =
          std::async(std::launch::async, sumAmounts, amounts.first(middle));
      const std::int64_t secondHalfTotal = sumAmounts(amounts.subspan(middle));
      return firstHalfTotal.get() + secondHalfTotal;
  }
  ```
+ 反例 : 多個執行緒以參考捕捉同一個 `std::int64_t total` 並直接執行 `total += amount`。

#### 鎖的取得順序（CW-5.5）

+ 強度 : 應
+ 要求 :
  - 若必須共享可變狀態，應確保鎖的取得順序一致，以預防死鎖。
  - 同時需要多把鎖時，應以單一 `std::scoped_lock` 一次取得，由其死鎖避免演算法處理順序；分次取得時，所有路徑應依相同順序。
+ 理由 : 各執行緒以不同順序取得同一組鎖時，可能各自持有其中一把並等待對方釋放。
+ 範例 :
  ```cpp
  struct SharedAccount {
      std::mutex mutex;
      std::int64_t balanceCents = 0;
  };

  void transfer(SharedAccount& source, SharedAccount& target, std::int64_t amountCents) {
      const bool isSameAccount = &source == &target;
      if (isSameAccount) {
          return;  // 同一把鎖不可重複取得
      }
      const std::scoped_lock lock(source.mutex, target.mutex);
      source.balanceCents -= amountCents;
      target.balanceCents += amountCents;
  }
  ```
+ 反例 : 以兩個 `std::lock_guard` 先鎖 `source` 再鎖 `target`；兩個執行緒互相轉帳時順序相反。

#### 臨界區範圍（CW-5.5）

+ 強度 : 應
+ 要求 : 應將臨界區範圍縮小至最低限度；以大括號區塊限定鎖物件的作用域，與共享狀態無關的計算移至鎖外。
+ 理由 : 縮小臨界區可縮短其他執行緒等待鎖的時間。
+ 範例 :
  ```cpp
  void EventLog::append(const Event& event) {
      std::string line = formatEvent(event);  // 與共享狀態無關，於鎖外完成
      const std::scoped_lock lock(mutex_);
      lines_.push_back(std::move(line));
  }
  ```
+ 反例 : 於 `append` 的第一行取得鎖後才執行 `formatEvent(event)`。

#### 持有鎖期間的 I/O（CW-5.5）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 絕不在持有鎖的期間執行耗時的外部網路 I/O。
  - 持有鎖期間不得呼叫可能執行外部網路 I/O 的回呼或虛擬函式；須先複製所需資料，釋放鎖後再呼叫。
+ 適用邊界 : 本細則強度為必須，不因所屬條目 CW-5.5 強度為應而放寬。
+ 理由 : 避免其他等待同一把鎖的執行緒因外部回應時間而停滯。
+ 範例 :
  ```cpp
  void RateCache::refresh(const RateClient& client) {
      Rates latestRates = client.fetchRates();  // 網路 I/O 於鎖外完成
      const std::scoped_lock lock(mutex_);
      rates_ = std::move(latestRates);
  }
  ```
+ 反例 :
  ```cpp
  const std::scoped_lock lock(mutex_);
  rates_ = client.fetchRates();  // 持有鎖時等待外部回應
  ```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 進行任何結構重構前，必須先確保具備自動化單元測試保護網；缺少時須先補齊測試。
  - 重構必須以小步提交進行，並持續驗證；每次提交前須重新編譯並執行測試。
  - 重構不得改變外部可觀察行為；於 C++ 包含公開函式的簽章與多載決議結果、拋出的異常型別與 `noexcept`、物件的解構時機，以及回傳參考與迭代器的有效期間。
+ 理由 : 自動化單元測試是驗證外部行為未改變的依據，小步提交使每一步的驗證範圍可控。
+ 實踐 :
  - `constexpr` 函式可另以 `static_assert` 於編譯期驗證；測試使用 `assert` 時，測試組態不定義 `NDEBUG`。
  - 測試組態啟用編譯器警告與記憶體、未定義行為檢查工具，可發現測試結果相同但行為未定義的變更。
+ 範例 :
  ```cpp
  // 提交 1：為既有行為補上測試
  void testShippingFeeIsWaivedAtThreshold() {
      assert(calculateShippingFeeCents(freeShippingThresholdCents) == 0);
      assert(calculateShippingFeeCents(freeShippingThresholdCents - 1) == standardShippingFeeCents);
  }

  // 提交 2：抽出判斷函式，簽章與行為不變，重新執行測試
  [[nodiscard]] constexpr bool isShippingFree(std::int64_t totalCents) {
      return totalCents >= freeShippingThresholdCents;
  }

  [[nodiscard]] constexpr std::int64_t calculateShippingFeeCents(std::int64_t totalCents) {
      return isShippingFree(totalCents) ? 0 : standardShippingFeeCents;
  }
  ```
+ 反例 : 在無自動化測試的情況下，以單一提交同時改寫多個類別的階層並將回傳值由傳值改為參考。

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

+ 強度 : 必須
+ 要求 :
  - 撰寫程式時必須落實安全編碼，包含輸出編碼與注入防禦。
  - 輸出編碼 : 資料輸出至其他直譯情境前，須依該情境編碼。
  - 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行；不得以字串串接或 `std::format` 將外部資料組成查詢敘述，須以參數傳入。
  - 外部資料不得組入 `std::system` 的指令字串；標準函式庫沒有以引數陣列啟動程序的介面，須改用不經命令直譯器的介面。
  - 外部資料不得作為格式字串；`std::printf` 系列與 `std::vformat` 的格式字串只能來自程式內的常數，外部資料只能作為引數。
+ 適用邊界 :
  - 輸入的驗證由 CW-5.1 約束；通過驗證的資料用於查詢、指令或輸出時，仍受本條約束。
  - 本條只涵蓋語言與標準函式庫層面的寫法；框架機制的寫法由框架規約承接。
+ 理由 : 未編碼的輸出與未隔離的外部資料會被當成程式碼或指令執行。
+ 實踐 : `std::format` 於編譯期檢查格式字串，格式字串不是編譯期常數時無法編譯。
+ 範例 :
  ```cpp
  [[nodiscard]] std::string escapeHtml(std::string_view text) {
      std::string escapedText;
      escapedText.reserve(text.size());
      for (const char symbol : text) {
          switch (symbol) {
              case '&': escapedText += "&amp;"; break;
              case '<': escapedText += "&lt;"; break;
              case '>': escapedText += "&gt;"; break;
              case '"': escapedText += "&quot;"; break;
              case '\'': escapedText += "&#39;"; break;
              default: escapedText += symbol; break;
          }
      }
      return escapedText;
  }

  [[nodiscard]] std::string renderGreeting(std::string_view userName) {
      return std::format("<p>{}</p>", escapeHtml(userName));
  }
  ```
+ 反例 :
  ```cpp
  std::printf(userName.c_str());                       // 外部資料作為格式字串
  std::system(("convert " + uploadedName).c_str());    // 外部資料組入指令
  const std::string query = "SELECT * FROM users WHERE name = '" + userName + "'";
  ```

## Governance

+ 強度標示 :

  | 強度 | 標示方式 | 情態用語 |
  | --- | --- | --- |
  | 必須 | 標題加註（NON-NEGOTIABLE） | 必須、須、只能、不得、嚴禁、絕不 |
  | 應 | 標題未標示 | 應、不應、優先、避免 |
  | 建議 | 標題加註（可選手法） | 可、盡量 |

  強度僅約束「要求」欄位；「實踐」「理由」與「適用邊界」的說明不構成額外要求。細則的標示僅作用於該細則。
+ 效力 : 本指南是憲章於 C++20 的展開；同一事項另有規約規範時，以規約為準；規約未規範的事項，先依本指南，再依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目與細則，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離強度為應的條目時，須於規約設計時說明衝突與理由；「不採用的條目」所列者，以該處理由作為說明。標示為可選手法者可自行取捨。
+ 修訂 : 修訂視同設計規則變更，須先確認所依據的憲章與知識文件，再重新生成本指南，並重跑依本指南展開的規約與其後的程式撰寫。「實踐」須成為要求時，先補入憲章再重新生成。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其展開未經說明不偏離本指南；撰寫與審查程式時，逐條核對 `NON-NEGOTIABLE` 條目，其餘條目的偏離須有規約依據。
+ 版本紀錄 :
  - 1.0.0 : 初版。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。

**Version**: 1.0.1 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
