# Rust 語言範式指南（標準）

+ 依據 : 模組、元件與物件導向設計原理憲章, 函式、控制流與局部結構原理憲章, 整潔程式碼與可讀性原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 軟體設計原則與程式設計範式知識

## 適用等級

### 等級與用途

+ 等級 : 標準。
+ 用途 : 用於一般工具與內部服務，要求行為穩定且易於局部理解與修改。
+ 語言版本 : Rust 1.85（edition 2024）；範例只使用該版本的穩定語法與標準函式庫，各範例彼此獨立。

### 不採用的條目

+ 本等級不採用下列憲章條目，理由為規模與變動頻率尚不足以回收抽象與解耦的成本：
  - SD-2.1「高內聚、低耦合」
  - SD-2.2「SRP」
  - SD-2.3「OCP」
  - SD-2.5「ISP」
  - SD-2.6「DIP」
  - SD-2.10「組合優於繼承」
  - SD-2.11「最小知識原則 / 迪米特法則」
  - CW-3.4「模式選用準則」
+ 標示 `NON-NEGOTIABLE` 的條目與細則不因等級而省略。

### 單一等級

+ 同一次產出只指定一個等級，不同時指定其他等級的 Rust 語言範式指南；專案可存放多個等級。

## 範式

Rust 是多範式語言，同一專案可並用下列範式。各條目中標有憲章編號者為要求；標為「實踐」者描述 Rust 的寫法，不構成要求。同一項要求只在最先出現的條目寫明，其後僅列編號。

### 命令式（Imperative）

#### 可變狀態

+ 要求（CW-2.3）:
  - 變數應以不可變的 `let` 宣告，僅在確實需要變更時使用 `let mut`。
  - 變數應宣告在最接近首次使用的位置；避免先宣告、後於遠處指派。
  - `let mut` 的作用域應限縮至需要變更的區塊：以區塊運算式完成變更，再將結果綁定至不可變的名稱。
  - 修改資料結構或值物件時應回傳新實例，如以 `self` 或 `&self` 為接收者並回傳 `Self`，搭配結構更新語法 `..self`；不應以 `&mut self` 直接修改既有實例。
  - `&mut` 參數與 `&mut self` 應僅用於確實需要變更的情形，例如 `Iterator::next`、`Write::write` 等 trait 簽章的規定，或寫入串流等資源的操作。
  - 避免以 `Cell`、`RefCell` 的內部可變性繞過不可變宣告。
+ 實踐 : 以相同名稱重新綁定（shadowing）可在轉換型別後維持不可變；轉換前後語意不同時，另取名稱較易辨識。
+ 理由 : 降低意外修改的風險。借用檢查器阻止同時存在的別名與變更，但不阻止單一持有者在遠處改寫 `let mut` 變數。
+ 範例 :
  ```rust
  #[derive(Debug, Clone, PartialEq, Eq)]
  struct Address {
      city: String,
      street: String,
  }

  impl Address {
      fn change_city(self, city: String) -> Self {
          Self { city, ..self }
      }
  }

  fn find_median(scores: &[u32]) -> Option<u32> {
      let sorted_scores = {
          let mut buffer = scores.to_vec();
          buffer.sort_unstable();
          buffer
      };
      sorted_scores.get(sorted_scores.len() / 2).copied()
  }
  ```
+ 反例 : 於函式開頭宣告 `let mut total = 0;`，相隔數十行才開始累加；以 `address.city = new_city;` 直接改寫既有的值物件。

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）：可變狀態」 × 函式、控制流與局部結構原理憲章「CW-2.3 最小化狀態與變數生命週期」

#### 控制流程

+ 要求（CW-2.4）:
  - 分支與迴圈條件中具備業務含義的常數與閾值，應定義為具名的 `const`；狀態碼應定義為 `enum`。
  - 同一業務值於多處使用時，應引用同一個 `const` 或 `enum` 變體。
  - 狀態應以 `enum` 在程式內部傳遞，避免以 `&str`、`String` 或整數字面值比對；外部表示法的轉換集中於單一處，例如 `TryFrom<&str>` 的實作。
+ 實踐 :
  - `match` 對自有 `enum` 逐一列出變體、不寫 `_` 分支時，新增變體會使未處理的 `match` 無法編譯；外部 crate 標示 `#[non_exhaustive]` 的 `enum` 則需要 `_` 分支。
  - `if`、`match` 與 `loop` 是運算式，分支結果可直接綁定至不可變變數；`loop` 以 `break 值` 回傳結果。
  - 走訪集合時，`for item in &items` 不需要索引，也沒有索引越界的問題；需要索引時使用 `enumerate()`。
  - Rust 1.85 尚未穩定支援 `if let … && …` 的條件串接，以 `let … else`、`matches!` 或 `match` 守衛條件表達。
+ 理由 : 確保單一修改點與語意清晰。
+ 範例 :
  ```rust
  const MAX_LOGIN_ATTEMPTS: u32 = 5;

  #[derive(Debug, Clone, Copy, PartialEq, Eq)]
  enum OrderStatus {
      Pending,
      Shipped,
      Cancelled,
  }

  fn is_account_locked(failed_attempts: u32) -> bool {
      failed_attempts >= MAX_LOGIN_ATTEMPTS
  }

  fn can_cancel(status: OrderStatus) -> bool {
      match status {
          OrderStatus::Pending => true,
          OrderStatus::Shipped | OrderStatus::Cancelled => false,
      }
  }
  ```
+ 反例 : `if attempts >= 5`；`if status == "SHIPPED"`。

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）：控制流程」 × 函式、控制流與局部結構原理憲章「CW-2.4 消除魔術數字與字串」

#### 程序抽象

+ 要求（CW-2.1）:
  - 每個函式應只完成一件事。串接流程的函式將各步驟委派給單一職責的函式、本身不實作步驟細節時，視為完成一件事。
  - 參數數量（可選手法）: 參數盡量控制在 0～3 個以內；方法的 `self` 是否計入由規約決定。
  - 參數物件 : 參數過多時，應封裝為具名欄位的 `struct`，以單一參數傳入；「參數過多」的門檻由規約決定。Rust 沒有具名引數與預設參數，可省略的參數以 `Option<T>` 欄位或 `Default` 搭配 `..Default::default()` 表達。
  - 布林旗標參數 : 避免以 `bool` 參數切換函式的執行路徑，應拆分為兩個語意明確的函式。
+ 理由 : 函式只完成一件事時，閱讀者僅需檢視該函式即可掌握其行為；具名欄位使呼叫端不依賴參數位置辨識引數。
+ 範例 :
  ```rust
  use std::io::{self, Write};

  const EMPTY_NOTE: &str = "（無備註）";

  struct Report {
      title: String,
      body: String,
  }

  struct PublishReportParams {
      report: Report,
      author: String,
      department: String,
      note: Option<String>,
  }

  fn render_for_print(report: &Report) -> String {
      format!("{}\n\n{}\n", report.title, report.body)
  }

  fn render_for_screen(report: &Report) -> String {
      format!("[{}] {}", report.title, report.body)
  }

  fn compose_document(params: &PublishReportParams) -> String {
      let content = render_for_print(&params.report);
      let note = params.note.as_deref().unwrap_or(EMPTY_NOTE);
      format!("{content}\n{} / {}\n{note}\n", params.department, params.author)
  }

  fn publish_report(params: &PublishReportParams, output: &mut impl Write) -> io::Result<()> {
      let document = compose_document(params);
      output.write_all(document.as_bytes())?;
      output.flush()
  }
  ```
+ 反例 : `render(&report, true)`；單一函式同時實作驗證、計算、儲存與通知的細節。

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）：程序抽象」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」

#### 執行模型

+ 實踐 :
  - 區域變數與 `[T; N]` 陣列配置於堆疊，`Box<T>`、`Vec<T>`、`String` 的內容配置於堆積；所有權決定記憶體的釋放時機，不需要手動釋放或垃圾回收。
  - 函式只讀取資料時，以 `&str`、`&[T]`、`&Path` 接收借用，呼叫端不需複製或交出所有權；函式要保存資料時，直接接收 `String`、`Vec<T>` 等擁有型別，由呼叫端決定是否 `clone()`。
  - 已知元素數量時，`Vec::with_capacity` 減少重新配置；由迭代器 `collect()` 時，標準函式庫會依 `size_hint` 預先配置。
  - 整數溢位在除錯建置預設為 panic，在發行建置預設為環繞；`checked_*`、`saturating_*`、`wrapping_*` 方法使溢位行為在兩種建置下一致。

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）：執行模型」

### 物件導向（Object-Oriented Programming, OOP）

#### 封裝（Encapsulation）

+ 適用要求 : CW-2.1、CW-2.3（見「命令式」）。
+ 實踐 :
  - Rust 的可見性以模組為單位：欄位預設只在定義所在的模組及其子模組內可見，`pub(crate)` 開放至整個 crate，`pub` 對外公開。
  - 具有不變條件的 `struct` 保持欄位私有，由建構用的關聯函式建立實例，外部程式碼便無法以結構字面值略過檢查；`enum` 的變體與欄位隨 `enum` 公開，需要保護時以私有欄位的 `struct` 包覆。
  - 存取方法回傳 `&str`、`&[T]` 等借用，不回傳內部欄位的 `&mut` 參照，不變條件即不會由外部破壞。
+ 範例 :
  ```rust
  mod banking {
      #[derive(Debug, Clone, PartialEq, Eq)]
      pub struct Account {
          owner: String,
          balance_cents: u64,
      }

      impl Account {
          pub fn open(owner: String, balance_cents: u64) -> Self {
              Self { owner, balance_cents }
          }

          pub fn owner(&self) -> &str {
              &self.owner
          }

          pub fn balance_cents(&self) -> u64 {
              self.balance_cents
          }

          /// 餘額不足時回傳 `None`。
          pub fn withdraw(&self, amount_cents: u64) -> Option<Self> {
              let balance_cents = self.balance_cents.checked_sub(amount_cents)?;
              Some(Self { owner: self.owner.clone(), balance_cents })
          }
      }
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向（OOP）：封裝」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」「CW-2.3 最小化狀態與變數生命週期」

#### 繼承（Inheritance）

+ 實踐 : Rust 沒有類別繼承，以下列寫法替代：
  - 重用行為 : 以 trait 的預設方法提供共通行為，各型別只實作差異部分。
  - 重用資料 : 將共通資料定義為獨立的 `struct`，作為欄位持有，並將方法呼叫轉交給該欄位。
  - 表達「is-a」限制 : 以 supertrait（`trait B: A`）要求實作 `B` 的型別同時實作 `A`；此為介面限制，不會取得 `A` 的欄位或實作。
  - `Deref` 用於智慧指標；以 `Deref` 模擬繼承時，方法來源不易辨識，且不構成子型別關係。
+ 範例 :
  ```rust
  trait NamedEntity {
      fn name(&self) -> &str;

      fn describe(&self) -> String {
          format!("名稱：{}", self.name())
      }
  }

  struct Profile {
      name: String,
  }

  struct Employee {
      profile: Profile,
      department: String,
  }

  impl NamedEntity for Profile {
      fn name(&self) -> &str {
          &self.name
      }
  }

  impl NamedEntity for Employee {
      fn name(&self) -> &str {
          self.profile.name()
      }

      fn describe(&self) -> String {
          format!("{}（{}）", self.profile.describe(), self.department)
      }
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向（OOP）：繼承」

#### 多型（Polymorphism）（NON-NEGOTIABLE）

+ 要求（SD-2.4，NON-NEGOTIABLE）:
  - Rust 的子型別關係由 trait 與其實作承擔。trait 的每個實作必須能完全替換該 trait 的其他實作，且不得破壞呼叫端依 trait 契約所預期的行為；覆寫預設方法時亦同。
  - 實作不得加嚴前置條件：trait 契約接受的引數，實作不得拒絕或 panic。
  - 實作不得放寬後置條件：回傳值必須落在 trait 契約承諾的範圍內。
  - 實作不得回傳契約未涵蓋的錯誤，亦不得在契約未載明的情況下 panic。不支援的操作不得以 `unimplemented!()`、`todo!()` 或 `panic!()` 充當實作。
  - 型別檢查只驗證簽章，不驗證語意；自訂 trait 的前置條件、後置條件、錯誤與 panic 須寫於 trait 方法的文件註解。
  - 實作標準函式庫的 trait 時，必須遵守其文件載明的契約，例如 `Eq` 的等價關係、`Ord` 與 `PartialOrd` 結果一致，以及 `a == b` 時 `Hash` 結果相同。
+ 實踐 :
  - 參數多型 : 以泛型 `fn f<T: Trait>(value: &T)` 或 `impl Trait` 表達，編譯期單型化、靜態分派。
  - 動態分派 : 以 `&dyn Trait` 或 `Box<dyn Trait>` 表達，用於同一集合存放不同具體型別，或執行期才決定型別的情形；trait 需符合 dyn 相容性。
  - 封閉的變體集合 : 以 `enum` 搭配 `match` 表達，不需要 trait。
  - 特設多型 : Rust 沒有函式多載，以同一 trait 對不同型別的實作替代，例如分別實作 `From<A>` 與 `From<B>`。
+ 理由 : 呼叫端依 trait 的契約撰寫；實作違反契約時，呼叫端會在不知情的情況下取得錯誤的行為。
+ 範例 :
  ```rust
  const MIN_FEE_CENTS: u64 = 100;
  const FLAT_FEE_CENTS: u64 = 250;
  const GRAMS_PER_KILOGRAM: u32 = 1_000;

  trait ShippingPolicy {
      /// 接受任何 `weight_grams`（含 0），回傳值不低於 `MIN_FEE_CENTS`，且不 panic。
      fn calculate_fee(&self, weight_grams: u32) -> u64;
  }

  struct FlatPolicy;

  struct WeightPolicy {
      cents_per_kilogram: u64,
  }

  impl ShippingPolicy for FlatPolicy {
      fn calculate_fee(&self, _weight_grams: u32) -> u64 {
          FLAT_FEE_CENTS
      }
  }

  impl ShippingPolicy for WeightPolicy {
      fn calculate_fee(&self, weight_grams: u32) -> u64 {
          let billed_kilograms = u64::from(weight_grams.div_ceil(GRAMS_PER_KILOGRAM));
          billed_kilograms
              .saturating_mul(self.cents_per_kilogram)
              .max(MIN_FEE_CENTS)
      }
  }

  fn find_lowest_fee(policies: &[Box<dyn ShippingPolicy>], weight_grams: u32) -> Option<u64> {
      policies
          .iter()
          .map(|policy| policy.calculate_fee(weight_grams))
          .min()
  }
  ```
+ 反例 : `WeightPolicy` 在 `weight_grams` 為 0 時 panic，或回傳低於 `MIN_FEE_CENTS` 的金額。

依據 : 軟體設計原則與程式設計範式知識「物件導向（OOP）：多型」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

#### 類別與原型

+ 實踐 :
  - Rust 沒有類別；以 `struct` 或 `enum` 定義資料，以 `impl` 區塊定義方法與關聯函式，同一型別可有多個 `impl` 區塊。
  - Rust 沒有建構子語法；慣例以關聯函式 `new` 建立實例，可能失敗時回傳 `Result<Self, E>`，具有合理預設值時實作 `Default`。
  - 由既有實例複製產生新實例的原型寫法，以 `Clone` 搭配結構更新語法替代。
+ 範例 :
  ```rust
  use std::time::Duration;

  const DEFAULT_PORT: u16 = 8080;
  const DEFAULT_TIMEOUT: Duration = Duration::from_secs(30);

  #[derive(Debug, Clone, PartialEq, Eq)]
  struct ConnectionProfile {
      host: String,
      port: u16,
      timeout: Duration,
  }

  impl ConnectionProfile {
      fn new(host: String) -> Self {
          Self { host, port: DEFAULT_PORT, timeout: DEFAULT_TIMEOUT }
      }

      fn copy_for_host(&self, host: String) -> Self {
          Self { host, ..self.clone() }
      }
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「物件導向（OOP）：類別與原型」

### 函數式（Functional Programming, FP）

#### 純函數（Pure Function）

+ 適用要求 : CW-2.1（見「命令式」）。
+ 要求（CW-2.2）:
  - 核心業務計算應寫成純函式：相同輸入永遠產生相同輸出，且不修改外部狀態。
  - 資料庫讀寫、網路請求、系統時間讀取與檔案 I/O 應集中推移至程式邊界；核心計算需要的時間、資料或檔案內容，優先由邊界取得後以參數傳入。
  - 核心計算的函式應以 `&T` 或值接收輸入並回傳結果，避免 `&mut` 參數，也避免呼叫 `SystemTime::now()`、`Instant::now()`、`std::env::var`、`std::fs`、`std::net` 或讀寫具內部可變性的 `static`。
  - 避免輸出依賴 `HashMap`、`HashSet` 的走訪順序：其預設雜湊器使用隨機種子，走訪順序不固定；順序影響結果時改用 `BTreeMap`、`BTreeSet` 或先行排序。
+ 理由 : 純函式的結果僅取決於輸入，閱讀與驗證時不需追蹤外部狀態。Rust 的函式簽章不標示 I/O 副作用，編譯器不會檢查純粹性。
+ 適用邊界 : 位於程式邊界、負責執行副作用的外殼層不要求寫成純函式。
+ 範例 :
  ```rust
  use std::path::Path;
  use std::time::SystemTime;
  use std::{fs, io};

  struct Coupon {
      discount_cents: u64,
      expires_at: SystemTime,
  }

  fn calculate_payable(subtotal_cents: u64, coupon: &Coupon, now: SystemTime) -> u64 {
      let is_expired = now >= coupon.expires_at;
      if is_expired {
          return subtotal_cents;
      }
      subtotal_cents.saturating_sub(coupon.discount_cents)
  }

  fn record_payable(subtotal_cents: u64, coupon: &Coupon, receipt_path: &Path) -> io::Result<()> {
      let payable_cents = calculate_payable(subtotal_cents, coupon, SystemTime::now());
      fs::write(receipt_path, payable_cents.to_string())
  }
  ```
+ 反例 : `calculate_payable` 內部呼叫 `SystemTime::now()`，或以 `&mut Order` 將折扣寫回訂單。

依據 : 軟體設計原則與程式設計範式知識「函數式（FP）：純函數」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」「CW-2.2 副作用隔離與純函式優先」

#### 不可變性（Immutability）

+ 適用要求 : CW-2.3（見「命令式」）。
+ 實踐 :
  - 多處共享唯讀資料時，在作用域內以 `&T` 借用；跨執行緒且生命週期不固定時以 `Arc<T>` 共享，`Arc::clone` 只複製參照計數。
  - 接收 `self` 並回傳 `Self` 的方法可移動未變更的欄位，不需複製；呼叫端仍需要原值時，改以 `&self` 接收。
+ 範例 :
  ```rust
  use std::iter;

  #[derive(Debug, Clone, PartialEq, Eq)]
  struct Cart {
      items: Vec<String>,
  }

  impl Cart {
      fn add_item(self, item: String) -> Self {
          let items = self.items.into_iter().chain(iter::once(item)).collect();
          Self { items }
      }
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式（FP）：不可變性」 × 函式、控制流與局部結構原理憲章「CW-2.3 最小化狀態與變數生命週期」

#### 高階函數（Higher-Order Function）

+ 實踐 :
  - 參數型別依閉包的使用方式選擇：只呼叫一次用 `FnOnce`，會改變捕捉的狀態用 `FnMut`，可重複呼叫且不改變狀態用 `Fn`；只需要函式指標時用 `fn`。
  - 以 `impl Fn(A) -> B` 接收或回傳閉包；需要在同一集合存放不同閉包時用 `Box<dyn Fn(A) -> B>`。
  - `map`、`filter`、`fold`、`sum` 等迭代器轉接器組成轉換管線；迭代器為惰性求值，直到 `collect`、`sum`、`for` 等消費動作才執行。
  - Rust 沒有內建的函式組合運算子與自動柯里化；以回傳 `move` 閉包的函式固定部分參數，或自行撰寫組合函式。
+ 範例 :
  ```rust
  const PERCENT_BASE: u64 = 100;

  fn build_tax_adder(tax_percent: u64) -> impl Fn(u64) -> u64 {
      move |amount_cents| amount_cents + amount_cents * tax_percent / PERCENT_BASE
  }

  fn compose<A, B, C>(first: impl Fn(A) -> B, second: impl Fn(B) -> C) -> impl Fn(A) -> C {
      move |input| second(first(input))
  }

  fn sum_charges(amounts_cents: &[u64], tax_percent: u64, handling_cents: u64) -> u64 {
      let add_handling = move |amount_cents: u64| amount_cents + handling_cents;
      let add_charges = compose(build_tax_adder(tax_percent), add_handling);
      amounts_cents.iter().copied().map(add_charges).sum()
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式（FP）：高階函數」

#### 無副作用（Side-Effect Free）

+ 適用要求 : CW-2.2（見「純函數」）。
+ 實踐 :
  - Rust 沒有通用的單子抽象；以 `Option<T>` 表達值可能不存在、以 `Result<T, E>` 表達可能失敗，並以 `map`、`and_then`、`ok_or_else` 或 `?` 串接。
  - 在 `map`、`filter` 的閉包內執行 I/O 或修改外部狀態時，副作用會隨惰性求值延後，未被消費時不發生；需要副作用的走訪以 `for` 表達較為明確。
+ 範例 :
  ```rust
  use std::collections::HashMap;

  struct Employee {
      email: String,
      manager_id: Option<String>,
  }

  fn find_manager_email<'a>(
      directory: &'a HashMap<String, Employee>,
      employee_id: &str,
  ) -> Option<&'a str> {
      let manager_id = directory.get(employee_id)?.manager_id.as_deref()?;
      directory
          .get(manager_id)
          .map(|manager| manager.email.as_str())
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「函數式（FP）：無副作用」 × 函式、控制流與局部結構原理憲章「CW-2.2 副作用隔離與純函式優先」

### 響應式（Reactive）

Rust 1.85 的標準函式庫沒有可觀察序列、穩定的非同步迭代器或非同步執行器。下列條目以 `std::sync::mpsc` 通道、迭代器與執行緒作為替代寫法；完整範例列於「背壓」。

#### 資料流（Data Stream）

+ 適用要求 : CW-2.4（見「命令式」）。
+ 實踐 :
  - 以 `enum` 定義事件種類，以 `mpsc::Receiver<Event>` 表達隨時間到達的事件序列。
  - `Receiver` 可轉為迭代器：`iter()` 借用接收端，`into_iter()` 取得接收端的所有權；沒有事件時阻塞等待，所有傳送端釋放後結束。

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）：資料流」 × 函式、控制流與局部結構原理憲章「CW-2.4 消除魔術數字與字串」

#### 訂閱與推送

+ 實踐 :
  - `mpsc` 為多生產者、單一消費者；多個訂閱者時，發布端為每個訂閱者各持有一個 `Sender`，逐一傳送事件的複本。
  - 完成訊號以釋放所有 `Sender` 表達；錯誤訊號以事件的錯誤變體或 `Result<Event, E>` 作為元素型別表達。
  - `send` 回傳 `Err` 表示接收端已釋放，發布端可據此移除該訂閱者。
  - 同一執行緒內的同步通知可用 `Box<dyn FnMut(&Event)>` 回呼替代通道。

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）：訂閱與推送」

#### 運算子組合

+ 適用要求 : CW-2.1（見「命令式」）、CW-2.2（見「純函數」）。
+ 實踐 :
  - 轉換與過濾 : 對 `Receiver` 的迭代器使用 `map`、`filter`、`filter_map`、`scan`，管線中的轉換抽為具名函式。
  - 合併（merge）: 複製 `Sender` 給多個來源，各來源送入同一個 `Receiver`。
  - 去抖動（debounce）: 標準函式庫沒有對應的轉接器；以 `recv_timeout` 等待靜默期間，逾時前收到新事件則更新暫存值，逾時才輸出最後一個事件。

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）：運算子組合」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」「CW-2.2 副作用隔離與純函式優先」

#### 非同步事件傳播

+ 實踐 :
  - 以 `thread::spawn` 或 `thread::scope` 建立處理執行緒，將接收端移入該執行緒，產生端送出事件後不等待處理完成；處理所在的執行緒取代排程器的角色。
  - `async`/`await` 為語言語法，`Future` 在被輪詢前不執行；標準函式庫不含執行器。
  - 執行緒的結果由 `JoinHandle::join` 取得，panic 會以 `Err` 回傳。

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）：非同步事件傳播」

#### 背壓（Backpressure）

+ 適用要求 : CW-2.1、CW-2.3、CW-2.4（見「命令式」）、CW-2.2（見「純函數」）。
+ 實踐 :
  - `mpsc::channel` 沒有容量上限，消費速度落後時緩衝持續成長；`mpsc::sync_channel(capacity)` 有容量上限，緩衝已滿時 `send` 阻塞傳送端，以此替代下游的需求訊號。
  - 傳送端不宜阻塞時使用 `try_send`，由 `TrySendError::Full` 分支決定捨棄、合併或稍後重試；`TrySendError::Disconnected` 表示接收端已釋放。
+ 範例 :
  ```rust
  use std::error::Error;
  use std::sync::mpsc::{self, Receiver, SendError, SyncSender};
  use std::{fmt, thread};

  const EVENT_BUFFER_CAPACITY: usize = 64;
  const ALERT_THRESHOLD_CELSIUS: f64 = 80.0;

  #[derive(Debug, Clone, PartialEq)]
  enum SensorEvent {
      Reading { celsius: f64 },
      Fault { reason: String },
  }

  #[derive(Debug)]
  enum MonitorError {
      PublisherPanicked,
      SubscriberClosed(SendError<SensorEvent>),
  }

  impl fmt::Display for MonitorError {
      fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
          match self {
              Self::PublisherPanicked => write!(formatter, "事件發布執行緒異常終止"),
              Self::SubscriberClosed(_) => write!(formatter, "事件訂閱端已關閉"),
          }
      }
  }

  impl Error for MonitorError {
      fn source(&self) -> Option<&(dyn Error + 'static)> {
          match self {
              Self::PublisherPanicked => None,
              Self::SubscriberClosed(error) => Some(error),
          }
      }
  }

  fn publish_events(
      events: Vec<SensorEvent>,
      sender: &SyncSender<SensorEvent>,
  ) -> Result<(), SendError<SensorEvent>> {
      events.into_iter().try_for_each(|event| sender.send(event))
  }

  fn convert_to_alert(event: SensorEvent) -> Option<String> {
      match event {
          SensorEvent::Reading { celsius } if celsius >= ALERT_THRESHOLD_CELSIUS => {
              Some(format!("溫度過高：{celsius}"))
          }
          SensorEvent::Reading { .. } => None,
          SensorEvent::Fault { reason } => Some(format!("感測器故障：{reason:?}")),
      }
  }

  fn collect_alerts(receiver: Receiver<SensorEvent>) -> Vec<String> {
      receiver.into_iter().filter_map(convert_to_alert).collect()
  }

  fn monitor_events(events: Vec<SensorEvent>) -> Result<Vec<String>, MonitorError> {
      let (sender, receiver) = mpsc::sync_channel(EVENT_BUFFER_CAPACITY);
      let publisher = thread::spawn(move || publish_events(events, &sender));
      let alerts = collect_alerts(receiver);

      // panic 的訊息與位置已由預設的 panic hook 輸出，此處只轉換為領域錯誤
      publisher
          .join()
          .map_err(|_| MonitorError::PublisherPanicked)?
          .map_err(MonitorError::SubscriberClosed)?;
      Ok(alerts)
  }
  ```

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）：背壓」 × 函式、控制流與局部結構原理憲章「CW-2.1 短小且單一職責的函式」「CW-2.2 副作用隔離與純函式優先」「CW-2.3 最小化狀態與變數生命週期」「CW-2.4 消除魔術數字與字串」

## 通用寫法

### CW-1.1 意圖導向命名

+ 名稱應直接說明「它代表什麼」與「它做什麼」，不應依賴註解解釋。
+ 型別、`struct`、`enum` 與 trait 應使用名詞，以 `UpperCamelCase` 撰寫，如 `OrderProcessor`。
+ 函式與方法應使用動詞或動詞片語，以 `snake_case` 撰寫，如 `calculate_total_tax`。Rust 沒有屬性語法，單純讀取欄位的方法等同讀取變數，應以欄位名稱命名，不加 `get_`，如 `balance_cents`。
+ 語言與標準函式庫已固定的名稱沿用原名，如 `main`、`new`、`from_*`、`as_*`、`to_*`、`into_*`，以及 trait 規定的方法名稱。
+ 布林變數、欄位與回傳 `bool` 的函式應以 `is_`、`has_`、`can_` 開頭，如 `is_eligible_for_discount`。
+ 常數與 `static` 以 `SCREAMING_SNAKE_CASE` 撰寫。
+ 避免 `data`、`info`、`temp`、`flag` 等空泛字眼；單字母變數僅用於極短迴圈索引，閉包參數亦同。泛型參數與生命週期（如 `T`、`'a`）不是變數，不受此限。
+ 單位不由型別表達時，於名稱標明，如 `timeout_seconds`、`price_cents`。
+ 理由 : 名稱直接說明意圖時，讀者無需另查註解即可理解程式碼。
+ 範例 :
  ```rust
  struct Invoice {
      amount_cents: u64,
      is_paid: bool,
  }

  fn find_unpaid_invoices(invoices: &[Invoice]) -> Vec<&Invoice> {
      invoices.iter().filter(|invoice| !invoice.is_paid).collect()
  }
  ```
+ 反例 : `struct Data`、`fn tax(o: &Order)`、`let eligible = true;`、`.map(|x| x.amount_cents)`。

### CW-1.2 童子軍規則（可選手法）

+ 修改既有檔案時，可順手改善一處模糊命名、抽出一段重複邏輯或移除死碼。
+ 編譯器的 `dead_code`、`unused_imports`、`unused_variables` 警告可用來辨識死碼；可移除未使用的項目，盡量不以 `#[allow(dead_code)]` 或 `_` 前綴隱藏警告。
+ 適用邊界 : 改善限於本次變更涉及的程式碼，不擴大變更範圍；`cargo fix` 會改寫整個套件，不屬於順手改善。
+ 理由 : 持續對抗技術債的累積。

### CW-1.3 早返回／衛語句

+ 函式應在開頭先檢查無效條件，並直接 `return`；失敗以 `return Err(...)` 或 `?` 回報。
+ 避免以層層巢狀的 `if let` 或 `match` 包覆主要流程；應以 `let … else` 取出 `Option`、`Result` 或 `enum` 的內容，不符時立即返回。
+ 迴圈內的無效項目應以 `continue` 提前略過。
+ `let … else` 的 `else` 分支取不到 `Err` 的內容；需要保留錯誤時，應使用 `?`、`map_err` 或 `match`（見 CW-5.2）。
+ 理由 : 無效條件在開頭處理完畢後，讀者閱讀主要流程時無需記住外層的條件分支。
+ 範例 :
  ```rust
  struct Order {
      items: Vec<String>,
      shipping_address: Option<String>,
      is_paid: bool,
  }

  #[derive(Debug, PartialEq, Eq)]
  enum ShipOrderError {
      Unpaid,
      EmptyItems,
      MissingAddress,
  }

  fn create_shipping_label(order: &Order) -> Result<String, ShipOrderError> {
      if !order.is_paid {
          return Err(ShipOrderError::Unpaid);
      }
      if order.items.is_empty() {
          return Err(ShipOrderError::EmptyItems);
      }
      let Some(address) = &order.shipping_address else {
          return Err(ShipOrderError::MissingAddress);
      };

      Ok(format!("{address}：{} 件", order.items.len()))
  }
  ```
+ 反例 : `if order.is_paid { if !order.items.is_empty() { if let Some(address) = … { … } } }`。

### CW-1.4 單一抽象層級原則

+ 同一個函式內的所有敘述應處於相同的業務或技術抽象層級。
+ 位元操作、字元走訪、索引計算與冗長的迭代器鏈，應抽為具名函式，不與業務流程混寫。
+ 僅供單一函式使用的輔助邏輯應抽為同模組的私有函式；避免在流程中段插入多行閉包。
+ 理由 : 讀者無需在業務流程與實作細節之間來回切換。
+ 範例 :
  ```rust
  use std::collections::BTreeMap;

  const TRACKING_MASK: u8 = 0x5A;

  fn encode_tracking_code(order_id: &str) -> String {
      order_id
          .bytes()
          .map(|byte| format!("{:02x}", byte ^ TRACKING_MASK))
          .collect()
  }

  fn build_tracking_index(order_ids: &[String]) -> BTreeMap<String, String> {
      order_ids
          .iter()
          .map(|order_id| (encode_tracking_code(order_id), order_id.clone()))
          .collect()
  }
  ```
+ 反例 : 建立索引的函式內直接展開 XOR 與十六進位格式化。

### CW-1.5 解釋性變數

+ 複雜的布林條件或數學運算式應拆解為具明確語意的區域變數。
+ `match` 守衛條件過長時，應先綁定為具名布林變數，或抽為 `is_`、`has_`、`can_` 開頭的函式。
+ 預先綁定的變數一律求值，不保留 `&&`、`||` 的短路行為；後項依賴前項成立才能安全執行時（如索引存取），應抽為函式並以衛語句分段。
+ 理由 : 以具語意的名稱承載運算式的意圖，讀者無需逐項解讀即可理解判斷。
+ 範例 :
  ```rust
  const SENIOR_AGE: u32 = 65;
  const LOYAL_MEMBER_YEARS: u32 = 3;
  const LARGE_ORDER_CENTS: u64 = 100_000;

  struct Customer {
      age: u32,
      member_years: u32,
  }

  fn is_eligible_for_discount(customer: &Customer, order_total_cents: u64) -> bool {
      let is_senior = customer.age >= SENIOR_AGE;
      let is_loyal_member = customer.member_years > LOYAL_MEMBER_YEARS;
      let is_large_order = order_total_cents > LARGE_ORDER_CENTS;

      is_senior && is_loyal_member && is_large_order
  }
  ```
+ 反例 : 將三項比較直接串在 `if` 條件中。

### CW-1.6 自我文件化與有效註解

+ `//` 註解應用於解釋 Why：業務規則、演算法取捨、規避外部 Bug 的原因。
+ 註解不應重複描述程式碼表面正在做的事。
+ `///` 文件註解應記錄簽章無法表達的契約，如前置條件、單位、`# Errors`、`# Panics` 與 `# Safety`；避免重述函式名稱與參數型別。
+ 註解掉的舊程式碼不屬於解釋 Why，應移除。
+ 理由 : 過時或與程式碼矛盾的註解比沒有註解更具誤導性。
+ 範例 :
  ```rust
  /// 金額以分為單位；不需付款時回傳 `None`。
  fn build_payment_request(order_id: u64, total_cents: u64) -> Option<String> {
      // 外部金流 API 收到金額為 0 的請求時會回傳錯誤，故 0 元訂單不送出付款請求
      if total_cents == 0 {
          return None;
      }
      Some(format!("order={order_id};amount={total_cents}"))
  }
  ```
+ 反例 : `// 將 retry_count 加 1`。

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 所有來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式，四項缺一不可。命令列引數與環境變數屬於使用者或設定的輸入，同樣須驗證。
+ 輸入違反前置條件時，必須立即以 `Err` 中止處理並回報明確錯誤；錯誤須指出欄位名稱與實際值或實際長度。
+ 未通過驗證的輸入不得進入內部狀態：須以 `TryFrom` 或 `FromStr` 將原始輸入轉換為欄位私有的領域型別，內部函式只接收領域型別。
+ 各項驗證的 Rust 寫法：
  - 型別 : 以 `str::parse` 轉換；整數之間以 `try_from` 轉換，不得以 `as` 轉換外部數值，`as` 會截斷或改變正負號而不回報錯誤。
  - 長度 : 解析或配置前先檢查。`str::len()` 為位元組數，字元數須以 `chars().count()` 計算；讀取串流須以 `Read::take` 限制上限。
  - 範圍 : 以 `RangeInclusive::contains` 檢查；浮點數另須以 `is_finite()` 排除 `NaN` 與無限大。
  - 格式 : 位元組轉字串以 `String::from_utf8` 或 `str::from_utf8` 驗證；不得以 `from_utf8_lossy` 取代無效內容後繼續處理。
+ 不得以 `unwrap_or`、`unwrap_or_default`、`clamp` 對已知欄位做猜測式修正。欄位未提供且規格定義預設值時，可套用預設值；欄位已提供但無效時必須失敗。
+ 寬容僅限可安全忽略的未知擴充欄位（AR-1）。
+ 外部輸入的錯誤不得以 `unwrap`、`expect` 或 panic 處理，須回傳可辨識的錯誤型別。
+ 理由 : 避免髒資料污染內部狀態。
+ 範例 :
  ```rust
  use std::error::Error;
  use std::fmt;
  use std::num::ParseIntError;
  use std::ops::RangeInclusive;
  use std::str::FromStr;
  use std::time::Duration;

  const TIMEOUT_FIELD: &str = "timeout_seconds";
  const MAX_TIMEOUT_TEXT_BYTES: usize = 3;
  const TIMEOUT_SECONDS_RANGE: RangeInclusive<u64> = 1..=300;

  #[derive(Debug)]
  enum ConfigError {
      TooLong { field: &'static str, length: usize },
      InvalidFormat { field: &'static str, value: String, source: ParseIntError },
      OutOfRange { field: &'static str, value: u64 },
  }

  impl fmt::Display for ConfigError {
      fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
          match self {
              Self::TooLong { field, length } => {
                  write!(formatter, "欄位 {field} 過長：{length} 位元組")
              }
              Self::InvalidFormat { field, value, .. } => {
                  write!(formatter, "欄位 {field} 不是有效的整數：{value:?}")
              }
              Self::OutOfRange { field, value } => {
                  write!(formatter, "欄位 {field} 超出允許範圍：{value}")
              }
          }
      }
  }

  impl Error for ConfigError {
      fn source(&self) -> Option<&(dyn Error + 'static)> {
          match self {
              Self::InvalidFormat { source, .. } => Some(source),
              Self::TooLong { .. } | Self::OutOfRange { .. } => None,
          }
      }
  }

  #[derive(Debug, Clone, Copy, PartialEq, Eq)]
  struct RequestTimeout(Duration);

  impl FromStr for RequestTimeout {
      type Err = ConfigError;

      fn from_str(text: &str) -> Result<Self, Self::Err> {
          if text.len() > MAX_TIMEOUT_TEXT_BYTES {
              return Err(ConfigError::TooLong { field: TIMEOUT_FIELD, length: text.len() });
          }
          let seconds = text.parse::<u64>().map_err(|source| ConfigError::InvalidFormat {
              field: TIMEOUT_FIELD,
              value: text.to_owned(),
              source,
          })?;
          if !TIMEOUT_SECONDS_RANGE.contains(&seconds) {
              return Err(ConfigError::OutOfRange { field: TIMEOUT_FIELD, value: seconds });
          }
          Ok(Self(Duration::from_secs(seconds)))
      }
  }
  ```
+ 反例 : `text.parse::<u64>().unwrap_or(30)`；`quantity.max(0)` 後繼續處理。

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ Rust 沒有例外；本條適用於 `Result` 的 `Err`，以及由 `JoinHandle::join`、`std::panic::catch_unwind` 取得的 panic。
+ 處理 `Err` 時，至少須記錄完整上下文日誌，或轉換為具備業務語意的領域錯誤向上傳遞。
+ 下列寫法在未記錄且未向上傳遞時屬吞沒異常，絕不使用：
  - `Err(_) => {}`，或只有 `if let Ok(value) = result` 而不處理 `Err`。
  - `let _ = fallible_call();`、`drop(fallible_call())` 或以陳述句 `fallible_call().ok();` 捨棄結果。
  - 以 `unwrap_or`、`unwrap_or_default`、`ok()`、`filter_map(Result::ok)` 或 `flatten()` 將 `Err` 變為預設值或略過。
+ 不得以 `#[allow(unused_must_use)]` 關閉未處理 `Result` 的警告。
+ 轉換錯誤時須保留原始錯誤，並由 `Error::source()` 回傳；原始錯誤不攜帶可用資訊或無法保存時（如持有鎖守衛的 `PoisonError`），須轉換為能指出原因的錯誤變體。
+ 跨模組邊界的錯誤型別須實作 `Debug`、`Display` 與 `std::error::Error`。
+ `Drop` 無法回傳錯誤：`BufWriter` 於釋放時會忽略寫出失敗，結束前必須明確呼叫 `flush()` 並處理結果；自訂 `Drop` 內的失敗須記錄日誌。
+ 標準函式庫沒有日誌機制，語言層面以 `eprintln!` 輸出；日誌框架的寫法由框架規約承接。
+ 理由 : 異常被吞沒後，錯誤狀況不再可見，程式會在錯誤狀態下繼續執行。
+ 範例 :
  ```rust
  use std::error::Error;
  use std::path::Path;
  use std::process::ExitCode;
  use std::{fmt, fs, io};

  #[derive(Debug)]
  struct SaveOrderError {
      order_id: u64,
      source: io::Error,
  }

  impl fmt::Display for SaveOrderError {
      fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
          write!(formatter, "訂單 {} 儲存失敗", self.order_id)
      }
  }

  impl Error for SaveOrderError {
      fn source(&self) -> Option<&(dyn Error + 'static)> {
          Some(&self.source)
      }
  }

  fn save_order(directory: &Path, order_id: u64, content: &str) -> Result<(), SaveOrderError> {
      let order_path = directory.join(format!("{order_id}.txt"));
      fs::write(order_path, content).map_err(|source| SaveOrderError { order_id, source })
  }

  fn report_outcome(outcome: Result<(), SaveOrderError>) -> ExitCode {
      match outcome {
          Ok(()) => ExitCode::SUCCESS,
          Err(error) => {
              eprintln!("{error}：{:?}", error.source);
              ExitCode::FAILURE
          }
      }
  }
  ```

### CW-5.3 不使用異常控制正常流程

+ Rust 的 panic 對應異常機制，應僅用於非預期的錯誤狀況，如程式內部不變條件被破壞。
+ 可預期的業務分支應以回傳型別表達：查無資料用 `Option<T>`；具有失敗原因用 `Result<T, E>`，並以 `enum` 逐一列出原因。
+ 呼叫端可據以處理的外部失敗（如檔案或網路 I/O）應以 `Result` 向上傳遞，不應轉為 panic。
+ 不應以 `panic!` 搭配 `catch_unwind` 實作業務分支；`panic = "abort"` 時 `catch_unwind` 不會攔截 panic。
+ 避免對可預期的 `None` 或 `Err` 使用 `unwrap`、`expect`；索引可能越界時應使用 `get`。`expect` 應僅用於程式邏輯已保證成立的情形，並於訊息說明成立的理由。
+ 理由 : 可預期的分支由回傳型別明確表達，panic 的出現即代表非預期的錯誤狀況。
+ 範例 :
  ```rust
  use std::collections::HashMap;

  #[derive(Debug, PartialEq, Eq)]
  enum ChargeError {
      UnknownUser,
      InsufficientBalance { shortage_cents: u64 },
  }

  fn find_balance(balances: &HashMap<u64, u64>, user_id: u64) -> Option<u64> {
      balances.get(&user_id).copied()
  }

  fn calculate_remaining_balance(
      balances: &HashMap<u64, u64>,
      user_id: u64,
      price_cents: u64,
  ) -> Result<u64, ChargeError> {
      let balance_cents = find_balance(balances, user_id).ok_or(ChargeError::UnknownUser)?;
      if price_cents > balance_cents {
          let shortage_cents = price_cents - balance_cents;
          return Err(ChargeError::InsufficientBalance { shortage_cents });
      }
      Ok(balance_cents - price_cents)
  }
  ```
+ 反例 : 查無使用者時 `panic!`，呼叫端再以 `catch_unwind` 轉為「建立新使用者」的分支。

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 檔案控制代碼、資料庫連線、網路 Socket 與互斥鎖等非記憶體資源，必須由擁有型別以 RAII 管理：取得資源即建立擁有者，離開作用域時由 `Drop` 釋放。
+ 自行取得的非記憶體資源（如暫存目錄、外部行程）須包裝為實作 `Drop` 的守衛型別；不得只依賴函式結尾的手動釋放。`std::process::Child` 釋放時不會終止或等待子行程，須以守衛型別確保呼叫 `wait()`。
+ 資源釋放必須在 `?` 提前返回與 panic 展開時仍獲得保證：
  - 不得以 `std::mem::forget`、`Box::leak` 或 `ManuallyDrop` 略過資源的釋放。
  - 持有資源時不得呼叫 `std::process::exit`，該函式不執行 `Drop`；結束碼須由 `main` 回傳 `ExitCode`。
  - `panic = "abort"` 不展開堆疊，也不執行 `Drop`；依賴 `Drop` 清理作業系統不會自動回收之資源的程式，不得採用該設定。
  - 持有資源的型別不得形成 `Rc` 或 `Arc` 的循環參照；反向參照須使用 `Weak`。
+ 守衛須綁定至具名變數，如 `let _guard = …`；`let _ = …` 會立即釋放。需要提前釋放時以 `drop(guard)` 或縮小區塊表達。
+ edition 2024 中，區塊結尾運算式的暫時值先於區域變數釋放；`if let` 條件的暫時值在進入 `else` 前釋放。依賴釋放順序時，須將守衛綁定至具名變數。
+ 理由 : 若釋放動作只存在於正常執行路徑，異常發生時釋放即被跳過，資源持續被佔用。
+ 範例 :
  ```rust
  use std::fs::{self, File};
  use std::io::{self, BufWriter, Write};
  use std::path::PathBuf;

  const LINES_FILE_NAME: &str = "lines.txt";

  struct ScratchDirectory {
      path: PathBuf,
  }

  impl ScratchDirectory {
      fn create(path: PathBuf) -> io::Result<Self> {
          fs::create_dir(&path)?;
          Ok(Self { path })
      }
  }

  impl Drop for ScratchDirectory {
      fn drop(&mut self) {
          if let Err(error) = fs::remove_dir_all(&self.path) {
              eprintln!("無法移除暫存目錄 {:?}：{error}", self.path);
          }
      }
  }

  fn write_lines(scratch: &ScratchDirectory, lines: &[String]) -> io::Result<()> {
      let file = File::create(scratch.path.join(LINES_FILE_NAME))?;
      let mut writer = BufWriter::new(file);
      for line in lines {
          writeln!(writer, "{line}")?;
      }
      // BufWriter 於釋放時會忽略寫出失敗，須在此取得結果
      writer.flush()
  }
  ```
+ 反例 : 建立暫存目錄後，於函式最後一行才呼叫 `fs::remove_dir_all`，中間任一個 `?` 提前返回即跳過清理。

### CW-5.5 併發安全與執行緒紀律

+ 避免多執行緒共享可變狀態；優先將資料的所有權移入執行緒，或以 `thread::scope` 借用互不重疊的切片，由 `join` 或通道彙整結果。
+ `Send` 與 `Sync` 使編譯器排除資料競爭，但不排除死鎖與邏輯上的競爭條件；避免以 `unsafe impl Send` 或 `unsafe impl Sync` 繞過檢查。
+ 避免 `static mut`；必須有全域可變狀態時，應使用 `Mutex`、`RwLock`、原子型別，或以 `OnceLock`、`LazyLock` 進行一次性初始化。
+ 理由 : 共享可變狀態是併發競爭的來源；不共享即無須以鎖協調。
+ 範例 :
  ```rust
  use std::num::NonZeroUsize;
  use std::thread;

  #[derive(Debug, PartialEq, Eq)]
  struct WorkerPanicked;

  fn sum_in_parallel(amounts: &[u64], worker_count: NonZeroUsize) -> Result<u64, WorkerPanicked> {
      let chunk_size = amounts.len().div_ceil(worker_count.get()).max(1);
      let outcomes: Vec<thread::Result<u64>> = thread::scope(|scope| {
          // 迭代器為惰性求值，先收集才能讓所有執行緒同時啟動
          let workers: Vec<_> = amounts
              .chunks(chunk_size)
              .map(|chunk| scope.spawn(move || chunk.iter().sum::<u64>()))
              .collect();
          workers.into_iter().map(|worker| worker.join()).collect()
      });

      // panic 的訊息與位置已由預設的 panic hook 輸出，此處只轉換為領域錯誤
      outcomes
          .into_iter()
          .map(|outcome| outcome.map_err(|_| WorkerPanicked))
          .sum()
  }
  ```
+ 反例 : 以 `Arc<Mutex<Vec<u64>>>` 讓各執行緒直接寫入同一個集合，而結果可由各執行緒各自累計後彙整。

#### 鎖的取得順序

+ 必須共享可變狀態時，所有程式路徑應以一致的順序取得鎖，以預防死鎖。
+ 取得順序應記錄於持有這些鎖的型別；同型別的多個鎖應依固定鍵值（如帳戶編號）排序後取得。
+ `std::sync::Mutex` 不可重入；同一執行緒持有鎖時應避免再次對同一把鎖呼叫 `lock()`，否則會死鎖或 panic。
+ 一併更新的資料應置於同一個 `Mutex<T>`，減少需要同時持有的鎖。

#### 臨界區範圍

+ 臨界區應縮小至最低限度，與共享狀態無關的計算移至鎖外；以區塊或 `drop(guard)` 結束鎖的持有。
+ 只需讀取時，應在鎖內複製所需的值，離開臨界區後再計算。
+ 避免在 `match`、`if let`、`while let` 或 `for` 的條件運算式中直接呼叫 `lock()`：`MutexGuard` 暫時值會存續至分支或迴圈本體結束。應先取出值並綁定至變數。

#### 持有鎖期間的 I/O（NON-NEGOTIABLE）

+ 絕不在持有 `MutexGuard`、`RwLockReadGuard` 或 `RwLockWriteGuard` 的期間執行耗時的外部網路 I/O；於 `async` 函式中，持有鎖時不得 `.await` 外部網路操作。
+ 必須在鎖外完成外部呼叫，取得結果後才進入臨界區更新共享狀態。
+ `lock()` 的 `PoisonError` 表示另一執行緒持有鎖時 panic，須依 CW-5.2 處理。
+ 理由 : 避免其他等待同一把鎖的執行緒因外部回應時間而停滯。
+ 範例 :
  ```rust
  use std::io;
  use std::sync::Mutex;

  #[derive(Debug, Clone, Copy, PartialEq)]
  struct ExchangeRate(f64);

  #[derive(Debug)]
  enum RefreshRateError {
      Fetch(io::Error),
      CachePoisoned,
  }

  fn refresh_rate(
      cache: &Mutex<ExchangeRate>,
      fetch_rate: impl FnOnce() -> io::Result<ExchangeRate>,
  ) -> Result<(), RefreshRateError> {
      let latest_rate = fetch_rate().map_err(RefreshRateError::Fetch)?;

      // PoisonError 持有鎖守衛，無法存入錯誤型別向上傳遞
      let mut cached_rate = cache.lock().map_err(|_| RefreshRateError::CachePoisoned)?;
      *cached_rate = latest_rate;
      Ok(())
  }
  ```
+ 反例 : 先呼叫 `cache.lock()`，再於持有守衛時呼叫 `fetch_rate()`。

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 進行任何結構重構前，必須先確保具備自動化單元測試保護網；缺少時須先補齊測試，再進行重構。
+ 重構必須以小步提交進行，每次提交前執行 `cargo test` 並確認通過。
+ 編譯通過不得視為測試保護網：型別與借用檢查不驗證業務結果。
+ 私有函式的單元測試置於同檔案的 `#[cfg(test)] mod tests`，可存取父模組的私有項目；`tests/` 目錄的整合測試只能使用公開介面。
+ 重構不得改變外部可觀察行為；對公開的 crate 介面，變更函式簽章、trait 限制、`enum` 變體或移除 `derive` 的 trait 皆屬外部可觀察的變更，不得作為重構提交。
+ 理由 : 自動化單元測試是驗證外部可觀察行為未改變的依據，小步提交使每一步的驗證範圍可控。
+ 範例 : 抽出 `is_free_shipping` 之前，先以測試固定門檻兩側的結果。
  ```rust
  const FREE_SHIPPING_CENTS: u64 = 50_000;
  const SHIPPING_FEE_CENTS: u64 = 800;

  fn is_free_shipping(subtotal_cents: u64) -> bool {
      subtotal_cents >= FREE_SHIPPING_CENTS
  }

  fn calculate_order_total(subtotal_cents: u64) -> u64 {
      if is_free_shipping(subtotal_cents) {
          return subtotal_cents;
      }
      subtotal_cents + SHIPPING_FEE_CENTS
  }

  #[cfg(test)]
  mod tests {
      use super::*;

      #[test]
      fn adds_shipping_fee_below_threshold() {
          let subtotal_cents = FREE_SHIPPING_CENTS - 1;

          let total_cents = calculate_order_total(subtotal_cents);

          assert_eq!(total_cents, subtotal_cents + SHIPPING_FEE_CENTS);
      }

      #[test]
      fn waives_shipping_fee_at_threshold() {
          let total_cents = calculate_order_total(FREE_SHIPPING_CENTS);

          assert_eq!(total_cents, FREE_SHIPPING_CENTS);
      }
  }
  ```
+ 反例 : 在無自動化測試的模組上一次改寫多個型別的結構，並以單一提交完成。

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

+ 撰寫程式時必須落實輸出編碼與注入防禦；通過 CW-5.1 驗證的資料仍受本條約束。
+ 輸出編碼 : 資料輸出至其他直譯情境前，須依該情境編碼。
  - `format!` 與 `Display` 只組合文字，不做任何情境編碼；輸出至 HTML、URL 或 JSON 前須先以該情境的編碼函式處理。
  - 外部文字輸出至終端機或純文字日誌時，須以 `{value:?}` 或 `str::escape_debug` 轉義換行與控制字元，避免偽造日誌列。
+ 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
  - 執行外部程式須以 `Command::new` 指定固定的程式，並以 `arg` 逐一傳入引數；不得以 `format!` 組成字串後交由 `sh -c` 或 `cmd /C` 執行。
  - 外部資料作為引數時，須避免以 `-` 開頭的值被解讀為選項：目標程式支援時，以選項值的形式傳入，或置於 `--` 之後。
  - 查詢敘述不得以 `format!` 或字串串接嵌入外部資料，須以參數繫結傳入；標準函式庫不含資料庫介面，繫結的寫法由框架規約承接。
+ 框架機制的寫法由框架規約承接。
+ 理由 : 未編碼的輸出與未隔離的外部資料會被當成程式碼或指令執行，造成注入與跨站腳本等漏洞。
+ 範例 : `escape_html` 適用於 HTML 文字節點與以引號包覆的屬性值，不適用於指令稿或 URL 情境。
  ```rust
  use std::io;
  use std::path::Path;
  use std::process::{Command, Output};

  fn escape_html(text: &str) -> String {
      text.chars()
          .fold(String::with_capacity(text.len()), |mut escaped, character| {
              match character {
                  '&' => escaped.push_str("&amp;"),
                  '<' => escaped.push_str("&lt;"),
                  '>' => escaped.push_str("&gt;"),
                  '"' => escaped.push_str("&quot;"),
                  '\'' => escaped.push_str("&#39;"),
                  other => escaped.push(other),
              }
              escaped
          })
  }

  fn render_comment(comment: &str) -> String {
      format!("<p>{}</p>", escape_html(comment))
  }

  fn search_log(keyword: &str, log_path: &Path) -> io::Result<Output> {
      Command::new("grep")
          .arg("--fixed-strings")
          // 關鍵字以 `-` 開頭時，須由 --regexp 接收才不會被解讀為選項
          .arg("--regexp")
          .arg(keyword)
          .arg("--")
          .arg(log_path)
          .output()
  }
  ```
+ 反例 : `Command::new("sh").arg("-c").arg(format!("grep {keyword} app.log"))`；`format!("SELECT * FROM users WHERE name = '{name}'")`。

## Governance

+ 效力 : 本指南依據所列憲章與知識文件展開；同一事項另有規約規範時，以規約為準；規約未規範的事項依本指南，本指南未規範的事項依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目與細則，規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離本指南中強度為應的要求時，須說明衝突與理由；標示為可選手法者與標為「實踐」的內容可自行取捨。
+ 知識來源 : 標為「實踐」的內容不構成要求；須成為要求時，先補入憲章，再重新生成本指南。
+ 修訂程序 : 修訂須經開發人員確認並以版本控管；所依據的憲章或知識文件修訂時，重新生成本指南，並重跑以本指南為基礎的規約與其後的程式撰寫。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其要求未經說明不偏離本指南；審查程式變更時，核對是否符合所選等級的要求，`NON-NEGOTIABLE` 條目須逐項確認。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄標準等級的適用範圍、四種程式設計範式與通用寫法。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。

**Version**: 1.0.1 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
