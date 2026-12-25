# 關聯式資料建模指南

+ 依據 : 資料模型與狀態管理原理憲章, 資料庫與儲存系統原理知識

## CS-4.1 關聯式資料庫原理

本章說明關聯式資料模型的設計方式，範圍為資料表、鍵、完整性約束、交易邊界、隔離等級與索引。

+ 標示為「要求」的段落依據憲章條目，保留其編號與強度；本指南承接的憲章條目強度皆為應，無 `NON-NEGOTIABLE` 條目。
+ 標示為「實踐」的段落描述關聯式資料模型上的寫法，不構成要求。
+ 範例以通用 SQL 撰寫，型別名稱與語法細節依實際使用的關聯式資料庫調整。

### 關聯模型

資料以關聯 ( 資料表 ) 儲存，每個關聯由具有相同屬性 ( 欄位 ) 的元組 ( 資料列 ) 組成，並以關聯代數或 SQL 查詢。

#### 實踐 : 資料表與鍵

+ 一種實體對應一個資料表，一個實例對應一列，實體的屬性對應欄位；主鍵識別資料列。
+ 一對多關聯以「多」方的外鍵欄位表示；多對多關聯以關聯資料表表示，由兩側的外鍵組成複合主鍵。
+ 重複出現的屬性群組拆為獨立資料表，例如訂單的多筆明細存於明細資料表，而非訂單資料表的 `item1`、`item2` 欄位。
+ 正規化使一項事實只存於一列：客戶名稱存於客戶資料表，訂單以外鍵參照客戶。

轉譯示範，將「客戶下訂單，訂單含多筆明細」轉為資料表：

```sql
CREATE TABLE customers (
    customer_id   BIGINT PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL
);

CREATE TABLE orders (
    order_id    BIGINT PRIMARY KEY,
    customer_id BIGINT NOT NULL REFERENCES customers (customer_id),
    ordered_at  TIMESTAMP NOT NULL
);

CREATE TABLE order_lines (
    order_id   BIGINT NOT NULL REFERENCES orders (order_id),
    line_no    INTEGER NOT NULL,
    product_id BIGINT NOT NULL,
    unit_price DECIMAL(12, 2) NOT NULL CHECK (unit_price >= 0),
    quantity   INTEGER NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (order_id, line_no)
);
```

依據 : 資料庫與儲存系統原理知識「CS-4.1 關聯式資料庫原理」

#### 要求 : 衍生資料的即時計算 ( SD-4.3 )

+ 可由既有欄位或資料列計算得出的資料，應於查詢時計算，優先以檢視表 ( View ) 或查詢運算式提供，不另設欄位儲存。
+ 因效能等考量保存衍生資料時，應同時符合下列條件：
  - 於綱要註解標示其權威來源的資料表與欄位。
  - 由單一且明確的同步機制更新：同一列的衍生值使用產生欄位 ( Generated Column )；跨列或跨資料表的衍生值使用具體化檢視表、觸發程序，或唯一的寫入程序。
  - 寫入集中於權威來源；避免直接寫入保存衍生資料的欄位，亦避免由各處程式碼分別更新。
+ 判別方式 : 刪除該欄位後，仍能由其他資料重新算出相同的值，即為衍生資料。明細的 `unit_price` 記錄下單當時的單價，無法由商品目前的價格算出，屬於權威資料，不在此限。
+ 適用邊界 : 適用於業務邏輯據以判斷的核心狀態；權威來源與同步機制皆明確的快取不視為違反。
+ 理由 : 衍生值與其來源可各自修改時，任一次遺漏同步都會造成資料互相矛盾。

轉譯示範，訂單總額由明細即時計算：

```sql
-- 避免 : 總額為可獨立寫入的欄位，修改明細後可能與明細不一致
-- ALTER TABLE orders ADD COLUMN total_amount DECIMAL(12, 2);

CREATE VIEW order_totals AS
SELECT o.order_id,
       COALESCE(SUM(l.unit_price * l.quantity), 0) AS total_amount
FROM orders o
LEFT JOIN order_lines l ON l.order_id = o.order_id
GROUP BY o.order_id;
```

查詢效能需要保存總額時，仍以 `order_lines` 為權威來源，由同一個同步機制在明細新增、修改與刪除時重新計算。

依據 : 資料庫與儲存系統原理知識「CS-4.1 關聯式資料庫原理」 × 資料模型與狀態管理原理憲章「SD-4.3 單一事實來源」

### ACID 特性

#### 實踐 : 原子性與交易邊界

+ 交易的範圍取自業務操作：一起成立或一起不成立的資料列變更，放在同一筆交易。
+ 分散於多個資料表的一份業務資料，例如訂單與其明細，在同一筆交易寫入；任一陳述式失敗時整筆回滾，不留下只有部分資料列的訂單。
+ 原子性作用於單一資料庫上的交易。需要一起成功或失敗的資料表放在同一個資料庫時，由本地交易涵蓋；分散於多個資料庫時，需另由兩階段提交等協定協調。

```sql
BEGIN;
INSERT INTO orders (order_id, customer_id, ordered_at)
VALUES (1001, 7, CURRENT_TIMESTAMP);
INSERT INTO order_lines (order_id, line_no, product_id, unit_price, quantity)
VALUES (1001, 1, 10, 250.00, 2),
       (1001, 2, 11, 90.00, 1);
COMMIT;
```

依據 : 資料庫與儲存系統原理知識「ACID 特性」

#### 要求 : 一致性與無效狀態組合 ( SD-4.1 )

關聯式資料模型以欄位型別、`NOT NULL`、主鍵、唯一、外鍵與檢查約束界定可儲存的資料。無效的狀態組合應由這些綱要定義排除，避免先存入再由執行期的條件判斷過濾。

+ 列舉 :
  - 有限且固定的取值集合應在綱要中限定取值：使用列舉型別；資料庫未提供列舉型別時，使用檢查約束，或以外鍵參照列有全部取值的參照資料表。
  - 不應以未受約束的字串或整數欄位表示列舉。
  - 列舉欄位應宣告 `NOT NULL`，避免以空值表示未命名的狀態。
+ 互斥的狀態變體 :
  - 各變體專屬的欄位應放在該變體的資料表，並宣告為 `NOT NULL`；變體資料表以主表的主鍵作為自身的主鍵與外鍵。
  - 避免以單一資料表的多個可為空欄位並存所有變體的資料，亦避免以多個獨立布林欄位組合表示狀態。
  - 變體之間有前提關係時，外鍵應指向前提變體的資料表，使缺少前提的資料列無法寫入。
  - 變體之間只能擇一時，應以主表的種類欄位與複合外鍵限定，使同一主列無法同時具有兩種變體。
+ 適用邊界 :
  - 承接外部原始資料的匯入資料表不在此限；資料進入領域資料表前，應轉換為符合上述約束的形式。
  - 綱要無法表達的約束，退而於值物件建立時驗證後再寫入。
+ 理由 : 無效組合一旦可被儲存，每個讀取該資料表的查詢與程式都要自行防禦檢查。

轉譯示範一，以約束限定列舉取值：

```sql
-- 避免 : 任何字串皆可存入
-- delivery_method VARCHAR(20)

CREATE TABLE deliveries (
    order_id        BIGINT PRIMARY KEY REFERENCES orders (order_id),
    delivery_method VARCHAR(20) NOT NULL
        CHECK (delivery_method IN ('HomeDelivery', 'StorePickup'))
);
```

轉譯示範二，將 `Unpaid`、`Paid(paidAt)`、`Refunded(paidAt, refundedAt)` 轉為具前提關係的資料表：

```sql
-- 避免 : is_refunded = TRUE 且 is_paid = FALSE 可被存入
-- payments (payment_id, is_paid, is_refunded, paid_at, refunded_at)

CREATE TABLE payments (
    payment_id BIGINT PRIMARY KEY,
    order_id   BIGINT NOT NULL REFERENCES orders (order_id)
);

CREATE TABLE payment_receipts (
    payment_id BIGINT PRIMARY KEY REFERENCES payments (payment_id),
    paid_at    TIMESTAMP NOT NULL
);

CREATE TABLE payment_refunds (
    payment_id  BIGINT PRIMARY KEY REFERENCES payment_receipts (payment_id),
    refunded_at TIMESTAMP NOT NULL
);
```

`payment_refunds` 的外鍵指向 `payment_receipts`，沒有付款紀錄就無法寫入退款，「已退款但尚未付款」無從儲存。付款狀態由資料列是否存在得出，屬於衍生資料，依「衍生資料的即時計算」於查詢時計算，不另設狀態欄位。

轉譯示範三，將只能擇一的付款方式轉為種類欄位與複合外鍵：

```sql
CREATE TABLE payment_methods (
    method_id   BIGINT PRIMARY KEY,
    method_kind VARCHAR(20) NOT NULL
        CHECK (method_kind IN ('Card', 'BankTransfer')),
    UNIQUE (method_id, method_kind)
);

CREATE TABLE card_methods (
    method_id   BIGINT PRIMARY KEY,
    method_kind VARCHAR(20) NOT NULL CHECK (method_kind = 'Card'),
    card_token  VARCHAR(64) NOT NULL,
    FOREIGN KEY (method_id, method_kind)
        REFERENCES payment_methods (method_id, method_kind)
);

CREATE TABLE bank_transfer_methods (
    method_id   BIGINT PRIMARY KEY,
    method_kind VARCHAR(20) NOT NULL CHECK (method_kind = 'BankTransfer'),
    account_ref VARCHAR(64) NOT NULL,
    FOREIGN KEY (method_id, method_kind)
        REFERENCES payment_methods (method_id, method_kind)
);
```

複合外鍵排除同一付款方式兼具兩種變體，但不排除主列缺少變體列；主列與變體列由同一筆交易寫入。

依據 : 資料庫與儲存系統原理知識「ACID 特性」 × 資料模型與狀態管理原理憲章「SD-4.1 讓非法狀態無法被表示」

#### 實踐 : 隔離性與並行寫入

+ 並行交易寫入同一列時以排他鎖互相等待。頻繁更新的欄位與很少更新的欄位分屬不同資料表時，兩者的寫入不爭用同一列，例如庫存數量與商品說明分開存放。
+ 多筆交易以相同順序存取資料表與資料列，可減少互相等待形成的死結，例如依 `product_id` 由小到大扣減庫存。
+ 交易只包含資料庫的讀寫，縮短持有鎖的時間；等待使用者輸入或外部服務的步驟放在交易之外。

依據 : 資料庫與儲存系統原理知識「ACID 特性」

#### 實踐 : 持久性與提交

+ 資料庫回報提交成功後，該交易的修改在當機或斷電後仍保留。依賴該筆資料的後續動作，例如通知客戶，排在提交成功之後。
+ 提交時日誌需刷新至磁碟。大量匯入時，將多列合併為一筆交易可減少刷新次數；單筆交易過大時持有鎖的時間隨之增加，因此以固定列數分批提交。

依據 : 資料庫與儲存系統原理知識「ACID 特性」

### 交易隔離等級

#### 實踐 : 依異常現象選擇隔離等級

選擇的依據是該交易無法容許的異常現象，而非一律採用最高等級。

| 隔離等級 | 髒讀 | 不可重複讀 | 幻讀 | 適合的交易 |
| --- | --- | --- | --- | --- |
| Read Uncommitted | 可能 | 可能 | 可能 | 可接受讀到未提交資料的概略統計 |
| Read Committed | 防止 | 可能 | 可能 | 各陳述式各自成立，不依賴先前讀取結果的交易 |
| Repeatable Read | 防止 | 防止 | 標準允許 | 多次讀取需看到相同資料列的交易 |
| Serializable | 防止 | 防止 | 防止 | 依多列查詢結果決定寫入的交易 |

+ 相同名稱的等級在不同資料庫提供的保證不同；遺失更新與寫入偏斜不在 SQL 標準的定義之內，採用前查閱所用資料庫的實際行為。
+ 能以約束表達的並行規則放在綱要，不依賴隔離等級。例如「同一時段的同一會議室只有一筆預約」以 `(room_id, slot_start)` 的唯一約束表示，兩筆並行交易只有一筆寫入成功。
+ 跨多列的不變條件，例如「每個班次至少一人值班」，在兩筆交易各自讀取後修改不同列時可能發生寫入偏斜；此類交易採用 Serializable，或以鎖定讀取先鎖住同一筆班次資料列。
+ Serializable 的實作可能中止其中一筆衝突的交易，呼叫端重新執行整筆交易，而非只重送最後一個陳述式。

轉譯示範，將「先讀取再寫回」改為單一條件更新，避免遺失更新：

```sql
-- 可能遺失更新 : 兩筆交易皆讀到 5，各自寫回 3
-- SELECT quantity FROM stocks WHERE product_id = 10;
-- UPDATE stocks SET quantity = 3 WHERE product_id = 10;

UPDATE stocks
SET quantity = quantity - 2
WHERE product_id = 10
  AND quantity >= 2;
```

更新列數為 0 時表示庫存不足或商品不存在，由呼叫端處理。

依據 : 資料庫與儲存系統原理知識「交易隔離等級」

### 索引原理

#### 實踐 : 依查詢設計索引

+ 索引由查詢的篩選、排序與回傳欄位推導，先列出查詢再決定索引。
+ 複合索引的欄位順序 : 等值條件的欄位在前，範圍條件或排序的欄位在後。範圍條件之後的欄位不參與定位，只用於過濾。
+ 最左前綴 : `(customer_id, ordered_at)` 已可支援只以 `customer_id` 篩選的查詢，多數情況下不需另建單欄索引；只以 `ordered_at` 篩選的查詢無法由此索引定位。
+ 覆蓋索引 : 查詢頻繁且回傳欄位少時，將回傳欄位納入索引，省去回表讀取資料列。
+ 聚簇鍵 : 以聚簇索引儲存資料列的資料庫中，遞增的鍵使插入集中於索引尾端；隨機值的鍵使插入分散，頁面分裂較多。
+ 欄位運算 : 對索引欄位套用函數後無法匹配一般索引，將條件改寫為欄位本身的範圍，或建立函數索引。
+ 字串比對 : 前綴比對可使用索引，中間與後綴比對無法定位。
+ 成本 : 每個索引在插入、更新與刪除時同步維護，沒有查詢使用的索引只增加寫入成本與儲存空間。選擇性低的欄位單獨建立索引時，最佳化器可能仍採全表掃描。

轉譯示範，將「列出某客戶 2026 年的訂單，由新到舊」轉為索引與查詢：

```sql
CREATE INDEX idx_orders_customer_id_ordered_at
    ON orders (customer_id, ordered_at);

-- 無法以 ordered_at 定位 : 比對對象是函數結果
-- WHERE customer_id = 7 AND EXTRACT(YEAR FROM ordered_at) = 2026

SELECT order_id, ordered_at
FROM orders
WHERE customer_id = 7
  AND ordered_at >= TIMESTAMP '2026-01-01 00:00:00'
  AND ordered_at <  TIMESTAMP '2027-01-01 00:00:00'
ORDER BY ordered_at DESC;
```

`customer_id` 為等值條件，`ordered_at` 為範圍條件，符合的索引項目構成連續區間，且區間內已依 `ordered_at` 排序，不需另行排序。

依據 : 資料庫與儲存系統原理知識「索引原理」

## 治理

+ 效力 : 本指南展開資料模型與狀態管理原理憲章的 SD-4.1（列舉與無效狀態組合）與 SD-4.3（衍生資料的即時計算）；同一事項另有規約規範時，以規約為準；本指南未規範的事項依憲章。
+ 強制約束 : 憲章標示 `NON-NEGOTIABLE` 的條目，本指南與規約僅能加嚴，不得放寬或覆寫。
+ 偏離 : 規約偏離本指南的要求時，須於規約設計時說明衝突與理由；「實踐」段落可由規約自行取捨，須成為要求時先補入憲章再重新生成本指南。
+ 修訂程序 : 修訂經開發人員確認後生效；憲章或知識文件的來源條目變更時，重新生成本指南，並重跑依本指南展開的規約與其後的程式撰寫。
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : 撰寫規約、綱要變更與查詢時，核對「要求」段落；「實踐」段落作為設計參考，不作為不合規的判定依據。
+ 版本紀錄 :
  - 1.0.0 : 初版，收錄 CS-4.1「關聯式資料庫原理」的關聯模型、ACID 特性、交易隔離等級與索引原理。

**Version**: 1.0.0 | **Ratified**: 2026-12-23 | **Last Amended**: 2026-12-23
