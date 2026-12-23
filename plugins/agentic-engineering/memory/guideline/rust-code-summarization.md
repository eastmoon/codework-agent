# Rust 程式摘要指南

+ 依據 : 抽象層級提升原理憲章, 資料流、狀態變遷與副作用追蹤原理憲章, 控制流簡化與邊界條件捕捉原理憲章, 設計模式與程式慣用法還原原理憲章, 結構化表達與事實忠實度原理憲章, 設計模式應用原理知識

## 抽象層級

### SM-1.1 從「How（語法操作）」轉向「What & Why（業務意圖）」

+ 強度 : 應
+ 鐵律 :
  - 摘要應直接提煉程式碼的領域目的，以業務意圖（What & Why）陳述程式碼所做的事。
  - 摘要應避免描述機械動作（How），例如綁定、借用、迭代、模式比對與寫入容器等語法操作。
+ Rust 辨識對象與表述 :

  | 辨識對象 | 避免的表述 | 應採用的表述 |
  | --- | --- | --- |
  | 迭代器鏈 `iter().filter(..).map(..).collect()` | 逐一轉述每個轉接器 | 整條鏈達成的結果，如「篩選出……並轉為……」 |
  | `HashMap`、`BTreeMap` 的 `entry(..).or_default()` 搭配 `push` 或 `+=` | 「取得項目，不存在則建立，再加入」 | 「依……分組」「依……累計」 |
  | `matches!`、`match` 對列舉變體的判斷 | 「比對是否為某變體」 | 變體代表的領域狀態 |
  | `clone()`、`as_ref()`、`as_deref()`、`into()`、`to_owned()`、`Box::new` | 逐一說明借用、複製與配置 | 不影響行為時略去；`into()` 改變資料形態時，依 SM-2.1 陳述 |
  | `for`、`while let`、`loop` | 「遍歷」「持續取出」 | 迴圈完成的工作與結束條件 |

+ 適用邊界 :
  - 本條約束陳述方式，不禁止提及具體的資料結構或語法元素；資料結構的選用屬於設計決策時，依 SM-1.2 的演算法與實作細節層陳述並說明目的。
  - 意圖的依據為程式碼的實際行為，見 SM-5.1。
+ 理由 : 描述機械動作只是把語法換成文字，閱讀者仍要自行由動作還原目的。
+ 範例 :
  ```rust
  use std::collections::HashMap;

  pub struct Loan {
      pub member_id: u32,
      pub due_day: u32,
      pub returned: bool,
  }

  pub fn overdue_loans_by_member(loans: Vec<Loan>, today: u32) -> HashMap<u32, Vec<Loan>> {
      let mut overdue: HashMap<u32, Vec<Loan>> = HashMap::new();
      for loan in loans {
          if !loan.returned && loan.due_day < today {
              overdue.entry(loan.member_id).or_default().push(loan);
          }
      }
      overdue
  }
  ```
  - 摘要 : 找出逾期未還的借閱，並依會員分組。
  - 資料形態 : 借閱清單 `Vec<Loan>`（取得所有權）→ 篩選尚未歸還且到期日早於今日者 → 會員編號對應借閱清單的 `HashMap<u32, Vec<Loan>>`。
  - 副作用 : 無，純粹的記憶體運算。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：無。
  - 隱含假設與邊界行為 :
    - 到期日等於今日者不算逾期（依據：`loan.due_day < today`）。
    - 假設 `due_day` 與 `today` 採用相同的起算日（依據：兩者直接比較，未轉換）。
    - 沒有逾期借閱的會員不出現在結果中（依據：僅在條件成立時建立項目）。
+ 反例 : 「宣告可變的 `HashMap`，以 `for` 走訪 `loans`，若 `returned` 為 `false` 且 `due_day` 小於 `today`，就以 `entry` 取得 `Vec` 並 `push`」；依序翻譯語法操作，未說明目的為找出逾期借閱。

### SM-1.2 分層金字塔摘要（Hierarchical Pyramidal Summarization）

+ 強度 : 應
+ 鐵律 :
  - 摘要應依閱讀者需求提供不同粒度的抽象視圖。
  - 摘要應由外而內逐層展開，避免略過外層直接陳述內層細節。
  - 各層應限於陳述該層定義的內容，避免將內層細節混入外層。
+ Rust 辨識對象與表述 : 由外而內依序為下列四層。

  | 層次 | 辨識對象 | 表述內容 |
  | --- | --- | --- |
  | 系統／模組層 | `mod` 的組成、`pub` 項目、`use` 引入的項目、以 trait 參數或欄位注入的相依 | 模組的角色、核心職責與外部相依 |
  | 介面／公開契約層 | 函式簽章、trait 定義、`Result` 與 `Option`、trait 約束、`unsafe fn` | 輸入、回傳值、前置與後置條件，以及所有權約定 |
  | 執行流程層 | 函式本體的階段、`match` 分支、`?` 的中止點、狀態欄位的更新 | 關鍵階段、決策分支與狀態轉換 |
  | 演算法與實作細節層 | 特殊容器的選用、`Vec::with_capacity`、`Cow`、位元壓縮、`unsafe` 區塊、變通寫法 | 選用的目的、最佳化的效果或所規避的問題 |

+ 細則 :
  - 契約層應說明參數的所有權約定：`T` 表述為「取得所有權，呼叫端不再持有」（`Copy` 型別除外），`&T` 表述為「借用讀取」，`&mut T` 表述為「可就地修改呼叫端的資料」；`&T` 是否真的不修改資料，依 SM-2.3 確認。
  - 契約層應說明 `Option` 為 `None` 與 `Result` 為 `Err` 各自代表的情形。
  - `unsafe fn` 要求呼叫端維持的條件，應列為前置條件。
+ 適用邊界 :
  - 展開到哪一層依閱讀者需求決定，不要求每份摘要涵蓋四層；展開時仍依由外而內的順序。
  - 演算法與實作細節層限於特殊的資料結構選用、效能最佳化技巧與變通寫法，不作為逐行描述實作的位置。
+ 理由 : 閱讀者先掌握模組的角色與對外承諾，再進入流程與細節，避免見樹不見林。
+ 範例 :
  ```rust
  pub struct Request {
      pub room_id: u32,
      pub slot: u32,
      pub attendees: u32,
  }

  pub struct Booking {
      pub code: u64,
      pub attendees: u32,
  }

  #[derive(Debug)]
  pub enum BookingError {
      NoAttendees,
      SlotTaken,
      Store(String),
  }

  pub trait BookingStore {
      fn is_taken(&self, room_id: u32, slot: u32) -> bool;
      fn insert(&mut self, booking: &Booking) -> Result<(), String>;
  }

  pub fn book_room(
      request: &Request,
      store: &mut impl BookingStore,
  ) -> Result<Booking, BookingError> {
      if request.attendees == 0 {
          return Err(BookingError::NoAttendees);
      }
      if store.is_taken(request.room_id, request.slot) {
          return Err(BookingError::SlotTaken);
      }
      let booking = Booking {
          code: (u64::from(request.room_id) << 32) | u64::from(request.slot),
          attendees: request.attendees,
      };
      store.insert(&booking).map_err(BookingError::Store)?;
      Ok(booking)
  }
  ```
  - 系統／模組層 : 負責將會議室預約申請轉為預約紀錄；對外相依為預約儲存區（`BookingStore`）。
  - 介面／公開契約層 : 借用讀取預約申請 `Request`，並以可變借用使用儲存區；成功時回傳預約紀錄 `Booking`，且儲存區的新增呼叫已回報成功；失敗時回傳 `BookingError`。
  - 執行流程層 :
    - 拒絕執行的條件 : 與會人數為 0 時回傳 `NoAttendees`；該時段已被占用時回傳 `SlotTaken`。
    - 主流程 : 1. 建立含預約代碼的預約紀錄。2. 將紀錄交給儲存區新增。3. 回傳該紀錄。
    - 〔副作用未確認〕呼叫 `store.insert` 新增預約；實際寫入對象與交易邊界取決於未提供的 `BookingStore` 實作。`store.is_taken` 是否有副作用同樣未確認。
    - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：上述兩種拒絕，以及儲存區新增失敗時的 `Store`，內含儲存區回報的訊息。
  - 演算法與實作細節層 : 將會議室編號置於高 32 位元、時段置於低 32 位元，合為單一 `u64` 預約代碼，使不同的會議室與時段組合不會得到相同代碼。
  - 隱含假設與邊界行為 : 假設檢查占用與新增之間沒有其他寫入者（依據：兩次呼叫分開進行，此函式未將兩者納入同一交易；儲存區是否另行防護未確認）。
+ 反例 : 摘要開頭即說明「將 `room_id` 左移 32 位元後與 `slot` 做位元或」，未交代模組的角色與對外契約。

### SM-1.3 語意分塊（Semantic Chunking）

+ 強度 : 應
+ 鐵律 :
  - 摘要應依高內聚原則，將連續的程式碼行切分為具備獨立子目標的邏輯區塊。
  - 摘要應以區塊為單位歸納，避免逐行對應。
  - 區塊名稱應陳述該區塊的子目標。
+ Rust 辨識對象與表述 :
  - 一條迭代器鏈只服務單一子目標時，應視為同一區塊；鏈中先後完成不同子目標時，應依子目標切分。
  - 以同名 `let` 遮蔽（Shadowing）逐步轉換同一份資料時，應依轉換的子目標歸為同一區塊，避免每次遮蔽各列一塊。
  - 區塊運算式 `let value = { .. };` 與為縮短借用或鎖定範圍而設的 `{ .. }`，為切分的線索；仍應依子目標判斷，不因出現大括號即切分。
  - 連續的 `?`、`let ... else` 與檢查用的 `if` 共同服務於驗證時，應歸為「輸入校驗」一類的區塊，內容依 SM-3.1 陳述。
+ 適用邊界 :
  - 切分依據為子目標的內聚程度，而非行數或語法結構。
  - 程式碼僅具單一子目標時，整段視為一個區塊。
  - 區塊內依 SM-1.1 陳述意圖；區塊序列即 SM-1.2 執行流程層的關鍵階段，呈現形式依 SM-5.3。
+ 理由 : 逐行對應使摘要與程式碼行綁定；以子目標歸納，每一段摘要才對應一個可理解的目標。
+ 範例 :
  ```rust
  use std::collections::BTreeMap;

  pub struct Score {
      pub student_id: u32,
      pub points: u32,
  }

  #[derive(Debug)]
  pub struct PointsOutOfRange {
      pub student_id: u32,
  }

  pub fn rank_students(scores: &[Score]) -> Result<Vec<(u32, u32)>, PointsOutOfRange> {
      if let Some(invalid) = scores.iter().find(|score| score.points > 100) {
          return Err(PointsOutOfRange { student_id: invalid.student_id });
      }

      let mut totals: BTreeMap<u32, u32> = BTreeMap::new();
      for score in scores {
          *totals.entry(score.student_id).or_default() += score.points;
      }

      let mut ranking: Vec<(u32, u32)> = totals.into_iter().collect();
      ranking.sort_by(|left, right| right.1.cmp(&left.1));
      Ok(ranking)
  }
  ```
  - 摘要 : 將成績清單 `&[Score]` 彙整為依總分由高至低排列的學生名次 `Vec<(u32, u32)>`，每項為學生編號與總分。
  - 1. 輸入校驗（拒絕執行的條件） : 任一筆分數超過 100 時，回傳 `PointsOutOfRange`，內含第一筆超出範圍的學生編號。
  - 2. 依學生累計總分。
  - 3. 依總分由高至低排名。
  - 副作用 : 無，純粹的記憶體運算。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：`PointsOutOfRange`；總分超出 `u32` 上限時，溢位檢查啟用則 panic。
  - 隱含假設與邊界行為 :
    - 總分相同時依學生編號由小至大排列（依據：`BTreeMap` 依鍵排序，`sort_by` 為穩定排序）。
    - 假設總分不超出 `u32` 上限；溢位檢查未啟用時，超出部分會環繞（依據：累計使用 `+=`）。
    - 空清單回傳空的名次（依據：未另行檢查）。
+ 反例 : 「第 1 行尋找大於 100 的分數；第 2 行回傳錯誤；第 3 行建立 `BTreeMap`；第 4 行開始迴圈……」；依程式碼行逐句對應。

## 資料流與副作用

### SM-2.1 輸入－轉換－輸出映射（IPO, Input-Process-Output Mapping）

+ 強度 : 應
+ 鐵律 :
  - 摘要應明確標示核心資料結構從進入函式到離開函式的形態演變，依序呈現輸入形態、轉換步驟與輸出形態。
  - 摘要應以具體的型別或結構名稱指稱各階段的資料，避免僅以「資料」「結果」等泛稱帶過；業務術語與型別名稱並列的方式見 SM-5.2。
  - 摘要應優先追蹤核心資料結構，避免逐一羅列不影響形態演變的輔助變數。
+ Rust 辨識對象與表述 :

  | 階段 | 辨識對象 | 表述方式 |
  | --- | --- | --- |
  | 輸入形態 | 參數型別 `T`、`&T`、`&mut T`、`&str`、`&[T]`、`impl Iterator<Item = T>`、`self` | 標示來源、型別與所有權約定 |
  | 轉換步驟 | `From`／`Into`、`TryFrom`／`TryInto`、`FromStr` 的 `parse`、`map`、`filter`、`fold`、`collect`、`zip` | 依執行順序標示改變形態或內容的處理；可能失敗的轉換標示失敗時的去向 |
  | 輸出形態 | 回傳型別、`Result<T, E>` 的 `T`、經 `&mut` 參數交付的資料、`impl Iterator` | 標示離開時的結構；形態未變時，寫明形態不變並說明內容的變化 |

+ 細則 :
  - `collect()` 的目標型別由標註或推斷決定，應寫出實際的目標型別；目標為 `Result<Vec<T>, E>` 時，應說明遇到第一個錯誤即停止。
  - 迭代器轉接器為惰性求值，回傳 `impl Iterator` 的函式應說明轉換於呼叫端取用時才執行。
  - 經 `&mut` 參數交付的輸出，必須另依 SM-2.3 標註。
+ 適用邊界 :
  - 適用於以資料轉換為職責的函式與方法；計數器、索引等輔助變數不在此列。
  - 函式僅委派呼叫而未改變資料形態時，簡述委派對象即可；被委派的函式產生副作用時，仍必須依 SM-2.3 標註。
+ 理由 : 標示形態演變，讀者才能判斷函式的職責與介面。
+ 範例 :
  ```rust
  use std::num::ParseIntError;

  pub struct StockEntry {
      pub sku: String,
      pub units: u64,
  }

  #[derive(Debug)]
  pub enum ParseEntryError {
      MissingField,
      InvalidNumber(ParseIntError),
  }

  impl From<ParseIntError> for ParseEntryError {
      fn from(error: ParseIntError) -> Self {
          Self::InvalidNumber(error)
      }
  }

  pub fn parse_entry(raw: &str) -> Result<StockEntry, ParseEntryError> {
      let mut fields = raw.split(',').map(str::trim);
      let (Some(sku), Some(boxes), Some(units_per_box)) =
          (fields.next(), fields.next(), fields.next())
      else {
          return Err(ParseEntryError::MissingField);
      };
      let boxes: u64 = boxes.parse()?;
      let units_per_box: u64 = units_per_box.parse()?;
      Ok(StockEntry {
          sku: sku.to_uppercase(),
          units: boxes * units_per_box,
      })
  }
  ```
  - 摘要 : 將一行逗號分隔的庫存文字轉換為庫存紀錄 `StockEntry`。
  - 拒絕執行的條件 : 欄位少於三個時回傳 `MissingField`；箱數或每箱件數不是合法的 `u64` 時回傳 `InvalidNumber`。
  - 主流程（資料形態） :
    1. 輸入 : 借用的文字 `&str`，依序為品項代碼（`sku`）、箱數、每箱件數。
    2. 轉換 : 去除各欄位前後空白，將箱數與每箱件數解析為數值，品項代碼轉為大寫，兩數相乘得到總件數。
    3. 輸出 : `StockEntry`，含大寫的品項代碼與總件數。
  - 副作用 : 無，純粹的記憶體運算。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：`MissingField`、`InvalidNumber`（內含原始的 `ParseIntError`）；總件數溢位時，溢位檢查啟用則 panic。
  - 隱含假設與邊界行為 :
    - 第四個以後的欄位被靜默忽略（依據：只取用前三個欄位）。
    - 品項代碼可為空字串（依據：未檢查 `sku` 的內容）。
    - 假設總件數不超出 `u64` 上限；溢位檢查未啟用時會環繞（依據：使用 `*` 相乘）。
+ 反例 : 「切割字串後呼叫兩次 `parse()`，最後回傳結果」；僅列出呼叫順序，未說明由 `&str` 演變為 `StockEntry`。

### SM-2.2 狀態變遷顯性化（Explicit State Transition Extraction）

+ 強度 : 應
+ 鐵律 :
  - 程式碼透過列舉、布林旗標或欄位更新推進業務生命週期時，摘要應還原為明確的狀態轉移描述。
  - 每一則描述應包含起始狀態、觸發條件與目標狀態；轉移伴隨動作時，應一併標示。
  - 摘要應以狀態轉移陳述生命週期的推進，避免逐行複述旗標與欄位的賦值過程。
+ Rust 辨識對象與表述 :

  | 辨識對象 | 表述方式 |
  | --- | --- |
  | 列舉狀態欄位與 `match (state, event)` | 以變體名稱作為狀態，每個分支還原為一則轉移；變體攜帶的資料列為狀態的一部分 |
  | `mem::replace(&mut self.state, ..)`、`mem::take` | 說明取出原狀態後寫入的目標狀態；暫時放入的占位值於函式結束前被取代時，不列為業務狀態 |
  | 型別狀態（Typestate），如 `fn submit(self) -> Order<Submitted>` | 以型別參數作為狀態；說明轉移消耗原值，原狀態的值不可再使用 |
  | 多個 `bool` 欄位、`Option` 欄位由 `None` 變為 `Some`、計數欄位 | 以欄位組合描述狀態，如「`paid_at` 有值」 |
  | `AtomicBool`、`AtomicU8` 等原子型別保存的狀態 | 以 `store`、`compare_exchange` 寫入的值還原轉移；`compare_exchange` 失敗的分支列為未轉移 |

+ 細則 :
  - 條件成立時維持原狀態的情形，應與發生轉移的情形一併列出；萬用分支 `_ =>` 涵蓋的組合，應說明其處理方式。
  - 達到上限、超時等終止條件，應標示其轉入的目標狀態。
  - 轉移伴隨的動作屬於外部狀態變更時，必須依 SM-2.3 顯著標註；以 `&mut self` 或內部可變性更新狀態欄位，本身即屬就地修改。
  - 程式碼未以列舉或常數定義狀態名稱時，應以旗標或欄位的組合描述，避免自行命名程式碼中不存在的狀態。
  - 狀態轉移以表格呈現，見 SM-5.3。
+ 適用邊界 : 單一旗標僅控制一次性分支、未構成生命週期推進時，不適用本條。
+ 理由 : 還原為狀態轉移後，讀者才能檢視生命週期的完整路徑與終止條件。
+ 範例 :
  ```rust
  #[derive(Clone, Copy)]
  enum ArticleState {
      Draft,
      InReview { approvals: u8 },
      Published,
  }

  pub enum ArticleEvent {
      Submit,
      Approve,
      Reject,
  }

  pub trait Subscribers {
      fn notify_published(&self, article_id: u64);
  }

  const REQUIRED_APPROVALS: u8 = 2;

  pub struct Article {
      id: u64,
      state: ArticleState,
  }

  impl Article {
      pub fn new(id: u64) -> Self {
          Self { id, state: ArticleState::Draft }
      }

      pub fn apply(&mut self, event: ArticleEvent, subscribers: &impl Subscribers) {
          self.state = match (self.state, event) {
              (ArticleState::Draft, ArticleEvent::Submit) => ArticleState::InReview { approvals: 0 },
              (ArticleState::InReview { approvals }, ArticleEvent::Approve)
                  if approvals + 1 < REQUIRED_APPROVALS =>
              {
                  ArticleState::InReview { approvals: approvals + 1 }
              }
              (ArticleState::InReview { .. }, ArticleEvent::Approve) => {
                  subscribers.notify_published(self.id);
                  ArticleState::Published
              }
              (ArticleState::InReview { .. }, ArticleEvent::Reject) => ArticleState::Draft,
              (current, _) => current,
          };
      }
  }
  ```
  - 摘要 : 新文章以草稿建立，`apply` 依事件推進文章的審核生命週期，累計兩次核准後發布。

    | 起始狀態 | 觸發條件 | 目標狀態 | 伴隨動作 |
    | --- | --- | --- | --- |
    | 草稿 `Draft` | 送審 `Submit` | 審核中 `InReview`，核准數 0 | 無 |
    | 審核中 `InReview` | 核准 `Approve`，加計本次後未達 2 次 | 維持審核中，核准數加一 | 無 |
    | 審核中 `InReview` | 核准 `Approve`，加計本次後達 2 次 | 已發布 `Published` | 〔副作用未確認〕呼叫發布通知 |
    | 審核中 `InReview` | 退回 `Reject` | 草稿 `Draft` | 無 |
    | 其他組合 | 任一其餘事件 | 維持原狀態 | 無 |

  - 〔副作用〕`apply` 就地修改文章的狀態欄位 `state`。
  - 〔副作用未確認〕達到核准數時呼叫 `notify_published`；實作未提供，是否對外發送無法確認。
  - 失敗反應 : 降級處理：不適用於目前狀態的事件被靜默忽略；重試或補償：無；向上傳遞：無回傳錯誤，`notify_published` 是否 panic 未確認。
  - 隱含假設與邊界行為 :
    - 退回後核准數不保留，重新送審由 0 起算（依據：`Draft` 不攜帶核准數，`Submit` 固定設為 0）。
    - 通知於狀態寫入之前呼叫（依據：呼叫位於指派完成前的分支內）。
    - 不檢查兩次核准是否來自不同審核者（依據：`Approve` 不攜帶審核者資訊）。
+ 反例 : 「將 `approvals` 加一，若小於 2 就寫回 `state`，否則呼叫 `notify_published` 並把 `state` 設為 `Published`」；逐行複述賦值，且遺漏退回與維持原狀態的情形。

### SM-2.3 副作用與純粹性隔離（Side-Effect Isolation）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 合併條目 : SM-2.3、SM-5.1 的隱藏狀態修改、SM-5.4 的副作用無法確認情形。
+ 鐵律 :
  - 摘要必須嚴格區分純粹的記憶體運算與對外部世界產生的副作用（Side Effects）。
  - 摘要必須顯著標註所有外部狀態變更，不得遺漏，也不得混入一般步驟敘述而不加區辨；隱藏於 `&self` 方法、`Drop` 或被呼叫函式中的狀態修改亦同。
  - 未產生外部狀態變更的運算，不得標註為副作用。
  - 無法確認被呼叫的函式是否產生副作用時，必須標示為未確認並指出原因，不得標示為純粹運算。
+ 標註方式 : 外部狀態變更必須以獨立項目列出，並以 `〔副作用〕` 開頭；無法確認者以 `〔副作用未確認〕` 開頭；確認沒有時寫明「無，純粹的記憶體運算」。
+ Rust 辨識對象與表述 : 下列類別為必須標註的最低範圍。

  | 類別 | 辨識對象 | 表述方式 |
  | --- | --- | --- |
  | 資料庫寫入、更新、刪除 | 標準函式庫不含資料庫存取，經由 trait 方法或型別的方法呼叫 | 標示寫入對象與交易邊界：交易的開始、`commit` 的位置，以及以 `?` 提早離開時是否回滾；回滾由 `Drop` 執行而其實作未提供時，標示為未確認 |
  | 外部 API 與網路 | `std::net` 的 `TcpStream`、`UdpSocket`、用戶端 trait 的方法 | 標示對象與送出的內容 |
  | 訊息傳遞 | 訊息佇列用戶端的發布呼叫、`mpsc::Sender::send` | 標示送出的訊息；`mpsc` 註明為程序內跨執行緒傳遞 |
  | 檔案 I/O | `std::fs`、`File`、`OpenOptions`、`BufWriter`、`Read`、`Write` | 標示路徑與讀取、覆寫或附加；`File::create` 與 `fs::write` 會清空既有內容 |
  | 標準輸出入與子程序 | `println!`、`eprintln!`、`io::stdin`、`std::process::Command` | 標示輸出或執行的對象；屬於日誌者依 SM-4.3 另行區隔，仍須標註 |
  | 全域變數與快取 | `static` 搭配 `Mutex`、`RwLock`、原子型別、`OnceLock`、`LazyLock`、`thread_local!`、`static mut`、`std::env::set_var` | 標示被修改的全域狀態 |
  | 傳入參考的就地修改 | `&mut T` 參數、`&mut self`、`mem::take`、`mem::swap`、`Vec::sort`、`retain`、`drain` | 標示被修改的物件與欄位 |
  | 內部可變性 | `&self` 或 `&T` 之內的 `Cell`、`RefCell`、`Mutex`、`RwLock`、原子型別 | 標示被修改的內容，並註明簽章未顯示此修改 |
  | 裸指標寫入 | `unsafe` 區塊內的 `*ptr = ..`、`ptr::write` | 標示寫入的對象；指標來源不明時標示為未確認 |

+ 細則 :
  - `&T` 參數與 `&self` 不得直接視為唯讀，必須確認所含型別是否具內部可變性。
  - 以值取得的參數（`mut items: Vec<T>`）在函式內修改後回傳，屬於純粹的記憶體運算；該值內含 `Arc<Mutex<T>>`、`&mut T`、`File` 等可觸及外部狀態的型別時，經由它們的修改仍必須標註。
  - 函式內部建立且未傳出的區域物件，其修改不得標註為副作用。
  - 區域值離開範圍時會執行 `Drop`；自訂 `Drop` 或 `BufWriter` 等型別於此時產生的外部狀態變更必須標註，並註明發生於離開範圍時。
  - `async fn` 與 `async` 區塊回傳的 `Future` 未被輪詢前不執行；摘要必須說明副作用於 `.await` 或輪詢時發生，建立而未輪詢者不得描述為已執行。
  - 惰性迭代器的閉包含副作用時，必須說明於取用時才發生。
  - 讀取時間（`SystemTime::now`、`Instant::now`）與環境變數不變更外部狀態，不得標註為副作用，但須說明輸出取決於該外部輸入。
+ 適用邊界 : 適用於摘要涵蓋的所有函式與程式區塊，不因副作用的規模或發生頻率而豁免；經由被呼叫函式間接發生者同樣必須標註。
+ 理由 : 未標註時，讀者會將有副作用的函式誤判為可安全重複呼叫或任意調整順序的純粹運算。
+ 範例 :
  ```rust
  use std::fs;
  use std::io;
  use std::path::Path;
  use std::sync::atomic::{AtomicU64, Ordering};

  static EXPORT_COUNT: AtomicU64 = AtomicU64::new(0);

  pub struct Reading {
      pub sensor: String,
      pub value: i64,
  }

  pub fn export_calibrated(readings: &mut [Reading], offset: i64, path: &Path) -> io::Result<usize> {
      for reading in readings.iter_mut() {
          reading.value += offset;
      }
      let report: String = readings
          .iter()
          .map(|reading| format!("{},{}\n", reading.sensor, reading.value))
          .collect();
      fs::write(path, report)?;
      EXPORT_COUNT.fetch_add(1, Ordering::Relaxed);
      Ok(readings.len())
  }
  ```
  - 摘要 : 以偏移量校正感測讀數，匯出為逗號分隔的文字檔，並回傳匯出筆數。
  - 主流程 : 1. 將每筆讀數加上偏移量。2. 將讀數清單 `[Reading]` 組成文字 `String`，每筆一行，依序為感測器名稱與校正後的值（純粹的記憶體運算）。3. 寫入檔案。4. 累計匯出次數，回傳筆數 `usize`。
  - 〔副作用〕就地修改呼叫端傳入的 `readings`，每筆 `value` 改為校正後的值。
  - 〔副作用〕將 `path` 的檔案內容整份覆寫，檔案不存在時建立。
  - 〔副作用〕檔案寫入成功後，全域計數 `EXPORT_COUNT` 加一。
  - 失敗反應 : 降級處理：無；重試或補償：無，檔案寫入失敗時，讀數已完成的校正不會還原；向上傳遞：檔案寫入失敗的 `io::Error`；校正溢位時，溢位檢查啟用則 panic。
  - 隱含假設與邊界行為 :
    - 失敗後以同一份讀數重試，偏移量會重複套用（依據：校正先於寫入且就地修改）。
    - 感測器名稱含逗號或換行時，輸出的欄位會錯位（依據：`format!` 未跳脫字元）。
    - 假設校正後的值不超出 `i64` 範圍；溢位檢查未啟用時會環繞（依據：使用 `+=`）。
+ 反例 :
  - 「校正讀數並匯出檔案」；未標註就地修改、檔案覆寫與全域計數。
  - 「方法接收 `&self`，因此不修改任何狀態」；未確認內部可變性。

## 控制流與邊界條件

### SM-3.1 守衛條件與主路徑分離（Guard Clauses vs. Happy Path Separation）

+ 強度 : 應
+ 鐵律 :
  - 摘要函式時，應先歸納函式開頭的早返回（Early Return）與前置驗證條件，整理為「拒絕執行的條件」。
  - 應於拒絕執行的條件之後，集中描述核心業務主流程（Happy Path）。
  - 不應依原始程式碼的巢狀分支層次逐層轉述，避免將前置驗證穿插於主流程敘述之中。
+ Rust 辨識對象與表述 :

  | 辨識對象 | 表述方式 |
  | --- | --- |
  | `if cond { return Err(..); }`、`if cond { return None; }` | 「……時回傳某錯誤」「……時回傳 `None`」 |
  | `let Some(x) = value else { .. };` | 模式不符合時的結果，如「缺少……時回傳……」 |
  | `value.ok_or(E)?`、`validate(..)?` | 「缺少……時」「驗證未通過時」回傳的錯誤；`?` 經 `From` 轉換時寫出轉換後的錯誤 |
  | 以 `if let Some(x) = value { 主流程 }` 或 `match` 的 `Ok` 分支包覆主流程 | 將外層條件反轉為拒絕執行的條件 |
  | `assert!`、`assert_eq!` | 「不符合……時 panic」 |
  | `debug_assert!` | 只在啟用除錯斷言的建置中檢查；不列為拒絕執行的條件，依 SM-3.4 列為隱含假設 |

+ 細則 :
  - 每一條拒絕執行的條件應寫出觸發條件與對應的結果（返回值、回傳的錯誤、panic 或直接結束）；結果的失敗語意必須依 SM-3.3 解讀。
  - 外層條件包覆主流程時，應將外層條件反轉為對應的拒絕執行條件後再歸納。
  - 主流程應依執行順序以業務步驟陳述，不應再夾帶已歸納的前置驗證。
  - 由型別保證的條件，如 `&T` 不為空、`NonZeroU32` 不為零，不應列為拒絕執行的條件。
+ 適用邊界 :
  - 主流程中依業務狀態分派的分支（如依配送區域以 `match` 選擇費率）屬於主流程，不應歸為拒絕執行的條件。
  - 主流程中途以 `?` 傳遞的失敗不是前置驗證，依 SM-3.3 陳述。
  - 函式不含任何前置驗證時，直接描述主流程，不另列拒絕執行的條件。
+ 理由 : 「何時不執行」與「執行時做什麼」分開後，可分別閱讀。
+ 範例 :
  ```rust
  pub enum Zone {
      Domestic,
      Overseas,
  }

  pub struct Parcel {
      pub weight_grams: u32,
      pub zone: Option<Zone>,
  }

  #[derive(Debug)]
  pub enum QuoteError {
      ZeroWeight,
      UnknownZone,
  }

  pub fn quote_shipping(parcel: &Parcel) -> Result<u32, QuoteError> {
      if parcel.weight_grams > 0 {
          let Some(zone) = &parcel.zone else {
              return Err(QuoteError::UnknownZone);
          };
          let base_fee = match zone {
              Zone::Domestic => 80,
              Zone::Overseas => 300,
          };
          Ok(base_fee + parcel.weight_grams.div_ceil(1000) * 20)
      } else {
          Err(QuoteError::ZeroWeight)
      }
  }
  ```
  - 摘要 : 由包裹 `Parcel` 的重量與配送區域計算運費 `u32`。
  - 拒絕執行的條件 : 重量為 0 時回傳 `ZeroWeight`；未指定配送區域時回傳 `UnknownZone`。
  - 主流程 : 1. 依配送區域決定基本運費，國內為 80，海外為 300。2. 重量以每 1000 公克為一級距，每級距加收 20。3. 回傳基本運費與級距費用的合計。
  - 副作用 : 無，純粹的記憶體運算。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：`ZeroWeight`、`UnknownZone`。
  - 隱含假設與邊界行為 : 未滿 1000 公克的部分以一個級距計算（依據：`div_ceil(1000)`）。
  - 推測邊界 : 80、300 與 20 未以常數命名，幣別與單位無法從當前程式碼確認。
+ 反例 : 「若重量大於 0，則檢查是否有配送區域；若有，再判斷是國內或海外並計算費用，否則回傳錯誤；若重量不大於 0，也回傳錯誤」；依巢狀層次轉述，主流程被前置驗證切碎。

### SM-3.2 布林邏輯正規化與業務規則還原（Boolean Predicate De-Morgan & Simplification）

+ 強度 : 應
+ 鐵律 :
  - 摘要條件式時，應將複雜、多重否定或位元運算的條件式還原為正面、符合人類直覺的業務規則描述。
  - 不應以逐字轉述運算子的方式作為條件式的摘要。
+ Rust 辨識對象與表述 :

  | 辨識對象 | 表述方式 |
  | --- | --- |
  | `!`、`&&`、`\|\|` 的組合 | 先依 `!`、`&&`、`\|\|` 的優先順序釐清結合關係，再以德摩根定律展開 |
  | `flags & MASK != 0`、`flags & MASK == 0` | 還原為旗標代表的業務狀態；Rust 的 `&` 先於 `==` 與 `!=` 結合 |
  | `is_some_and(..)`、`is_none_or(..)` | 前者為「有值且……」，後者為「沒有值，或……」 |
  | `matches!(value, A \| B if cond)` 與帶守衛的 `match` 分支 | 守衛條件適用於以 `\|` 並列的每一個模式 |
  | 範圍模式 `1..=9`、`(1..10).contains(&n)` | 寫出上下限，以及是否包含端點 |
  | `filter`、`retain`、`take_while`、`skip_while` 的閉包 | 說明條件成立時的結果：`filter` 與 `retain` 為保留，`take_while` 為取到首次不成立為止 |

+ 細則 :
  - 還原後的敘述應與原條件式邏輯等價，不應為求通順而省略或合併任何條件。
  - 浮點數比較的否定不應直接換為相反的比較：任一方為 `NaN` 時，`!(a < b)` 成立而 `a >= b` 不成立。
  - `&&` 與 `||` 為短路求值；右側呼叫具有副作用時，應說明其執行的前提，副作用必須依 SM-2.3 標註。
  - 旗標或常數的業務意義無法確認時，應保留原名稱並註明意義未明，不應臆測業務名稱；標註方式見 SM-5.4。
+ 適用邊界 :
  - 適用於分支條件、守衛條件、過濾條件與迴圈終止條件。
  - 條件式已是單一、正面的判斷時，依原意直述。
+ 理由 : 逐字轉述保留了閱讀障礙，也容易誤讀條件的結合關係。
+ 範例 :
  ```rust
  const FAULT: u8 = 0b0000_0001;
  const DOOR_OPEN: u8 = 0b0000_0010;

  pub struct Machine {
      pub flags: u8,
      pub temperature_celsius: Option<i32>,
  }

  pub fn can_start(machine: &Machine, is_test_run: bool) -> bool {
      !(machine.flags & FAULT != 0
          || machine.temperature_celsius.is_none_or(|celsius| celsius > 80)
          || machine.flags & DOOR_OPEN != 0 && !is_test_run)
  }
  ```
  - 摘要 : 由機台 `Machine` 的狀態與是否為測試運轉，判斷可否啟動並回傳 `bool`。僅限沒有故障、已測得溫度且不高於攝氏 80 度，並且門已關閉或正在測試運轉的機台可啟動。

    | 故障 | 溫度 | 門開啟 | 測試運轉 | 可否啟動 |
    | --- | --- | --- | --- | --- |
    | 是 | 任意 | 任意 | 任意 | 否 |
    | 否 | 未測得，或高於 80 度 | 任意 | 任意 | 否 |
    | 否 | 不高於 80 度 | 是 | 否 | 否 |
    | 否 | 不高於 80 度 | 是 | 是 | 可 |
    | 否 | 不高於 80 度 | 否 | 任意 | 可 |

  - 副作用 : 無，純粹的記憶體運算。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：無。
  - 隱含假設與邊界行為 : 未測得溫度視為不可啟動（依據：`is_none_or`）；`FAULT` 與 `DOOR_OPEN` 以外的旗標位元不影響結果（依據：僅檢查這兩個遮罩）。
+ 反例 :
  - 「當不是『故障，或沒有溫度或溫度大於 80，或門開且不是測試』時可啟動」；逐字轉述運算子。
  - 「沒有故障、溫度不高於 80 度、門已關閉且正在測試運轉時可啟動」；將「或」誤寫為「且」，也遺漏須已測得溫度。

### SM-3.3 異常路徑與容錯語意解讀（Exception & Fallback Semantics）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 鐵律 :
  - 摘要不得僅說明正常情況下會發生什麼，必須同時摘要失敗時系統如何反應。
  - 摘要必須逐一回答下列三個問題；程式碼中不存在某類處理時，須明確寫出「無」，不得省略該問題。
  - 失敗時的反應須寫出具體行為，不得以「處理錯誤」「做例外處理」等籠統字眼帶過。
+ Rust 辨識對象與表述 : Rust 沒有例外機制，可恢復的失敗以 `Result` 與 `Option` 表示，不可恢復的失敗以 panic 表示；三個問題依下表辨識。

  | 問題 | 辨識對象 | 必須寫出的內容 |
  | --- | --- | --- |
  | 哪些錯誤會被攔截並降級處理？ | `unwrap_or`、`unwrap_or_else`、`unwrap_or_default`、`or_else`、`match` 或 `if let` 的 `Err` 分支、`catch_unwind` | 被攔截的錯誤類型，以及降級後的預設值或替代行為 |
  | 同上，靜默忽略 | `let _ = result;`、`.ok()` 後未使用、空的 `Err(_) => {}`、`filter_map(Result::ok)`、對 `Result` 迭代器呼叫 `flatten()` | 寫明「靜默忽略」，以及被丟棄的錯誤 |
  | 哪些錯誤會觸發重試或補償？ | `loop` 或 `for` 內依 `Err` 再次執行、失敗後的反向操作、`Drop` 中的回滾 | 觸發條件；程式碼有定義時，寫出次數、間隔與補償或回滾的範圍 |
  | 哪些失敗會中斷流程並向上傳遞？ | `?`、`return Err(..)`、`return None`、回傳另一函式的 `Result` | 錯誤型別或變體；經 `From`、`map_err` 轉換時，寫出轉換後的錯誤與遺失的資訊 |
  | 同上，panic | `unwrap`、`expect`、`panic!`、`unreachable!`、`todo!`、`assert!`、索引 `items[i]`、整數除以零 | 觸發 panic 的條件，並與回傳 `Err` 分開陳述 |

+ 細則 :
  - 錯誤型別為 `Box<dyn Error>` 時，須寫出範圍內可確認的來源錯誤，並註明簽章未列舉錯誤種類。
  - `collect::<Result<Vec<_>, _>>()` 遇到第一個錯誤即中斷，已處理的項目被捨棄；須與逐筆忽略錯誤的寫法區分。
  - `Mutex::lock` 於鎖中毒時回傳 `Err`；須寫明以 `unwrap` 觸發 panic，或以 `PoisonError::into_inner` 繼續使用資料。
  - 執行緒內的 panic 經 `JoinHandle::join` 以 `Err` 交給呼叫端；未呼叫 `join` 時，須寫明該失敗不會傳回。
  - `BufWriter` 於 `Drop` 時的寫出錯誤會被忽略；程式碼未呼叫 `flush` 並檢查結果時，須列為靜默忽略。
  - `std::process::exit` 結束程序且不執行目前呼叫堆疊上的 `Drop`；出現時須寫明。
  - `catch_unwind` 只攔截以堆疊回溯（unwind）實作的 panic，建置設定為中止（abort）時不生效；出現時須寫明此前提。
+ 適用邊界 :
  - 適用於所有含失敗處理的程式碼，包含以 `None`、`bool` 或錯誤碼表示失敗的寫法。
  - 失敗處理分散於呼叫端與被呼叫端時，須以被摘要的範圍為準；範圍外的處理不得臆測。
+ 理由 : 只描述正常路徑會遺漏降級、重試與補償所改變的結果，使讀者誤判系統在失敗時的行為。
+ 範例 :
  ```rust
  use std::fs;
  use std::io;
  use std::path::Path;
  use std::thread;
  use std::time::Duration;

  const DEFAULT_WORKERS: usize = 4;
  const MAX_RETRIES: u32 = 2;
  const RETRY_DELAY: Duration = Duration::from_millis(200);

  pub fn load_worker_count(path: &Path) -> io::Result<usize> {
      let mut retries = 0;
      let text = loop {
          match fs::read_to_string(path) {
              Ok(text) => break text,
              Err(error) if error.kind() == io::ErrorKind::NotFound => return Ok(DEFAULT_WORKERS),
              Err(error)
                  if error.kind() == io::ErrorKind::PermissionDenied && retries < MAX_RETRIES =>
              {
                  retries += 1;
                  thread::sleep(RETRY_DELAY);
              }
              Err(error) => return Err(error),
          }
      };
      Ok(text.trim().parse().unwrap_or(DEFAULT_WORKERS))
  }
  ```
  - 正常路徑 : 1. 讀取設定檔的文字 `String`。2. 去除前後空白並解析為工作者數量 `usize`。3. 回傳該數量。
  - 〔副作用〕檔案 I/O：讀取 `path` 的檔案，最多三次；不變更檔案內容。
  - 降級處理 : 檔案不存在（`NotFound`）時回傳預設值 4；內容無法解析為 `usize` 時也回傳預設值 4，解析錯誤被靜默忽略，呼叫端無法得知。
  - 重試或補償 : `PermissionDenied` 觸發重試，最多 2 次，每次間隔 200 毫秒，等待期間阻塞目前的執行緒；補償：無。
  - 向上傳遞 : 重試用盡後的 `PermissionDenied`，以及其他 `io::Error`，包含內容不是合法 UTF-8 時的錯誤；沒有主動觸發的 panic。
  - 隱含假設與邊界行為 : 內容為 `0` 時回傳 0（依據：解析後未檢查下限）。
+ 反例 : 「讀取設定檔並回傳工作者數量，並處理錯誤」；以籠統字眼帶過，遺漏兩種降級、重試條件與向上傳遞的錯誤。

### SM-3.4 隱含假設與邊界行為識別（Implicit Assumptions & Edge Cases）

+ 強度 : 應
+ 鐵律 :
  - 摘要應從程式碼細節中反向推導開發者隱含的前提假設，並以明確的敘述列出。
  - 每一項推導出的假設應註明所依據的程式碼細節，避免無依據的臆測。
  - 應區分「程式碼已檢查並保證的條件」與「程式碼未檢查但依賴的假設」，僅後者列為隱含假設；程式碼以不報錯的方式改變結果者（如靜默忽略、捨去、強制轉換），應列為邊界行為。
+ Rust 辨識對象與表述 :

  | 類別 | 辨識對象 | 應說明的行為 |
  | --- | --- | --- |
  | 順序與結構前提 | `binary_search`、`partition_point`、`dedup`、`zip`、`chunks_exact`、`HashMap` 的走訪 | 前二者假設輸入已依條件排序；`dedup` 只移除相鄰的重複項；`zip` 於較短的一方結束；`chunks_exact` 走訪時略過不足的尾段；`HashMap` 走訪順序不固定 |
  | 重複鍵 | `HashMap::insert`、收集為 `HashMap` 的 `collect` | 後寫入的值取代先前的值 |
  | 空值 | `Option` 的 `flatten`、`filter_map`、`unwrap_or_default`、`if let Some` 沒有 `else` | `None` 被略過或以何值取代 |
  | 整數運算 | `+`、`-`、`*`、`sum`、`/`、`%` | 溢位檢查啟用時 panic，未啟用時環繞；整數除法向零捨去；`%` 的正負號與被除數相同 |
  | 明示的溢位處理 | `checked_*`、`saturating_*`、`wrapping_*` | 分別為回傳 `None`、停在上下限、環繞 |
  | `as` 轉換 | 整數轉較窄的整數、浮點數轉整數 | 前者截去高位元；後者向零捨去、超出範圍時停在上下限、`NaN` 轉為 0 |
  | 字串 | `len`、位元組範圍切片、`from_utf8_lossy` | `len` 為位元組數；切片端點不在字元邊界時 panic；非法位元組以替代字元取代 |
  | 時間與時區 | `SystemTime`、`UNIX_EPOCH`、`Instant` | 標準函式庫不提供時區轉換；以 `UNIX_EPOCH` 計算者為自 1970-01-01 00:00:00 UTC 起的時間長度；`SystemTime` 可能因系統時鐘調整而倒退 |
  | 只在部分建置檢查 | `debug_assert!`、`#[cfg(debug_assertions)]` | 未啟用除錯斷言時不檢查，應列為隱含假設 |

+ 細則 : 溢位檢查是否啟用取決於建置設定；摘要對象未包含該設定時，應同時寫出兩種結果。
+ 適用邊界 :
  - 已由守衛條件檢查並拒絕的情形依 SM-3.1 歸納，不重複列為隱含假設；由型別保證的條件同樣不列入。
  - `Result` 的錯誤被忽略或降級時，必須依 SM-3.3 陳述。
  - 無法從程式碼細節找到依據的推測不應列入摘要。
+ 理由 : 未寫出的假設在輸入改變時，成為不易察覺的錯誤來源。
+ 範例 :
  ```rust
  pub struct Sample {
      pub taken_at_secs: u64,
      pub celsius: Option<f64>,
  }

  pub fn hourly_peak(samples: &[Sample], from_secs: u64) -> Option<i16> {
      let start = samples.partition_point(|sample| sample.taken_at_secs < from_secs);
      samples[start..]
          .iter()
          .take_while(|sample| sample.taken_at_secs < from_secs + 3600)
          .filter_map(|sample| sample.celsius)
          .reduce(f64::max)
          .map(|peak| peak as i16)
  }
  ```
  - 摘要 : 由取樣清單 `&[Sample]` 取出自指定時間起 3600 秒內的溫度，回傳最高溫的整數值 `Option<i16>`；區間內沒有溫度時回傳 `None`。
  - 副作用 : 無，純粹的記憶體運算。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：沒有可用溫度時的 `None`；區間終點溢位時，溢位檢查啟用則 panic。
  - 隱含假設與邊界行為 :
    - 假設取樣已依時間由早至晚排序，未排序時結果可能遺漏取樣（依據：`partition_point` 與 `take_while`）。
    - 假設 `taken_at_secs` 與 `from_secs` 採用相同的起算點（依據：兩者直接比較，未轉換）。
    - 區間包含起點、不包含終點（依據：兩處比較皆使用 `<`）。
    - 沒有溫度的取樣被靜默略過（依據：`filter_map`）。
    - 最高溫向零捨去小數，例如 -0.5 成為 0；超出 `i16` 範圍時停在上下限（依據：`peak as i16`）。
    - `NaN` 與其他數值比較時被忽略；區間內的溫度全為 `NaN` 時回傳 `Some(0)`（依據：`f64::max` 與 `as i16`）。
    - 假設 `from_secs + 3600` 不超出 `u64` 上限；溢位檢查未啟用時會環繞（依據：使用 `+`）。
+ 反例 : 「回傳一小時內的最高溫」；未指出排序前提、略過的取樣、小數捨去與 `NaN` 的結果。

## 模式與慣用法

### SM-4.1 設計模式反向識別（Reverse Design Pattern Mapping）

+ 強度 : 應
+ 鐵律 :
  - 識別出程式碼採用的設計模式時，應以模式名稱摘要其結構。
  - 不應逐一展開每個實作型別的呼叫細節。
+ Rust 辨識對象與表述 : Rust 沒有類別繼承，模式的角色由 trait、列舉、泛型、閉包與組合承擔；名稱採用設計模式應用原理知識的術語。

  | 模式名稱 | 辨識的結構 |
  | --- | --- |
  | 工廠方法（Factory Method） | trait 宣告回傳產品的方法，由各實作型別決定建立的具體型別 |
  | 抽象工廠（Abstract Factory） | 一個 trait 宣告多個建立方法或關聯型別，每個實作對應一個產品家族 |
  | 建造者（Builder） | 獨立的建造者型別，以回傳 `Self` 或 `&mut Self` 的方法逐項設定，最後由 `build` 產生目標 |
  | 單例（Singleton） | 建構函式未公開的型別，其唯一實例以 `static` 的 `LazyLock` 或 `OnceLock` 持有，並由單一存取點提供 |
  | 轉接器（Adapter） | 持有既有型別的結構，為其實作使用端期望的另一個 trait |
  | 裝飾者（Decorator） | 持有 `T: Trait` 或 `Box<dyn Trait>`，自身實作同一個 trait，並於轉送前後附加職責 |
  | 外觀（Facade） | 一個型別協調多個子系統型別，對外提供統一的方法 |
  | 代理（Proxy） | 結構與裝飾者相近，但用途為控制存取，如延遲建立、權限檢查或快取 |
  | 策略（Strategy） | 以 `Box<dyn Trait>`、`&dyn Trait`、泛型參數或 `Fn` 閉包替換演算法 |
  | 狀態（State） | 持有 `Box<dyn State>`，由狀態物件的方法決定並替換為後繼狀態 |
  | 觀察者（Observer） | 主題保存多個回呼、`dyn Trait` 或 `Sender`，於變化時逐一通知 |
  | 命令（Command） | 將請求封裝為實作共同 trait 的值或 `Box<dyn FnOnce()>`，供儲存、排隊或撤銷 |
  | 模板方法（Template Method） | trait 的預設方法固定步驟順序，並呼叫由實作型別提供的必要方法 |

+ 細則 :
  - 模式的識別應依據程式碼呈現的結構，避免僅憑型別、模組或檔案命名推定。
  - 模式名稱應並列中文名稱與英文原名，其後應接該結構在此處承擔的用途，避免只留下模式名稱。
  - 策略應說明替換的時機：`dyn Trait` 與函式指標可於執行期替換，泛型參數於編譯期決定。
  - 以列舉與 `match` 表示的狀態，不應稱為狀態模式，應依 SM-2.2 還原為狀態轉移。
  - 依參數分支建立物件的一般函式應稱為簡單工廠，`Type::new`、`Type::from_parts` 等關聯函式應稱為靜態工廠方法，不應稱為工廠方法模式；僅為一般建構函式時無須提及。
  - 只有可公開建構型別的全域 `static` 不應稱為單例，應描述為全域共享的實例。
+ 適用邊界 :
  - 未識別出設計模式時，不應為套用本條而附會模式名稱；trait 僅有單一實作時，不足以判定為策略。
  - 底層同步與資源管理語法依 SM-4.2，非業務性基礎設施程式碼依 SM-4.3。
+ 理由 : 模式名稱即是概括該結構的精煉術語；逐一展開實作型別正是本條要取代的冗長流程描述。
+ 範例 :
  ```rust
  pub trait MessageSender {
      fn send(&self, message: &str) -> bool;
  }

  struct Truncating<S> {
      inner: S,
      max_chars: usize,
  }

  impl<S: MessageSender> MessageSender for Truncating<S> {
      fn send(&self, message: &str) -> bool {
          let shortened: String = message.chars().take(self.max_chars).collect();
          self.inner.send(&shortened)
      }
  }

  struct Retrying<S> {
      inner: S,
      max_attempts: u32,
  }

  impl<S: MessageSender> MessageSender for Retrying<S> {
      fn send(&self, message: &str) -> bool {
          (0..self.max_attempts).any(|_| self.inner.send(message))
      }
  }

  pub fn with_delivery_rules(channel: impl MessageSender) -> impl MessageSender {
      Retrying {
          inner: Truncating { inner: channel, max_chars: 160 },
          max_attempts: 3,
      }
  }
  ```
  - 摘要 : 採用裝飾者模式（Decorator Pattern）為訊息傳送者附加長度限制與失敗重試；`with_delivery_rules` 取得原傳送者的所有權，回傳具備這兩項職責且介面相同的傳送者，組合於編譯期決定。
  - 傳送流程 : 1. 將訊息截短為至多 160 個字元。2. 交由原傳送者傳送。3. 回報是否成功。
  - 〔副作用未確認〕組裝本身為純粹的記憶體運算；傳送時會呼叫原傳送者的 `send`，其實作未提供，是否對外送出無法確認。
  - 失敗反應 : 降級處理：無；重試或補償：原傳送者回傳 `false` 時重試，連同首次最多 3 次，沒有間隔，補償：無；向上傳遞：3 次皆失敗時回傳 `false`，不含失敗原因，原傳送者是否 panic 未確認。
  - 隱含假設與邊界行為 :
    - 超過 160 個字元的內容被靜默捨去，呼叫端不會得知（依據：`chars().take(..)`）。
    - 字元以 Unicode 純量值計算，由多個純量值組成的字形可能被切開（依據：`chars()`）。
    - 假設重複傳送可被接受（依據：重試時未附帶識別碼或檢查前次是否已送達）。
  - 推測邊界 : 160 未以常數命名，選用此上限的原因無法從當前程式碼確認。
+ 反例 : 「`Retrying` 的 `send` 呼叫 `Truncating` 的 `send`，`Truncating` 的 `send` 再呼叫 `channel` 的 `send`……」；逐一展開呼叫細節，未以模式名稱摘要。

### SM-4.2 語言慣用法與並發原語抽象（Language Idioms & Concurrency Primitives）

+ 強度 : 應
+ 鐵律 :
  - 摘要中遇到底層同步與資源管理語法時，應解讀為其所達成的工程目的。
  - 不應僅複述語法的操作步驟而略去其工程目的。
+ Rust 辨識對象與表述 :

  | 辨識對象 | 表述的工程目的 |
  | --- | --- |
  | `Mutex`、`RwLock` | 保障哪一份共享資料的互斥存取，或多讀單寫；寫出鎖定涵蓋的操作 |
  | `Condvar` 的 `wait`、`wait_while` | 等待哪一項條件成立，等待期間釋放鎖 |
  | `compare_exchange`、`fetch_update` 的迴圈 | 不使用鎖而達成哪一項更新的原子性 |
  | `fetch_add` 等原子操作與 `Ordering` | 計數或旗標更新的原子性；`Release` 與 `Acquire` 配對時，說明發布了哪些資料；`Relaxed` 只保障該變數本身的原子性，不應描述為同步其他資料 |
  | `mpsc::channel`、`sync_channel` | 在執行緒之間轉移哪些工作的所有權；`sync_channel` 達到容量上限時阻塞傳送端 |
  | `thread::scope` | 使執行緒可借用區域資料，並於離開範圍前全部結束 |
  | `Arc`、`Rc`、`Weak` | 共享哪一份資料的所有權；`Weak` 說明所避免的循環參照 |
  | `OnceLock`、`LazyLock` | 保障哪一份資料只初始化一次 |
  | `Drop`、鎖守衛、`File` 等 RAII 型別 | 保障離開範圍時釋放哪一項資源，包含以 `?` 提早返回與堆疊回溯的情形 |
  | `drop(guard)`、限定範圍的 `{ .. }` | 提早釋放鎖或資源，縮短占用時間 |

+ 細則 :
  - 工程目的的敘述應指出受保障的對象與所保障的性質；所防止的後果能從程式碼判斷時，應一併寫出。
  - 應保留原語名稱作為達成目的的手段，避免只寫目的而失去手段。
  - 應依守衛的存活範圍判斷保障的範圍：`let _guard = lock.lock()` 持有至範圍結束，`let _ = lock.lock()` 立即釋放而未形成保護。
  - edition 2024 中，`if let` 條件產生的暫時值於進入 `else` 之前釋放，`match` 對象的暫時值則持續至整個 `match` 結束；由此影響鎖定範圍時，應依此說明。
  - 分別以兩次鎖定完成檢查與更新時，不應描述為原子操作。
  - 表列語法為示例，其他底層同步與資源管理語法同樣適用。
+ 適用邊界 :
  - 工程目的應依程式碼上下文判斷；上下文無法支撐的目的，不應寫入摘要。
  - 經由鎖、原子型別或通道產生的外部狀態變更，仍必須依 SM-2.3 標註。
+ 理由 : 操作步驟只呈現程式如何執行，工程目的才呈現該語法在此處的作用。
+ 範例 :
  ```rust
  use std::sync::{Condvar, Mutex};

  pub struct Limiter {
      available: Mutex<usize>,
      released: Condvar,
  }

  pub struct Permit<'a> {
      limiter: &'a Limiter,
  }

  impl Limiter {
      pub fn new(capacity: usize) -> Self {
          Self {
              available: Mutex::new(capacity),
              released: Condvar::new(),
          }
      }

      pub fn acquire(&self) -> Permit<'_> {
          let available = self.available.lock().unwrap();
          let mut available = self
              .released
              .wait_while(available, |count| *count == 0)
              .unwrap();
          *available -= 1;
          Permit { limiter: self }
      }
  }

  impl Drop for Permit<'_> {
      fn drop(&mut self) {
          *self.limiter.available.lock().unwrap() += 1;
          self.limiter.released.notify_one();
      }
  }
  ```
  - 摘要 : 限制同時持有許可的數量不超過建立時指定的容量。
  - 取得許可 : 透過互斥鎖 `Mutex` 保障剩餘名額的檢查與扣減為不可分割的操作，防止超發；沒有名額時以 `Condvar` 等待，等待期間不占用鎖。
  - 歸還許可 : 透過 `Drop` 保障許可離開範圍時歸還名額並喚醒一個等待者，包含提早返回與堆疊回溯的情形。
  - 〔副作用〕取得許可時，剩餘名額 `available` 減一；此修改經由內部可變性發生，`&self` 簽章未顯示。
  - 〔副作用〕許可離開範圍時，剩餘名額加一並喚醒一個等待中的執行緒。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：取得與歸還時，鎖中毒皆會 panic，不回傳錯誤。
  - 隱含假設與邊界行為 :
    - 名額不足時無期限等待；容量為 0 時不會取得許可（依據：`wait_while` 未設逾時，且 `new` 未檢查容量）。
    - 假設許可會正常釋放；以 `mem::forget` 等方式略過 `Drop` 時，名額不會歸還（依據：歸還只寫在 `Drop`）。
+ 反例 : 「先鎖定 `available`，等到它不是 0，減一後回傳 `Permit`；`drop` 時再鎖定並加一，最後呼叫 `notify_one`」；僅複述操作步驟，未說明目的為限制同時持有的數量。

### SM-4.3 橫切關注點過濾（Cross-Cutting Concerns Filtering）

+ 強度 : 應
+ 鐵律 : 摘要核心業務邏輯時，應將日誌記錄（Logging）、效能指標埋點（Metrics）、分散式追蹤（Tracing）等非業務性基礎設施程式碼與核心業務規則區隔開來。
+ Rust 辨識對象與表述 :

  | 類別 | 辨識對象 | 表述方式 |
  | --- | --- | --- |
  | 日誌與除錯輸出 | `eprintln!`、`println!`、`dbg!`、寫入日誌的 trait 方法 | 於業務主線之外集中陳述 |
  | 指標 | `Instant::now` 與 `elapsed` 的耗時量測、僅供統計的原子計數 | 同上，說明量測或計數的對象 |
  | 追蹤 | 以 `Drop` 結束區段的守衛值、追蹤識別碼的傳遞 | 同上 |

+ 細則 :
  - 核心業務規則的敘述中不應穿插日誌、埋點、追蹤等呼叫步驟；需要提及時，應與核心業務規則分開陳述。
  - `dbg!(expr)` 會回傳 `expr` 的值，應區隔的是輸出，`expr` 本身的運算仍屬原本的邏輯。
  - 日誌巨集的引數含有會改變狀態的呼叫時，該呼叫不應隨日誌一併略去。
  - 區隔不等於省略：輸出至標準輸出入、寫入檔案或更新全域計數，仍必須依 SM-2.3 標註，並註明為非業務性。
  - 表列類別為示例，其他非業務性基礎設施程式碼同樣適用。
+ 適用邊界 :
  - 摘要對象本身即是日誌、指標或追蹤等基礎設施時，不在本條區隔範圍內；`println!` 輸出的內容即是程式的執行結果時，同屬主線。
  - 底層同步與資源管理語法依 SM-4.2 解讀，不屬於本條區隔的對象。
+ 理由 : 避免干擾主線邏輯閱讀。
+ 範例 :
  ```rust
  use std::sync::atomic::{AtomicU64, Ordering};
  use std::time::Instant;

  static REDEEM_COUNT: AtomicU64 = AtomicU64::new(0);

  pub struct Account {
      pub id: u64,
      pub points: u32,
  }

  #[derive(Debug)]
  pub struct InsufficientPoints;

  pub fn redeem(account: &mut Account, cost: u32) -> Result<u32, InsufficientPoints> {
      let started = Instant::now();
      eprintln!("redeem start: account={}", account.id);
      let Some(remaining) = account.points.checked_sub(cost) else {
          eprintln!("redeem rejected: account={}", account.id);
          return Err(InsufficientPoints);
      };
      account.points = remaining;
      REDEEM_COUNT.fetch_add(1, Ordering::Relaxed);
      eprintln!("redeem done: elapsed={:?}", started.elapsed());
      Ok(remaining)
  }
  ```
  - 摘要 : 以會員帳戶 `Account` 的點數兌換，回傳剩餘點數 `u32`。
  - 拒絕執行的條件 : 點數少於兌換所需時，回傳 `InsufficientPoints`，點數不變。
  - 主流程 : 1. 自帳戶扣除所需點數。2. 回傳剩餘點數。
  - 〔副作用〕就地修改傳入帳戶的 `points`。
  - 〔副作用〕非業務性：將開始、拒絕與完成的紀錄輸出至標準錯誤，完成紀錄含耗時；兌換成功時，全域計數 `REDEEM_COUNT` 加一。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：`InsufficientPoints`；標準錯誤無法寫入時 `eprintln!` 會 panic，若發生於完成紀錄，點數已扣除且不會還原。
  - 隱含假設與邊界行為 : 所需點數為 0 時仍視為兌換成功並計數（依據：未檢查 `cost` 的下限）。
+ 反例 : 「記錄開始時間、輸出開始訊息、檢查點數、輸出拒絕訊息、扣除點數、增加計數、輸出耗時」；基礎設施步驟與業務規則交織。

## 忠實度與表達

### SM-5.1 嚴格忠於實作（Code Grounding / No Hallucination）（NON-NEGOTIABLE）

+ 強度 : 必須
+ 鐵律 :
  - 摘要必須 100% 基於程式碼實際行為。
  - 註解或函式名稱與實際程式碼邏輯不符時，摘要必須如實揭露實際行為，並明確指出兩者的矛盾。
  - 不得僅憑函式名稱或註解推測功能。
+ Rust 辨識對象與表述 : 下列項目只能作為線索，必須與函式本體核對。

  | 線索 | 必須核對的內容 |
  | --- | --- |
  | 文件註解 `///`、`//!` 及其 `# Errors`、`# Panics`、`# Safety` 段落 | 實際回傳的錯誤、實際觸發的 panic 與實際依賴的條件；不符時指出矛盾 |
  | `// SAFETY:` 註解 | 所宣稱的條件是否可由範圍內的程式碼確認；無法確認時依 SM-5.4 標註 |
  | 命名慣例 `is_`、`get_`、`as_`、`to_`、`into_`、`try_` | 是否另有狀態修改、配置成本或失敗情形 |
  | `&self` 簽章 | 是否經由內部可變性修改狀態，標註方式見 SM-2.3 |
  | 自訂的 `Clone`、`Deref`、`PartialEq`、`Default`、`Drop`、`From` | 實作內容可見時依實作描述，不得以 trait 的一般語意代替 |
  | `todo!()`、`unimplemented!()` | 寫明尚未實作，執行到該處時 panic，不得依名稱描述其功能 |
  | `#[cfg(..)]`、`cfg!(..)` | 寫明該段程式碼只在何種建置條件下存在或執行 |

+ 細則 :
  - 隱藏的狀態修改必須寫入摘要，不得遺漏；標註方式見 SM-2.3。
  - 函式名稱、型別名稱與註解不得取代程式碼成為行為描述的依據。
+ 適用邊界 : 行為無法從當前上下文確認時，依 SM-5.4 標註推測邊界，不視為違反本條；推測內容不得以已確認的行為陳述。
+ 理由 : 名稱與註解可能與實作脫節；以其為依據的摘要會把不符實作的內容當成事實傳給讀者。
+ 範例 : 下列程式碼含待揭露的缺陷，文件註解與方法名稱皆與行為不符。
  ```rust
  use std::cell::RefCell;
  use std::collections::HashMap;
  use std::time::Instant;

  pub struct TokenCache {
      entries: RefCell<HashMap<String, Instant>>,
  }

  impl TokenCache {
      /// 檢查權杖是否仍有效，不變更快取內容。
      pub fn is_valid(&self, token: &str) -> bool {
          let mut entries = self.entries.borrow_mut();
          let Some(expires_at) = entries.get(token).copied() else {
              return false;
          };
          if expires_at > Instant::now() {
              return true;
          }
          entries.remove(token);
          false
      }
  }
  ```
  - 摘要 : 檢查權杖是否存在於快取且尚未到期，並在發現權杖已到期時將其自快取移除；回傳 `bool`，結果取決於目前時間。
  - 拒絕執行的條件 : 快取中沒有該權杖時回傳 `false`。
  - 主流程 : 1. 到期時間晚於目前時間時回傳 `true`。2. 否則移除該權杖並回傳 `false`。
  - 〔副作用〕權杖已到期時，自快取 `entries` 移除該項目；此修改經由 `RefCell` 發生，`&self` 簽章未顯示。
  - 名稱與註解的矛盾 : 文件註解宣稱「不變更快取內容」，與移除到期項目的實際行為不符；方法名稱 `is_valid` 僅反映檢查，未反映移除。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：沒有回傳錯誤；快取已被借用時，`borrow_mut` 會 panic。
  - 隱含假設與邊界行為 : 回傳 `false` 不區分權杖不存在與已到期（依據：兩條路徑回傳相同的值）；到期時間等於目前時間視為已到期（依據：使用 `>`）。
+ 反例 : 「檢查權杖是否仍有效，不變更快取內容」；直接採用文件註解，遺漏對快取的修改。

### SM-5.2 通用語言對齊（Ubiquitous Language Alignment）

+ 強度 : 應
+ 鐵律 :
  - 摘要應將程式碼中的變數、型別、欄位與資料表名稱映射回領域通用的業務術語。
  - 映射所用的業務術語應與 SA-3.3「通用語言」的領域術語（Glossary）一致；本條與 SA-3.3 不一致時，以 SA-3.3 為準。
  - 避免在邏輯描述中堆砌未經解釋的縮寫變數名或資料庫欄位代碼。
+ Rust 辨識對象與表述 :

  | 辨識對象 | 表述方式 |
  | --- | --- |
  | 縮寫的變數、欄位與函式名稱 | 業務術語，首次出現時附註原始名稱 |
  | 新型別（Newtype）`struct OrderId(u64)`、型別別名 `type Hrs = u32` | 以型別表達的業務概念敘述，而非底層型別 |
  | 列舉變體與具名常數 | 業務狀態或規則名稱，附註變體或常數名稱 |
  | 泛型參數 `T`、`E`、`S` 與生命週期 `'a` | 以其承擔的角色敘述，如「傳送者」「借用來源」，避免只寫字母 |
  | 原始識別字 `r#type` | 以業務術語敘述，`r#` 為語法前綴，不視為名稱的一部分 |

+ 細則 :
  - 敘述應優先使用業務術語，而非原始識別名稱。
  - 無法確認識別名稱對應的業務術語時，應依 SM-5.4 標註推測邊界，不應自行杜撰術語。
+ 適用邊界 : 為維持可追溯性而於業務術語後附註原始識別名稱，不視為堆砌代碼；SM-2.1 要求的型別名稱以此方式並列。
+ 理由 : 以領域通用的術語敘述，可提升業務專家、分析師與工程師之間的溝通效率。
+ 範例 :
  ```rust
  type Hrs = u32;

  /// 每日正常工時上限（小時）
  const STD_HRS: Hrs = 8;

  /// 員工出勤紀錄
  pub struct AttRec {
      /// 員工編號
      pub emp_no: u32,
      /// 當日工時（小時）
      pub wrk_hrs: Hrs,
      pub shf_cd: u8,
  }

  pub fn ot_hrs(recs: &[AttRec], emp_no: u32) -> Hrs {
      recs.iter()
          .filter(|rec| rec.emp_no == emp_no && rec.shf_cd != 9)
          .map(|rec| rec.wrk_hrs.saturating_sub(STD_HRS))
          .sum()
  }
  ```
  - 摘要 : 由員工出勤紀錄（`AttRec`）計算指定員工超過每日正常工時上限（`STD_HRS`，8 小時）的時數合計，回傳小時數（`Hrs`）。
  - 主流程 : 1. 取出該員工編號（`emp_no`）的出勤紀錄，排除 `shf_cd` 為 9 者。2. 逐筆計算當日工時（`wrk_hrs`）超過上限的時數。3. 加總。
  - 副作用 : 無，純粹的記憶體運算。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：沒有回傳錯誤；合計溢位時，溢位檢查啟用則 panic。
  - 隱含假設與邊界行為 :
    - 當日工時未達上限時以 0 計，不抵減其他日的時數（依據：`saturating_sub`）。
    - 假設每筆紀錄代表一位員工的一日；同一日有多筆時，各筆分別扣除上限（依據：未依日期合併）。
    - 假設合計不超出 `u32` 上限；溢位檢查未啟用時會環繞（依據：`sum`）。
  - 推測邊界 : `shf_cd` 與數值 9 的業務意義無法從當前程式碼確認，故保留原名稱。
+ 反例 : 「過濾 `recs` 中 `emp_no` 相符且 `shf_cd` 不為 9 的項目，將 `wrk_hrs` 減去 `STD_HRS` 後加總」；堆砌未經解釋的縮寫。

### SM-5.3 多模態邏輯呈現（Structured Representation）

+ 強度 : 應
+ 合併條目 : SM-5.3，以及 SM-2.2 狀態轉移描述的呈現形式。
+ 鐵律 :
  - 摘要應依據邏輯特性選擇最適合的表達形式。
  - 避免將多分支、多狀態或跨元件的邏輯擠成一大段無結構的純文字。
+ Rust 辨識對象與表述 :

  | 邏輯特性 | 辨識對象 | 呈現形式 |
  | --- | --- | --- |
  | 線性流程 | 依序執行的陳述式、以 `?` 串接的步驟 | 編號步驟 |
  | 多條件組合規則 | 對元組的 `match (a, b, c)`、帶守衛的分支、`if`／`else if` 鏈 | 決策表 |
  | 生命週期演變 | 列舉狀態的 `match`、型別狀態的轉換方法 | 狀態轉移表，欄位至少含起始狀態、觸發條件、目標狀態；有伴隨動作時加列 |
  | 跨元件互動 | trait 物件之間的呼叫、`mpsc` 通道兩端、多個執行緒的協作 | 循序描述，依先後列出參與元件與傳遞的訊息 |

+ 細則 :
  - `match` 由上而下採用第一個符合的分支；決策表應反映先前分支已排除的情形，使各列互斥，或註明依列出的順序判斷。
  - 萬用分支 `_` 應還原為其涵蓋的組合，或列為「其他」並寫出結果。
+ 適用邊界 :
  - 同一段邏輯同時具備多種特性時，應依各部分的特性分別選用對應形式。
  - 僅含單一行為、無分支的邏輯，以敘述句即可，無須套用上述結構。
+ 理由 : 以對應形式呈現，讀者可逐一核對步驟順序、條件組合、狀態轉移與元件間的互動。
+ 範例 :
  ```rust
  pub enum Plan {
      Monthly,
      Annual,
  }

  pub enum Refund {
      Full,
      Half,
      Denied,
  }

  pub fn refund_for(plan: Plan, used: bool, days_since_purchase: u32) -> Refund {
      match (plan, used, days_since_purchase) {
          (_, false, 0..=7) => Refund::Full,
          (Plan::Annual, _, 0..=30) => Refund::Half,
          _ => Refund::Denied,
      }
  }
  ```
  - 摘要 : 依訂閱方案 `Plan`、是否已使用與購買後天數，決定退款方式 `Refund`。

    | 方案 | 是否已使用 | 購買後天數 | 退款方式 |
    | --- | --- | --- | --- |
    | 任意 | 否 | 0 至 7 天 | 全額 `Full` |
    | 年繳 `Annual` | 是 | 0 至 7 天 | 半額 `Half` |
    | 年繳 `Annual` | 任意 | 8 至 30 天 | 半額 `Half` |
    | 年繳 `Annual` | 任意 | 31 天以上 | 不退款 `Denied` |
    | 月繳 `Monthly` | 是 | 0 至 7 天 | 不退款 `Denied` |
    | 月繳 `Monthly` | 任意 | 8 天以上 | 不退款 `Denied` |

  - 副作用 : 無，純粹的記憶體運算。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：無。
  - 隱含假設與邊界行為 : 日後新增的方案，若未使用且在 7 天內為全額退款，其餘皆不退款，編譯器不會提示須補上規則（依據：第一個分支不限方案，最後以 `_` 涵蓋其餘組合）。
+ 反例 : 「未使用且七天內全額退款，年繳三十天內退一半，其他情況不退，不過年繳七天內如果用過也是退一半」；多分支規則混在純文字中，難以核對。

### SM-5.4 不確定性顯性標註（Explicit Ambiguity Flagging）

+ 強度 : 應
+ 合併條目 : SM-5.4，以及 SM-3.2 與 SM-5.2 中業務意義無法確認的情形。
+ 鐵律 :
  - 程式碼涉及外部黑箱呼叫或魔術數字，導致部分行為無法從當前上下文完全確認時，摘要應明確標註推測邊界。
  - 避免對無法從程式碼驗證的外部行為給予過度武斷的保證。
+ Rust 辨識對象與表述 : Rust 沒有執行期反射，動態行為由 trait 物件、`Any` 與巨集等機制承擔。

  | 辨識對象 | 應標註的內容 |
  | --- | --- |
  | `unsafe extern "C"` 區塊宣告的外部函式 | 傳入的引數與對回傳值的處理為已確認；函式內部行為無法確認 |
  | 未提供原始碼的外部 crate 函式 | 同上 |
  | `dyn Trait`、`impl Trait`、泛型參數與傳入的閉包，且實作未提供 | 依 trait 簽章可確認的部分，以及取決於實作的部分 |
  | `dyn Any` 的 `downcast_ref` | 可轉換的目標型別為已確認；執行期實際的型別無法確認 |
  | 定義未提供的巨集、衍生巨集與屬性巨集 | 展開後的程式碼無法確認 |
  | `env!`、`include!`、`include_str!` 與建置腳本產生的內容 | 內容取決於建置環境 |
  | `unsafe` 區塊內的裸指標與 `transmute` | 正確性所依賴、而範圍內無法驗證的條件 |
  | 未命名的數值，如 `code == 7` | 如實寫出數值，並註明業務意義無法確認 |

+ 細則 :
  - 標註應區分已由程式碼確認的行為與推測的行為。
  - 標註應指出行為無法確認的原因。
  - 被呼叫函式的副作用無法確認時，必須依 SM-2.3 標示為未確認。
+ 適用邊界 : 適用於行為無法從當前上下文完全確認的情形，不限於表列項目；可由程式碼確認的行為仍必須依 SM-5.1 描述，不得以推測標註取代。
+ 理由 : 以確定語氣陳述推測，讀者無法分辨事實與推測，摘要即失去可追溯性。
+ 範例 :
  ```rust
  use std::ffi::{CString, NulError, c_char, c_int};

  unsafe extern "C" {
      fn dev_open(name: *const c_char, mode: c_int) -> c_int;
  }

  #[derive(Debug)]
  pub enum OpenError {
      InvalidName(NulError),
      Device(c_int),
  }

  pub fn open_device(name: &str) -> Result<c_int, OpenError> {
      let name = CString::new(name).map_err(OpenError::InvalidName)?;
      // SAFETY: `name` 在呼叫期間有效，且以 NUL 結尾。
      let handle = unsafe { dev_open(name.as_ptr(), 3) };
      if handle < 0 {
          Err(OpenError::Device(handle))
      } else {
          Ok(handle)
      }
  }
  ```
  - 摘要 : 將裝置名稱 `&str` 轉為 C 字串 `CString`，呼叫外部函式 `dev_open`，並回傳其非負的回傳值 `c_int`。
  - 拒絕執行的條件 : 裝置名稱含有 NUL 位元組時，回傳 `InvalidName`，不呼叫外部函式。
  - 主流程 : 1. 以裝置名稱與模式值 3 呼叫 `dev_open`。2. 回傳值不為負時，視為成功並原樣回傳。
  - 〔副作用未確認〕呼叫外部函式 `dev_open`；原始碼未提供，是否開啟裝置或變更外部狀態無法確認。
  - 失敗反應 : 降級處理：無；重試或補償：無；向上傳遞：`InvalidName`，以及外部函式回傳負值時的 `Device`，內含該負值。
  - 隱含假設與邊界行為 : 假設外部函式以負值表示失敗（依據：僅以 `handle < 0` 判斷）。
  - 推測邊界 :
    - 已確認 : 傳入的引數、對負值的判斷，以及字串在呼叫期間有效且以 NUL 結尾。
    - 無法確認 : 模式值 3 的意義（未以常數命名）；回傳值是否為須另行關閉的資源代碼（僅變數名稱 `handle` 如此暗示）；`dev_open` 是否在返回後保留指標，若保留則字串已釋放（外部原始碼未提供）。
+ 反例 : 「以讀寫模式開啟裝置，成功時必定回傳可用的裝置代碼」；將模式值 3 與外部函式的行為以確定語氣陳述。

## Governance

+ 適用範圍 : 本指南規範如何將既有的 Rust 1.85（edition 2024）程式碼解讀並還原為邏輯描述，不規範程式碼的撰寫方式，也不規範摘要的檔案格式與存放位置。
+ 效力 : 本指南依所列憲章展開；同一事項另有規約規範時，以規約為準；本指南未規範的事項，依憲章。
+ 強制約束 : 標示 `NON-NEGOTIABLE` 的條目（SM-2.3、SM-3.3、SM-5.1）僅能加嚴，規約不得放寬或覆寫；其他條目引用這些條目而使用「必須」的部分亦同。
+ 強度用語 : 「必須、須、只能、不得」為必須；「應、不應、優先、避免」為應。條目的強度見各條目的強度欄。
+ 合併條目 : 同一事項由多份憲章規範時，只寫於一個條目並列出所有條目編號，其他條目以編號參照；強度不同時以較高者為準。
+ 範例 : 範例由程式碼與摘要組成；程式碼為解讀對象，不作為撰寫程式的示範，所含缺陷於摘要揭露。範例摘要的欄位名稱與排列為示例，除條目明訂者外不構成格式要求。
+ 偏離 : 規約偏離強度為應的條目時，須於規約設計時說明衝突與理由，並於規約中制定規範。
+ 修訂程序 : 修訂須經開發人員確認；所列憲章或知識文件修訂、或 Rust 版本與 edition 變更時，重新檢視本指南，並重跑依本指南展開的規約與後續步驟。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約時，核對其展開未經說明不偏離本指南；產出摘要時，逐條核對適用的條目，並優先確認 `NON-NEGOTIABLE` 條目均已滿足。
+ 版本紀錄 :
  - 1.0.0 : 初版，依五份憲章收錄 SM-1.1～SM-5.4 共 17 個條目。

**Version**: 1.0.0 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-22
