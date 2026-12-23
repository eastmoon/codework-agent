# Rust 語言範式指南（原型）

+ 依據 : 模組、元件與物件導向設計原理憲章, 防禦性編程、錯誤處理與資源安全原理憲章, 軟體設計原則與程式設計範式知識

## 適用等級

### 等級與用途

+ 等級 : 原型。
+ 用途 : 驗證想法與一次性腳本，以最直接的寫法完成功能。
+ 方向 : Rust 1.85（edition 2024）；範例只使用該版本支援的語法與標準函式庫。
+ 選用 : 同一次產出只指定一個等級，不同時指定其他等級的 Rust 語言範式指南；專案可存放多個等級。
+ 用語 : 「範式」章節中，除標示憲章條目編號的要求外，其餘皆為實踐描述，不具約束力；「安全底線」章節皆為要求，不因原型用途而放寬。

### 不採用的條目

+ 理由 : 程式生命週期短，結構與可讀性的投入難以回收。
+ 模組、元件與物件導向設計原理憲章 : SD-2.1、SD-2.2、SD-2.3、SD-2.5、SD-2.6、SD-2.10、SD-2.11。
+ 防禦性編程、錯誤處理與資源安全原理憲章 : CW-5.3，以及 CW-5.5 除細則「持有鎖期間的 I/O」以外的內容（避免共享可變狀態、鎖的取得順序、臨界區範圍）。
+ 其他憲章 : CW-1.1、CW-1.2、CW-1.3、CW-1.4、CW-1.5、CW-1.6、CW-2.1、CW-2.2、CW-2.3、CW-2.4、CW-3.4。

## 範式

Rust 為多範式語言，下列範式可在同一程式中並用。

### 命令式（Imperative）

以 `let mut`、迴圈與分支逐步改變狀態，是原型中最直接的寫法。

+ 可變狀態 :
  - 變數預設不可變，需要改寫時以 `let mut` 宣告；函式以 `&mut T` 參數改寫呼叫端的資料，同一時間只存在一個可變借用，由編譯器檢查。
  - 同名變數可用 `let` 重新宣告（shadowing），承接轉換後的值或型別，例如將字串轉為數字後沿用原名。
  - 借用關係使寫法變得複雜時，原型以 `clone()` 取得獨立的一份資料，換取較短的程式碼。
  - edition 2024 對 `static mut` 的參考預設視為編譯錯誤；程序層級的可變狀態改以 `static` 搭配 `Mutex` 或 `Atomic*` 型別表達。
+ 控制流程 :
  - `if`、`match` 與 `loop` 是表達式，可直接作為指派的值；`loop` 以 `break 值` 傳回結果。
  - `for` 走訪集合或範圍（`0..n`、`0..=n`），巢狀迴圈以標籤（`'outer:`）指定 `break` 與 `continue` 的對象。
  - `let ... else` 於不符合模式時提早離開。以 `&&` 串接 `let` 條件的 let chains 在 1.85 尚未穩定，改用巢狀 `if let` 或 `match`。
+ 整數運算 : 溢位在除錯建置預設引發 panic，在發行建置預設回繞；結果可能溢位時，以 `checked_add` 等方法取得 `Option`。
+ 程序抽象 : 重複的步驟以 `fn` 封裝；單檔腳本將函式與 `main` 放在同一檔案。
+ 執行模型 : 區域變數的值置於堆疊，`Vec`、`String`、`Box` 的內容置於堆積；離開作用域時依所有權自動釋放。

```rust
fn longest_run(values: &[i32]) -> usize {
    let mut longest = 0;
    let mut current = 0;
    let mut previous: Option<i32> = None;

    for &value in values {
        if previous == Some(value) {
            current += 1;
        } else {
            current = 1;
        }
        if current > longest {
            longest = current;
        }
        previous = Some(value);
    }

    longest
}

fn main() {
    println!("{}", longest_run(&[3, 3, 1, 1, 1, 2]));
}
```

依據 : 軟體設計原則與程式設計範式知識「命令式（Imperative）」

### 物件導向（Object-Oriented Programming, OOP）

以 `struct` 或 `enum` 保存狀態、`impl` 定義行為、`trait` 表達共通介面。

+ 封裝 : 欄位與方法預設為私有，可見範圍以模組為界；同一模組內的程式碼仍可存取私有欄位。單檔原型可直接存取欄位，需要維持不變條件的型別放入 `mod`，只以 `pub` 方法公開操作。
+ 繼承 : Rust 沒有類別繼承，替代寫法如下：
  - 共通行為寫為 `trait` 的預設方法，實作型別可沿用或覆寫。
  - 共通狀態以欄位持有另一個型別，再由方法轉呼叫（組合與委派）。
  - `trait Sub: Super` 表示實作 `Sub` 的型別同時實作 `Super`，不繼承欄位。1.85 尚未支援將 `&dyn Sub` 直接轉為 `&dyn Super`，需要時在 `Sub` 加入回傳 `&dyn Super` 的方法。
+ 多型 :
  - 動態分派 : `&dyn Trait` 與 `Box<dyn Trait>` 可將不同具體型別放入同一集合。
  - 參數多型 : 泛型 `T: Trait` 與 `impl Trait` 參數於編譯期決定具體型別。
  - 特設多型 : Rust 沒有函式多載，改為不同型別各自實作同一 `trait`，例如 `From`；運算子則實作 `std::ops` 的 `trait`。
  - 變體固定時，`enum` 搭配 `match` 比 `trait` 更直接，編譯器會檢查是否涵蓋所有變體。
+ 類別與原型 : 型別定義取代類別，慣例以關聯函式 `new` 或 `Default` 建立實例。Rust 沒有原型鏈，由既有實例產生新物件時，以 `Clone` 搭配結構更新語法 `..base` 表達。

#### SD-2.4 LSP（里氏替換原則）（NON-NEGOTIABLE）

+ 子型別必須能夠完全替換其父型別，且不得破壞程式原有的行為語意。Rust 中以 `trait` 對應父型別、實作該 `trait` 的型別對應子型別；編譯器只檢查方法簽章，不檢查行為語意。
+ 前置條件 : 實作不得比 `trait` 的契約限制更多輸入，例如契約接受任何字串時，不得對空字串 panic 或回傳契約未列的錯誤。
+ 後置條件 : 實作的回傳值與狀態變化必須符合契約的保證；覆寫預設方法時亦同。
+ 錯誤 : 實作只能回傳契約涵蓋的錯誤，不得在契約未載明的情況下 panic；因此不得以 `todo!()` 或 `unimplemented!()` 充當 `trait` 方法的實作。
+ 標準函式庫的 `trait` : 實作 `Eq`、`Hash`、`Ord` 等 `trait` 時，必須符合其文件載明的契約，例如相等的值必須產生相同的雜湊值；以 `#[derive]` 一併產生可取得一致的實作。
+ 落實方式 : 契約寫於 `trait` 的文件註解，載明前置條件、後置條件與錯誤。

```rust
use std::collections::HashMap;
use std::error::Error;
use std::fmt;

#[derive(Debug)]
enum StoreError {
    Full { capacity: usize },
}

impl fmt::Display for StoreError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Full { capacity } => write!(f, "儲存區已滿，容量為 {capacity}"),
        }
    }
}

impl Error for StoreError {}

/// 前置條件：`key` 與 `value` 接受任何字串。
/// 後置條件：`put` 回傳 `Ok` 後，`get` 以同一 `key` 取得剛寫入的值。
/// 錯誤：容量不足時回傳 `StoreError::Full`，既有內容不變；不 panic。
trait Store {
    fn put(&mut self, key: &str, value: &str) -> Result<(), StoreError>;
    fn get(&self, key: &str) -> Option<&str>;

    fn contains(&self, key: &str) -> bool {
        self.get(key).is_some()
    }
}

#[derive(Default)]
struct MemoryStore {
    items: HashMap<String, String>,
}

impl Store for MemoryStore {
    fn put(&mut self, key: &str, value: &str) -> Result<(), StoreError> {
        self.items.insert(key.to_owned(), value.to_owned());
        Ok(())
    }

    fn get(&self, key: &str) -> Option<&str> {
        self.items.get(key).map(String::as_str)
    }
}

// 以欄位持有 MemoryStore 並委派，取代繼承。
struct BoundedStore {
    inner: MemoryStore,
    capacity: usize,
}

impl Store for BoundedStore {
    fn put(&mut self, key: &str, value: &str) -> Result<(), StoreError> {
        if !self.inner.contains(key) && self.inner.items.len() >= self.capacity {
            return Err(StoreError::Full { capacity: self.capacity });
        }
        self.inner.put(key, value)
    }

    fn get(&self, key: &str) -> Option<&str> {
        self.inner.get(key)
    }
}

fn save_all(store: &mut dyn Store, entries: &[(&str, &str)]) -> Result<(), StoreError> {
    for (key, value) in entries {
        store.put(key, value)?;
    }
    Ok(())
}

fn main() -> Result<(), StoreError> {
    let mut memory = MemoryStore::default();
    let mut bounded = BoundedStore { inner: MemoryStore::default(), capacity: 2 };

    save_all(&mut memory, &[("a", "1"), ("b", "2")])?;
    save_all(&mut bounded, &[("a", "1"), ("b", "2")])?;
    println!("{} {}", memory.contains("a"), bounded.contains("b"));
    Ok(())
}
```

依據 : 軟體設計原則與程式設計範式知識「物件導向（Object-Oriented Programming, OOP）」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

### 函數式（Functional Programming, FP）

以迭代器與閉包描述資料轉換，計算結果由輸入決定。

+ 純函數 : 函式只以參數取得輸入、以回傳值交出結果；Rust 沒有標示純函數的語法，簽章中的 `&T` 與傳值參數可看出不改寫呼叫端資料，但不排除輸入輸出與內部可變性（`Cell`、`Mutex`）。
+ 不可變性 : `let` 繫結預設不可變；狀態變化以產生新值表達，結構更新語法 `..base` 補齊未變更的欄位。
+ 高階函數 :
  - 參數以 `impl Fn(A) -> B` 接收閉包；閉包會改寫捕獲的變數時用 `FnMut`，會消耗捕獲的變數時用 `FnOnce`。
  - 回傳閉包時以 `impl Fn` 作為回傳型別，並以 `move` 取得捕獲變數的所有權。
  - `map`、`filter`、`fold`、`sum` 等迭代器方法組成轉換管線，以 `collect` 收集結果。
+ 柯里化 : Rust 不會自動柯里化，以回傳閉包的函式固定部分參數。
+ 惰性求值 : 迭代器在被消費時才計算；未接上 `collect`、`for` 等消費端的管線不會執行。延遲初始化的靜態值使用 `std::sync::LazyLock`。
+ 回傳迭代器 : 以 `impl Iterator<Item = T>` 作為回傳型別；edition 2024 預設捕獲所有輸入的生命週期，需要限縮時以 `use<..>` 指明。
+ 遞迴 : Rust 不保證尾呼叫最佳化，深度隨資料量增加的遞迴改用迴圈或迭代器。
+ 無副作用 : 輸入輸出集中於 `main` 或外層函式，中間的計算只處理值。Rust 沒有通用的單子抽象，以 `Option` 與 `Result` 的 `map`、`and_then` 與 `?` 運算子串接可能缺值或失敗的步驟。
+ 適用要求 : SD-2.4（自行實作 `Iterator` 等 `trait` 時）。

```rust
#[derive(Debug, Clone)]
struct Reading {
    sensor: String,
    celsius: f64,
}

// 固定 threshold，回傳可重複使用的條件。
fn above(threshold: f64) -> impl Fn(&Reading) -> bool {
    move |reading| reading.celsius > threshold
}

fn with_offset(reading: &Reading, offset: f64) -> Reading {
    Reading {
        celsius: reading.celsius + offset,
        ..reading.clone()
    }
}

fn sensors_matching(readings: &[Reading], keep: impl Fn(&Reading) -> bool) -> Vec<String> {
    readings
        .iter()
        .filter(|&reading| keep(reading))
        .map(|reading| reading.sensor.clone())
        .collect()
}

fn main() {
    let raw = [
        Reading { sensor: "north".to_owned(), celsius: 21.5 },
        Reading { sensor: "south".to_owned(), celsius: 29.0 },
    ];
    let corrected: Vec<Reading> = raw.iter().map(|reading| with_offset(reading, 0.5)).collect();

    println!("{:?}", sensors_matching(&corrected, above(25.0)));
}
```

依據 : 軟體設計原則與程式設計範式知識「函數式（Functional Programming, FP）」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

### 響應式（Reactive）

Rust 標準函式庫沒有可觀察序列與排程器，以 `std::sync::mpsc` 通道搭配執行緒作為替代寫法。

+ 資料流 : 通道的 `Receiver<T>` 代表隨時間到達的元素；多種事件以 `enum` 作為元素型別。
+ 訂閱與推送 :
  - 生產端以 `send` 推送，消費端以 `for value in receiver` 等待並處理，無須輪詢。
  - 錯誤以 `Result<T, E>` 作為元素傳遞；所有傳送端被 drop 後，消費端的迴圈結束，作為完成訊號。
  - `Receiver` 只能有一個持有者；多個訂閱者各自建立通道，生產端走訪 `Vec<Sender<T>>` 逐一推送複製的元素。
+ 運算子組合 :
  - `receiver.iter()` 為迭代器，可接上 `map`、`filter`。
  - 合併（merge）以複製傳送端、寫入同一通道表達。
  - 去彈跳（debounce）以 `recv_timeout` 表達：期限內收到新元素就取代暫存值，逾時才送往下游。
+ 非同步事件傳播 : 各階段在自己的執行緒執行，由執行緒決定處理位置；`thread::scope` 於結束前等待其中所有執行緒完成。
+ 背壓 : `mpsc::sync_channel(n)` 的緩衝已滿時，`send` 會等待，藉此限制生產速度；`mpsc::channel()` 的緩衝沒有上限，不提供背壓。
+ 適用要求 : SD-2.4（以 `trait` 定義觀察者或自行實作 `Iterator` 時）。

```rust
use std::sync::mpsc;
use std::thread;

fn main() {
    // 緩衝大小為示範值。
    let (raw_tx, raw_rx) = mpsc::sync_channel::<i32>(2);
    let (scaled_tx, scaled_rx) = mpsc::sync_channel::<i32>(2);

    thread::scope(|scope| {
        scope.spawn(move || {
            for value in 1..=6 {
                if let Err(error) = raw_tx.send(value) {
                    eprintln!("階段=producer value={value} 傳送失敗: {error}");
                    return;
                }
            }
        });

        scope.spawn(move || {
            for value in raw_rx.iter().filter(|value| value % 2 == 0).map(|value| value * 10) {
                if let Err(error) = scaled_tx.send(value) {
                    eprintln!("階段=scale value={value} 傳送失敗: {error}");
                    return;
                }
            }
        });

        for value in scaled_rx {
            println!("{value}");
        }
    });
}
```

依據 : 軟體設計原則與程式設計範式知識「響應式（Reactive）」 × 模組、元件與物件導向設計原理憲章「SD-2.4 LSP（里氏替換原則）」

## 安全底線

本章節的要求出自防禦性編程、錯誤處理與資源安全原理憲章，原型同樣適用。

### CW-5.1 不信任外部輸入與快速失敗（NON-NEGOTIABLE）

+ 所有來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式；腳本的命令列參數、環境變數、標準輸入與檔案內容比照辦理。
+ 輸入違反前置條件時，必須立即中止執行並回報明確錯誤；未通過驗證的輸入不得進入內部狀態。
+ 驗證寫法 :
  - 型別 : 以 `str::parse::<T>()` 轉換文字，以 `T::try_from` 轉換數值；不得以 `as` 縮小外部數值的型別，`as` 會截斷或改變數值而不回報錯誤。
  - 長度 : `str::len()` 為位元組數，字元數以 `chars().count()` 計算；讀取檔案或串流時以 `Read::take` 限制讀取量。
  - 範圍 : 以 `(min..=max).contains(&value)` 檢查；`f64` 的 `parse` 接受 `NaN` 與 `inf`，此檢查會排除 `NaN`。
  - 格式 : 位元組以 `String::from_utf8` 轉為文字；不得以 `from_utf8_lossy` 取代無效內容後繼續，也不得以 `from_utf8_unchecked` 或 `transmute` 略過驗證。
  - 長度與範圍的上下限數值由規約決定。
+ 失敗寫法 :
  - 以 `Result` 與 `?` 將錯誤傳回 `main`，由 `main` 回傳 `Err` 結束程式；或以附說明的 `panic!`、`expect` 中止。錯誤訊息指出欄位名稱與不符的原因。
  - 邊界驗證不得使用不附說明的 `unwrap()`。
  - 不得以 `unwrap_or`、`unwrap_or_default` 或 `clamp` 將不合格的輸入改為其他值後繼續。
+ 未知欄位（AR-1） : 寬容僅限可安全忽略的未知擴充欄位；已知欄位違反型別、範圍或格式時，一律快速失敗，不得做猜測式修正。
+ 理由 : 避免髒資料污染內部狀態。

```rust
use std::error::Error;
use std::fs::File;
use std::io::Read;

// 上下限為示範值，實際數值由規約決定。
const MAX_CONFIG_BYTES: u64 = 4096;

struct Config {
    timeout_secs: u16,
    label: String,
}

fn parse_timeout(raw: &str) -> Result<u16, String> {
    let secs = raw
        .parse::<u16>()
        .map_err(|error| format!("timeout_secs 不是有效整數: {raw:?} ({error})"))?;
    if !(1..=300).contains(&secs) {
        return Err(format!("timeout_secs 須介於 1 與 300: {secs}"));
    }
    Ok(secs)
}

fn parse_label(raw: &str) -> Result<String, String> {
    if !(1..=32).contains(&raw.chars().count()) {
        return Err(format!("label 長度須介於 1 與 32: {raw:?}"));
    }
    if !raw.chars().all(|ch| ch.is_ascii_alphanumeric() || ch == '-') {
        return Err(format!("label 只能包含英數字與連字號: {raw:?}"));
    }
    Ok(raw.to_owned())
}

fn parse_config(text: &str) -> Result<Config, String> {
    let mut timeout_secs = None;
    let mut label = None;

    for line in text.lines().filter(|line| !line.trim().is_empty()) {
        let (key, value) = line
            .split_once('=')
            .ok_or_else(|| format!("設定行缺少 `=`: {line:?}"))?;
        match key.trim() {
            "timeout_secs" => timeout_secs = Some(parse_timeout(value.trim())?),
            "label" => label = Some(parse_label(value.trim())?),
            unknown => eprintln!("忽略未知欄位: {unknown:?}"),
        }
    }

    Ok(Config {
        timeout_secs: timeout_secs.ok_or("缺少欄位 timeout_secs")?,
        label: label.ok_or("缺少欄位 label")?,
    })
}

fn read_config(path: &str) -> Result<Config, Box<dyn Error>> {
    let file = File::open(path).map_err(|error| format!("無法開啟設定檔 {path:?}: {error}"))?;
    let mut text = String::new();
    // 多讀 1 位元組，用來判斷內容是否超過上限。
    file.take(MAX_CONFIG_BYTES + 1)
        .read_to_string(&mut text)
        .map_err(|error| format!("無法讀取設定檔 {path:?}: {error}"))?;
    if u64::try_from(text.len())? > MAX_CONFIG_BYTES {
        return Err(format!("設定檔 {path:?} 超過 {MAX_CONFIG_BYTES} 位元組").into());
    }
    Ok(parse_config(&text)?)
}

fn main() -> Result<(), Box<dyn Error>> {
    let path = std::env::args().nth(1).ok_or("缺少命令列參數：設定檔路徑")?;
    let config = read_config(&path)?;
    println!("{} {}", config.label, config.timeout_secs);
    Ok(())
}
```

### CW-5.2 禁止吞沒異常（NON-NEGOTIABLE）

+ 取得錯誤後，至少須記錄完整上下文日誌，或轉換為具備業務語意的領域錯誤向上傳遞；絕不留下空的錯誤分支。Rust 以 `Result` 的 `Err` 與 panic 對應異常。
+ 下列寫法丟棄錯誤，未另行記錄或傳遞時不得使用 :
  - `Err(_) => {}` 與 `if let Err(_) = result {}`。
  - `let _ = fallible();` 與 `fallible().ok();`。
  - 對 `Result` 使用 `unwrap_or`、`unwrap_or_default`，以預設值掩蓋失敗。
  - 對元素為 `Result` 的迭代器使用 `flatten()` 或 `filter_map(Result::ok)`；改以 `collect::<Result<Vec<_>, _>>()` 傳遞第一個錯誤。
+ 執行緒 : `JoinHandle::join` 的 `Err` 代表該執行緒 panic，必須處理；不得丟棄 `JoinHandle` 而使失敗無人得知。`catch_unwind` 的 `Err` 亦同。
+ 寫入緩衝 : `BufWriter` 在 drop 時會忽略寫出失敗，寫入完成後必須呼叫 `flush()` 並處理其結果。
+ 傳遞 : `?` 直接向上傳遞錯誤，不屬於吞沒；轉換錯誤時，以欄位保存原錯誤並由 `Error::source` 回傳。
+ 日誌 : 原型可用 `eprintln!` 記錄，內容包含操作名稱、相關識別碼與原錯誤。
+ 編譯檢查 : `#![deny(unused_must_use)]` 使未處理的 `Result` 成為編譯錯誤，但不涵蓋 `let _ =`。
+ 理由 : 異常被吞沒後，錯誤狀況不再可見，程式在錯誤狀態下繼續執行。

```rust
use std::error::Error;
use std::fmt;
use std::fs;
use std::io;
use std::path::Path;
use std::process::ExitCode;

#[derive(Debug)]
struct ReportSaveError {
    order_id: u32,
    source: io::Error,
}

impl fmt::Display for ReportSaveError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "訂單 {} 的報表儲存失敗", self.order_id)
    }
}

impl Error for ReportSaveError {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        Some(&self.source)
    }
}

fn save_report(dir: &Path, order_id: u32, body: &str) -> Result<(), ReportSaveError> {
    fs::write(dir.join(format!("{order_id}.txt")), body)
        .map_err(|source| ReportSaveError { order_id, source })
}

fn main() -> ExitCode {
    let dir = std::env::temp_dir();
    match save_report(&dir, 7, "paid") {
        Ok(()) => ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("操作=save_report {error}; 原因: {:?}", error.source());
            ExitCode::FAILURE
        }
    }
}
```

### CW-5.4 確定性資源管理（NON-NEGOTIABLE）

+ 檔案控制代碼、資料庫連線、網路 Socket 與互斥鎖等非記憶體資源，必須以 RAII 管理：由持有資源的值在離開作用域時執行 `Drop`，且在提早回傳與 panic 展開時仍會釋放。
+ 標準函式庫的 `File`、`TcpStream`、`MutexGuard` 已實作自動釋放；需要額外清理動作的資源（如暫存檔），必須包裝為實作 `Drop` 的型別，不得只在函式最後一行手動清理。
+ 繫結名稱 : 守衛以具名變數保存，例如 `let _guard = ...`；`let _ = ...` 不會保存該值，守衛會立即釋放。
+ 略過 `Drop` 的寫法 :
  - 不得對持有非記憶體資源的值使用 `mem::forget`、`Box::leak`，或使用未手動釋放的 `ManuallyDrop`。
  - `std::process::exit` 不執行 `Drop`，持有資源時不得呼叫；改由 `main` 回傳 `Result` 或 `ExitCode`。
  - 需要在 panic 時執行 `Drop` 清理的程式，不得在 `Cargo.toml` 的建置設定檔使用 `panic = "abort"`。
+ 子程序 : `Child` 被 drop 時不會終止或等待子程序；以 `Command::output()` 或 `Command::status()` 執行並等待，使用 `spawn()` 時必須確保所有路徑都呼叫 `wait()`。
+ 釋放失敗 : `Drop` 無法回傳錯誤，清理失敗時在 `drop` 中記錄；需要由呼叫端處理的失敗，在釋放前以明確的方法回報（見 CW-5.2）。
+ 理由 : 若釋放動作只存在於正常執行路徑，異常發生時釋放即被跳過，資源持續被佔用。

```rust
use std::env;
use std::fs::{self, File};
use std::io::{self, BufWriter, Write};
use std::path::PathBuf;

struct TempFile {
    path: PathBuf,
}

impl TempFile {
    fn create(path: PathBuf) -> io::Result<(Self, File)> {
        let file = File::create_new(&path)?;
        Ok((Self { path }, file))
    }
}

impl Drop for TempFile {
    fn drop(&mut self) {
        if let Err(error) = fs::remove_file(&self.path) {
            eprintln!("操作=remove_temp_file path={:?} 失敗: {error}", self.path);
        }
    }
}

// file 的所有權移入本函式，離開時自動關閉。
fn write_lines(file: File, lines: &[&str]) -> io::Result<()> {
    let mut writer = BufWriter::new(file);
    for line in lines {
        writeln!(writer, "{line}")?;
    }
    writer.flush()
}

fn main() -> io::Result<()> {
    let path = env::temp_dir().join(format!("prototype-{}.txt", std::process::id()));
    let (temp, file) = TempFile::create(path)?;

    // 任一步驟以 ? 提早回傳時，temp 仍會刪除暫存檔。
    write_lines(file, &["alpha", "beta"])?;
    println!("{}", fs::read_to_string(&temp.path)?);
    Ok(())
}
```

### CW-5.5 持有鎖期間的 I/O（NON-NEGOTIABLE）

+ 絕不在持有鎖的期間執行耗時的外部網路 I/O。本指南只採用 CW-5.5 的此項細則。
+ 判斷持有期間 : `MutexGuard`、`RwLockReadGuard` 與 `RwLockWriteGuard` 存活期間即為持有鎖的期間；守衛在離開作用域或呼叫 `drop(guard)` 時釋放。
+ 暫時值 : 守衛未繫結為變數時，存活期間取決於所在的敘述。`match`、`if let`、`while let` 與 `for` 標頭中取得的守衛，在主體執行期間仍然存活，主體中不得執行外部網路 I/O；先以 `let` 取出所需的值，使守衛在該敘述結束時釋放。edition 2024 只將 `if let` 的守衛提前至進入 `else` 前釋放。
+ `async` 函式 : 以 `.await` 等待外部網路 I/O 時同樣受此約束，守衛不得跨越該 `.await`。
+ 寫法 : 在鎖外完成網路呼叫與驗證，取得結果後才上鎖更新共享狀態。
+ 理由 : 避免其他等待同一把鎖的執行緒因外部回應時間而停滯。

```rust
// 守衛在 let 敘述結束時釋放，網路呼叫於鎖外執行。
loop {
    let next = queue.lock().expect("queue 鎖已中毒").pop();
    let Some(address) = next else { break };
    refresh(&cache, &address)?;
}
```

上列片段中的 `refresh` 可寫為：

```rust
use std::collections::HashMap;
use std::io::{self, BufRead, BufReader, Read};
use std::net::TcpStream;
use std::sync::Mutex;
use std::thread;
use std::time::Duration;

// 上限與逾時為示範值，實際數值由規約決定。
const MAX_BANNER_BYTES: u64 = 256;
const READ_TIMEOUT: Duration = Duration::from_secs(5);

fn fetch_banner(address: &str) -> io::Result<String> {
    let stream = TcpStream::connect(address)?;
    stream.set_read_timeout(Some(READ_TIMEOUT))?;

    let mut line = String::new();
    BufReader::new(stream).take(MAX_BANNER_BYTES).read_line(&mut line)?;

    let invalid = |reason: &str| {
        io::Error::new(io::ErrorKind::InvalidData, format!("{address} 的回應{reason}"))
    };
    let banner = line
        .strip_suffix('\n')
        .ok_or_else(|| invalid("超過長度上限或不完整"))?
        .trim_end_matches('\r');
    if banner.is_empty() || !banner.chars().all(|ch| ch.is_ascii_graphic() || ch == ' ') {
        return Err(invalid("為空或包含不允許的字元"));
    }
    Ok(banner.to_owned())
}

fn refresh(cache: &Mutex<HashMap<String, String>>, address: &str) -> io::Result<()> {
    let banner = fetch_banner(address)?;
    cache
        .lock()
        .expect("cache 鎖已中毒")
        .insert(address.to_owned(), banner);
    Ok(())
}

fn main() -> io::Result<()> {
    let cache = Mutex::new(HashMap::new());
    let shared = &cache;

    thread::scope(|scope| -> io::Result<()> {
        let first = scope.spawn(move || refresh(shared, "127.0.0.1:2525"));
        let second = scope.spawn(move || refresh(shared, "127.0.0.1:2526"));
        first.join().expect("refresh 執行緒 panic")?;
        second.join().expect("refresh 執行緒 panic")?;
        Ok(())
    })?;

    println!("{}", cache.lock().expect("cache 鎖已中毒").len());
    Ok(())
}
```

### CW-5.6 可驗證的重構循環（NON-NEGOTIABLE）

+ 進行任何結構重構前，必須先確保具備自動化單元測試保護網；目標程式碼缺少測試時，須先補齊並確認通過。
+ 重構必須以小步提交進行，每次提交前執行 `cargo test` 並確認通過。
+ 測試位置 : 單元測試寫於同一檔案的 `#[cfg(test)] mod tests`，以 `use super::*;` 引入目標，可直接測試私有函式；`src/main.rs` 中的函式同樣適用。
+ 編譯通過不得取代測試 : 型別與借用檢查不驗證計算結果是否維持不變。
+ 適用邊界 : 改變外部可觀察行為的變更不屬於重構；原型在不重構時，本條不要求預先補齊測試。
+ 理由 : 自動化單元測試是驗證外部可觀察行為未改變的依據，小步提交使每一步的驗證範圍可控。

```rust
// 重構 shipping_fee 的內部結構前，先以測試固定現有行為。
fn shipping_fee(weight_grams: u32) -> u32 {
    if weight_grams <= 1_000 {
        60
    } else if weight_grams <= 5_000 {
        100
    } else {
        160
    }
}

fn main() {
    println!("{}", shipping_fee(1_200));
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn fee_changes_only_above_each_weight_limit() {
        assert_eq!(shipping_fee(1_000), 60);
        assert_eq!(shipping_fee(1_001), 100);
        assert_eq!(shipping_fee(5_000), 100);
        assert_eq!(shipping_fee(5_001), 160);
    }
}
```

### CW-5.8 撰寫程式時的安全編碼（NON-NEGOTIABLE）

+ 撰寫程式時必須落實輸出編碼與注入防禦；資料已通過 CW-5.1 的驗證時，仍受本條約束。
+ 注入防禦 : 外部資料不得直接作為查詢或指令的一部分執行。
  - 外部指令 : 以 `Command::new("程式").arg(value)` 逐一傳入參數；不得以 `format!` 組成字串交給 `sh -c` 或 `cmd /C`。
  - 選項注入 : 外部資料可能以 `-` 開頭而被當成選項；目標程式支援時，在資料前加入 `--`。
  - 查詢 : 不得以 `format!`、`+` 或 `push_str` 將外部資料拼入 SQL 等查詢字串，必須以參數傳入。標準函式庫不含資料庫驅動，參數綁定的寫法由框架規約承接。
+ 輸出編碼 : 資料輸出至其他直譯情境前，須依該情境編碼。
  - HTML : 標準函式庫沒有 HTML 編碼函式；輸出至元素內容或以引號包住的屬性值前，須將 `&`、`<`、`>`、`"`、`'` 轉為字元參照。此編碼不適用於 `<script>` 內容與 URL。
  - 終端機與純文字日誌 : 以 `{value:?}` 輸出外部字串，將換行與控制字元轉為跳脫序列，使其不會偽造日誌行。
+ 理由 : 未編碼的輸出與未隔離的外部資料會被當成程式碼或指令執行，造成注入與跨站腳本等漏洞。

```rust
use std::error::Error;
use std::process::Command;

fn escape_html(text: &str) -> String {
    let mut escaped = String::with_capacity(text.len());
    for ch in text.chars() {
        match ch {
            '&' => escaped.push_str("&amp;"),
            '<' => escaped.push_str("&lt;"),
            '>' => escaped.push_str("&gt;"),
            '"' => escaped.push_str("&quot;"),
            '\'' => escaped.push_str("&#39;"),
            _ => escaped.push(ch),
        }
    }
    escaped
}

// 長度上限為示範值，實際數值由規約決定。
fn validate_file_name(raw: &str) -> Result<&str, String> {
    if !(1..=100).contains(&raw.len()) {
        return Err(format!("檔名長度須介於 1 與 100 位元組: {raw:?}"));
    }
    if !raw.chars().all(|ch| ch.is_ascii_alphanumeric() || "._-".contains(ch)) {
        return Err(format!("檔名包含不允許的字元: {raw:?}"));
    }
    Ok(raw)
}

fn recent_commits(file_name: &str) -> Result<String, Box<dyn Error>> {
    // file_name 是獨立的參數，不經過 shell；`--` 之後不再解析選項。
    let output = Command::new("git")
        .args(["log", "--oneline", "--max-count=5", "--"])
        .arg(file_name)
        .output()?;
    if !output.status.success() {
        return Err(format!("git log 失敗 ({}): {:?}", output.status, String::from_utf8(output.stderr)).into());
    }
    Ok(String::from_utf8(output.stdout)?)
}

fn main() -> Result<(), Box<dyn Error>> {
    let raw = std::env::args().nth(1).ok_or("缺少命令列參數：檔名")?;
    let commits = recent_commits(validate_file_name(&raw)?)?;
    println!("<pre>{}</pre>", escape_html(&commits));
    Ok(())
}
```

## Governance

+ 效力 : 本指南依「依據」行所列憲章展開；同一事項另有規約規範時，以規約為準；規約與本指南皆未規範的事項，依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的要求，規約僅能加嚴，不得放寬或覆寫。
+ 等級變更 : 程式不再屬於原型用途時，改為指定其他等級的指南，不與本指南同時指定。
+ 修訂 : 修訂本指南時，先修改指南描述或參考文件，再重新生成；依本指南展開的規約須隨之核對。以實踐寫入的內容須成為要求時，先補入憲章再重新生成。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約與審查程式碼時，核對是否符合 SD-2.4 與「安全底線」的所有要求；範式的實踐描述不作為審查不通過的依據。
+ 版本紀錄 :
  - 1.0.0 : 初版。
  - 1.0.1 : 澄清等級的選用以一次產出為單位，專案可存放多個等級；條目與要求不變。

**Version**: 1.0.1 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
