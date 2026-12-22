# 資料庫與儲存系統原理知識

## 範疇

收錄資料庫與儲存系統中確保資料持久化、一致性與高併發讀寫的原理，涵蓋電腦科學領域「資料庫與儲存系統原理」的兩個知識條目：CS-4.1 關聯式資料庫原理 ( ACID 特性、交易隔離等級、索引原理 ) 與 CS-4.2 儲存引擎與 NoSQL ( LSM-Tree、鍵值儲存、文件型資料庫、圖形資料庫 )。各條目與子條目詮釋其定義、機制與適用範圍；適用範圍描述機制的作用條件，以及各儲存引擎與資料模型的特性與擅長的存取模式。

## 條目

### CS-4.1 關聯式資料庫原理

+ **定義** : 以關聯模型組織資料的資料庫原理。資料以關聯 ( 資料表 ) 的形式儲存，每個關聯由具有相同屬性 ( 欄位 ) 的元組 ( 資料列 ) 組成，透過關聯代數或 SQL 進行查詢與操作；資料的變更以交易為單位執行，資料的定位由索引加速。
+ **機制** : 關聯式資料庫管理系統由交易管理 ( 並行控制與復原 )、儲存管理 ( 頁面、緩衝池與日誌 )、索引結構與查詢最佳化器組成。交易管理以日誌、鎖與 MVCC 實現 ACID 特性；隔離等級界定並行交易之間可觀察到的彼此影響；索引以 B+Tree 等結構，將按鍵查找的成本由全表掃描降低為與樹高成正比的頁面讀取次數。
+ **適用範圍** : 資料具有固定結構與實體間關聯、多筆資料的變更以單一單位成功或失敗、多個交易並行讀寫同一份資料的情境，例如帳務、訂單與庫存。
+ **相關術語** : 關聯 ( Relation )、元組 ( Tuple )、主鍵、外鍵、正規化、交易 ( Transaction )、SQL、查詢最佳化器
+ **出處** : E. F. Codd，〈A Relational Model of Data for Large Shared Data Banks〉，Communications of the ACM，1970

#### ACID 特性

+ **定義** : 資料庫交易具備的四項性質：原子性 ( Atomicity )、一致性 ( Consistency )、隔離性 ( Isolation )、持久性 ( Durability )。具備 ACID 特性的交易在並行執行與系統故障下，仍使資料庫由一個有效狀態轉移至另一個有效狀態。
+ **機制** :
  - 原子性 : 交易中的所有操作全部生效或全部不生效。資料庫在修改資料前，將修改前的狀態寫入 Undo Log ( 復原日誌 )；交易回滾時，或系統當機後的復原階段，資料庫依 Undo Log 由後往前撤銷未提交交易的修改。以 MySQL InnoDB 為例，插入操作記錄刪除該列所用的資訊，更新與刪除操作記錄舊值；Undo Log 同時是 InnoDB 的 MVCC 讀取舊版本資料的來源。PostgreSQL 不使用 Undo Log，更新時於資料表中保留舊版本的資料列，並以交易的提交狀態判定版本是否可見，未提交或已回滾交易寫入的版本對其他交易不可見。
  - 一致性 : 交易執行前後，資料滿足所有完整性約束 ( 主鍵、唯一、外鍵、檢查約束 ) 與應用定義的不變條件。一致性由資料庫的約束檢查與應用程式的交易邏輯共同達成，原子性、隔離性與持久性是一致性的基礎。此處的一致性與 CAP 定理中的一致性 ( 線性一致性 ) 為不同概念。
  - 隔離性 : 並行執行的交易彼此不干擾，每個交易如同單獨執行。資料庫以鎖與 MVCC 實現隔離性：鎖機制以共享鎖 ( S 鎖 ) 與排他鎖 ( X 鎖 ) 控制對同一資料的並行存取，兩階段鎖定 ( 2PL ) 將交易分為只取得鎖的成長階段與只釋放鎖的收縮階段，使並行排程等價於某個序列排程；MVCC ( 多版本並行控制 ) 為每次寫入保留資料的多個版本，讀取操作依交易的快照 ( 讀取視圖 ) 選擇可見的版本，使讀取不阻塞寫入、寫入也不阻塞讀取。隔離的程度由交易隔離等級界定。
  - 持久性 : 交易一旦提交，其修改在系統當機或斷電後仍然保留。資料庫採用預寫式日誌 ( WAL，Write-Ahead Logging )：資料頁面寫入磁碟之前，描述該修改的日誌記錄先寫入持久性儲存；交易提交時，Redo Log ( 重做日誌 ) 刷新至磁碟 ( fsync ) 後才回報提交成功；當機後的復原階段，資料庫重播 Redo Log，重建已提交但尚未寫入資料頁面的修改。日誌為循序寫入，使提交時寫入的是循序的日誌，資料頁面可延後寫回磁碟；檢查點 ( Checkpoint ) 界定復原時重播日誌的起點。WAL 搭配 Undo 與 Redo 兩類日誌，使緩衝池可在交易提交前將髒頁寫回磁碟 ( Steal )，也可在交易提交時不強制寫回資料頁面 ( No-Force )。
+ **適用範圍** : 原子性與持久性作用於單一資料庫上的交易；跨多個資料庫的交易，其原子性由兩階段提交 ( 2PC ) 等分散式交易協定協調。隔離性的實際程度由所設定的隔離等級決定，Serializable 以外的等級允許部分並行異常。
+ **相關術語** : Undo Log、Redo Log、WAL、檢查點、Steal / No-Force、兩階段鎖定 ( 2PL )、MVCC、共享鎖、排他鎖、死結 ( Deadlock )、完整性約束
+ **出處** : Theo Härder 與 Andreas Reuter，〈Principles of Transaction-Oriented Database Recovery〉，ACM Computing Surveys，1983 ( 提出 ACID 一詞 )；兩階段鎖定：K. P. Eswaran、J. N. Gray、R. A. Lorie、I. L. Traiger，〈The Notions of Consistency and Predicate Locks in a Database System〉，Communications of the ACM，1976；WAL 與復原演算法：C. Mohan 等，〈ARIES: A Transaction Recovery Method Supporting Fine-Granularity Locking and Partial Rollbacks Using Write-Ahead Logging〉，ACM Transactions on Database Systems，1992

#### 交易隔離等級 ( Transaction Isolation Levels )

+ **定義** : SQL 標準以「禁止哪些並行異常現象」界定的四個隔離等級，由弱至強為 Read Uncommitted ( 讀取未提交 )、Read Committed ( 讀取已提交 )、Repeatable Read ( 可重複讀 )、Serializable ( 可序列化 )。等級越高，並行交易之間可觀察到的異常越少。
+ **機制** :
  - 髒讀 ( Dirty Read ) : 交易讀取到另一個尚未提交的交易所寫入的資料；若寫入的交易隨後回滾，讀取到的資料從未真正存在於資料庫中。
  - 不可重複讀 ( Non-Repeatable Read ) : 交易兩次讀取同一資料列，期間另一個交易修改或刪除該列並提交，兩次讀取的結果不同。
  - 幻讀 ( Phantom Read ) : 交易兩次執行相同條件的範圍查詢，期間另一個交易以插入或更新產生符合條件的新資料列並提交，第二次查詢的結果集合出現第一次不存在的資料列。
  - Read Uncommitted : 髒讀、不可重複讀與幻讀皆可能發生；讀取不檢查資料的提交狀態。
  - Read Committed : 防止髒讀，不可重複讀與幻讀可能發生。以 MVCC 實作時，每個陳述式開始時建立新的快照，只讀取已提交的版本。
  - Repeatable Read : 防止髒讀與不可重複讀，SQL 標準允許此等級發生幻讀。以 MVCC 實作時，交易內的一致性讀取沿用同一個快照。MySQL InnoDB 在此等級以快照處理一般讀取，並以 Next-Key Lock ( 記錄鎖加間隙鎖 ) 鎖住鎖定讀取 ( Locking Read )、更新與刪除所掃描的範圍，阻擋其他交易在範圍內插入資料列；PostgreSQL 的 Repeatable Read 以快照隔離實作，不發生幻讀，但允許寫入偏斜 ( Write Skew )。
  - Serializable : 防止髒讀、不可重複讀與幻讀，並行交易的執行結果等價於某個序列執行順序。實作方式包括嚴格兩階段鎖定搭配範圍鎖或述詞鎖，以及可序列化快照隔離 ( SSI )；PostgreSQL 以 SSI 偵測交易之間危險的讀寫相依，並中止其中一個交易。
  - 等級與實作 : SQL 標準界定的是各等級禁止的異常下限，資料庫實作可提供更強的保證，例如 PostgreSQL 的 Read Uncommitted 行為等同 Read Committed。MySQL InnoDB 的預設等級為 Repeatable Read；PostgreSQL、Oracle 與 SQL Server 的預設等級為 Read Committed。
+ **適用範圍** : 隔離等級作用於並行存取相同資料的交易之間。SQL 標準只以髒讀、不可重複讀與幻讀三種異常界定等級，遺失更新 ( Lost Update )、寫入偏斜等異常不在標準的定義之內，各資料庫在相同名稱的等級下提供的實際保證不同。
+ **相關術語** : 快照隔離 ( Snapshot Isolation )、可序列化快照隔離 ( SSI )、讀取視圖 ( Read View )、Next-Key Lock、間隙鎖 ( Gap Lock )、述詞鎖 ( Predicate Lock )、遺失更新、寫入偏斜
+ **出處** : ANSI X3.135-1992 ( SQL-92 ) 定義四個隔離等級與三種異常現象；Hal Berenson 等，〈A Critique of ANSI SQL Isolation Levels〉，ACM SIGMOD，1995 ( 定義快照隔離並補充遺失更新、寫入偏斜等異常 )；Michael J. Cahill、Uwe Röhm、Alan D. Fekete，〈Serializable Isolation for Snapshot Databases〉，ACM SIGMOD，2008 ( 可序列化快照隔離 )

#### 索引原理

+ **定義** : 索引是將鍵值對應至資料列或其位置的資料結構，使資料庫不經全表掃描即可定位資料。關聯式資料庫的索引多以維持鍵順序的 B+Tree 實作，依葉節點儲存的內容分為聚簇索引與非聚簇索引。
+ **機制** :
  - B+Tree 與磁碟 I/O : 磁碟與固態硬碟以區塊為單位讀寫，資料庫以固定大小的頁面 ( MySQL InnoDB 預設 16KB ) 為 I/O 單位，B+Tree 的每個節點對應一個頁面。內部節點只存放鍵與子節點指標，不存放資料列，單一頁面可容納數百至上千個鍵，扇出 ( Fan-out ) 大、樹高低，千萬至數十億筆資料的樹高通常為 3 至 4 層；按鍵查找的頁面讀取次數等於樹高，根節點與上層內部節點通常位於緩衝池中，實際的磁碟讀取次數更少。所有資料位於葉節點，葉節點之間以指標串接成有序鏈結串列，範圍查詢定位起點後沿葉節點循序讀取。插入與刪除以節點分裂與合併維持平衡，所有葉節點位於同一深度。相較之下，二元搜尋樹與紅黑樹的每個節點至多兩個子節點，平衡時樹高與 log₂N 成正比，未平衡的二元搜尋樹樹高最多可達 N；節點分散於不同頁面時，每下降一層即可能產生一次隨機 I/O。雜湊索引支援等值查找，不保留鍵的順序，不支援範圍查詢。
  - 聚簇索引 ( Clustered Index ) : 葉節點直接存放完整的資料列，資料列依索引鍵的順序儲存，每個資料表至多一個聚簇索引。MySQL InnoDB 以主鍵為聚簇索引；未定義主鍵時，採用第一個所有鍵欄位皆為 NOT NULL 的唯一索引；兩者皆無時，以隱藏的 6 位元組列識別碼建立聚簇索引。依聚簇鍵的範圍查詢讀取的是相鄰的頁面；聚簇鍵為隨機值時，插入位置分散於整棵樹，頁面分裂較多。
  - 非聚簇索引 ( Non-Clustered Index ) : 又稱次要索引或二級索引，葉節點存放索引鍵與指向資料列的定位資訊，每個資料表可有多個。在 InnoDB 中，定位資訊為主鍵值，經次要索引取得主鍵後再查詢聚簇索引以取得完整資料列，此步驟稱為回表；在以堆積表 ( Heap Table ) 儲存資料的資料庫 ( 如 PostgreSQL ) 中，所有索引皆為非聚簇索引，定位資訊為資料列的實體位置 ( TID )。
  - 覆蓋索引 ( Covering Index ) : 查詢所用的全部欄位 ( 篩選、排序與回傳欄位 ) 皆包含在某個索引中時，資料庫只讀取該索引即完成查詢，不回表讀取資料列。MySQL 的執行計畫以 Using index 標示；PostgreSQL 稱為僅索引掃描 ( Index-Only Scan )，並依可見性對照表 ( Visibility Map ) 判斷是否略過堆積表；PostgreSQL 11 起與 SQL Server 支援以 INCLUDE 子句將非鍵欄位附加於索引的葉節點。
  - 最左前綴原則 : 複合索引 ( a, b, c ) 依欄位順序排序，先依 a 排序，a 相同時依 b，b 相同時依 c。查詢條件由最左欄位起連續約束欄位時，符合條件的索引項目在 B+Tree 中構成連續區間，索引可直接定位該區間：條件為 a、a 與 b、a 與 b 與 c 時可定位；條件只含 b 或 c 時，符合條件的項目分散於整個索引，B+Tree 無法定位。某欄位使用範圍條件後，其後欄位的值在該區間內不再有序，不參與定位，只用於過濾 ( MySQL 5.6 起的索引條件下推 ( ICP ) 在儲存引擎層以這些欄位過濾 )。字串的前綴比對 ( LIKE 'abc%' ) 對應連續區間，可匹配索引；後綴或中間比對 ( LIKE '%abc' ) 不對應連續區間。對索引欄位套用函數或運算後，比對對象不再是索引中儲存的值，無法匹配索引，函數索引 ( 表達式索引 ) 除外。WHERE 子句中條件的書寫順序不影響匹配，最佳化器依索引的欄位順序比對。ORDER BY 依索引欄位順序排列時，資料庫沿索引順序讀取，不另行排序。MySQL 8.0.13 起的 Skip Scan 在最左欄位的相異值較少時，逐一列舉其值以利用後續欄位。
+ **適用範圍** : B+Tree 索引作用於等值查詢、範圍查詢、前綴比對與排序。每個索引在插入、更新與刪除時同步維護，增加寫入成本與儲存空間；欄位選擇性低 ( 相異值少 ) 時，最佳化器依成本估算可能改採全表掃描。
+ **相關術語** : 頁面 ( Page )、扇出、緩衝池 ( Buffer Pool )、頁面分裂、回表、複合索引、索引條件下推 ( ICP )、選擇性 ( Selectivity )、雜湊索引、函數索引
+ **出處** : Rudolf Bayer 與 Edward McCreight，〈Organization and Maintenance of Large Ordered Indexes〉，Acta Informatica，1972 ( B-Tree )；Douglas Comer，〈The Ubiquitous B-Tree〉，ACM Computing Surveys，1979 ( B+Tree )

### CS-4.2 儲存引擎與 NoSQL

+ **定義** : 儲存引擎是資料庫管理系統中負責資料在磁碟與記憶體中的組織方式、寫入、讀取與索引的元件，同一資料庫可搭配不同的儲存引擎，例如 MySQL 的 InnoDB 與 MyRocks。NoSQL ( Not only SQL ) 泛指不以關聯模型為主要資料模型的資料庫，依資料模型分為鍵值、文件、寬欄 ( Wide-Column ) 與圖形等類型，多數不以固定綱要限制資料結構，且多數支援水平擴展；Cassandra 等寬欄資料庫則以 CQL 資料表定義綱要。
+ **機制** : 儲存引擎依資料的更新方式分為兩類：以 B-Tree / B+Tree 為代表的頁面導向結構，就地更新頁面內容；以 LSM-Tree 為代表的日誌結構，將所有寫入以追加方式循序寫入，再以背景合併整理資料。NoSQL 資料庫的資料模型決定存取單位：鍵值儲存以鍵存取值，文件型資料庫以文件為單位存取並可查詢文件內的欄位，圖形資料庫以節點與關係的遍歷存取資料。
+ **適用範圍** : 儲存引擎的結構決定寫入、讀取與空間三者的成本分布；NoSQL 的資料模型決定資料庫擅長的存取模式，各模型的特性見各子條目。
+ **相關術語** : 就地更新 ( In-Place Update )、追加寫入 ( Append-Only )、綱要彈性 ( Schema-on-Read )、水平擴展、寬欄資料庫

#### LSM-Tree ( Log-Structured Merge-Tree )

+ **定義** : 以寫入最佳化為目的的儲存結構，寫入先累積於記憶體中的有序結構，再批次以循序方式寫入磁碟成為不可變的有序檔案，並以背景合併 ( Compaction ) 整併檔案。RocksDB ( Meta 以 LevelDB 為基礎開發的嵌入式鍵值儲存引擎 )、LevelDB、Cassandra ( 寬欄資料庫 )、HBase 與 Bigtable 以 LSM-Tree 為儲存結構。
+ **機制** :
  - 寫入路徑 : 寫入先追加至預寫式日誌 ( RocksDB 稱 WAL，Cassandra 稱 Commit Log ) 以保證持久性，再寫入記憶體中的有序結構 Memtable ( RocksDB 預設以跳躍串列實作 )。Memtable 達到大小上限後轉為唯讀，並以循序寫入的方式刷新至磁碟，成為 SSTable ( Sorted String Table )。SSTable 寫入後不再修改，更新以寫入新版本表示，刪除以寫入墓碑標記 ( Tombstone ) 表示。所有磁碟寫入皆為循序寫入，使寫入吞吐量不受隨機 I/O 限制。
  - 讀取路徑 : 讀取依序查詢 Memtable、唯讀 Memtable，再由新至舊查詢各層 SSTable，在 LevelDB 與 RocksDB 中，最先找到的版本即為最新值；Cassandra 的一列資料可分散於多個 SSTable，讀取時依各欄位的寫入時間戳記合併出最新值。每個 SSTable 附帶布隆過濾器 ( Bloom Filter ) 與區塊索引；布隆過濾器可判定某個鍵一定不在該檔案中，使讀取略過不含該鍵的檔案。
  - 合併 ( Compaction ) : 背景程序將多個 SSTable 合併排序為新的 SSTable，捨棄被覆寫的舊版本與已過期的墓碑標記，回收空間並減少讀取時查詢的檔案數。分層合併 ( Leveled Compaction ) 將資料分為多層，每層容量約為上一層的固定倍數 ( RocksDB 預設 10 倍 )，L1 及更深各層內的檔案鍵範圍互不重疊，為 LevelDB 與 RocksDB 的預設策略；大小分級合併 ( Size-Tiered Compaction ) 將大小相近的 SSTable 合併，Cassandra 的 SizeTieredCompactionStrategy 採用此方式。
  - 放大現象 : 同一筆資料在多次合併中被重複寫入，形成寫入放大 ( Write Amplification )；一次讀取可能查詢多個檔案，形成讀取放大 ( Read Amplification )；舊版本與墓碑標記在合併前占用空間，形成空間放大 ( Space Amplification )。合併策略決定三者的分布：分層合併的讀取放大與空間放大較低、寫入放大較高；大小分級合併的寫入放大較低、讀取放大與空間放大較高。
+ **適用範圍** : LSM-Tree 擅長寫入密集的存取模式，例如時間序列、日誌、事件流與訊息儲存。點查詢經布隆過濾器篩選後查詢少數檔案，範圍查詢則合併多個檔案的有序結果。合併在背景占用磁碟頻寬與 CPU，合併速度落後於寫入速度時，引擎降低寫入速率 ( Write Stall )。
+ **相關術語** : Memtable、SSTable、Compaction、墓碑標記 ( Tombstone )、布隆過濾器、寫入放大、讀取放大、空間放大、Write Stall
+ **出處** : Patrick O'Neil、Edward Cheng、Dieter Gawlick、Elizabeth O'Neil，〈The Log-Structured Merge-Tree (LSM-Tree)〉，Acta Informatica，1996；Fay Chang 等，〈Bigtable: A Distributed Storage System for Structured Data〉，OSDI，2006 ( Memtable 與 SSTable )；Burton H. Bloom，〈Space/Time Trade-offs in Hash Coding with Allowable Errors〉，Communications of the ACM，1970 ( 布隆過濾器 )

#### 鍵值儲存 ( Key-Value Store )

+ **定義** : 以鍵對應值的資料模型，資料庫依鍵存取值，值的內部結構由資料庫或應用程式解讀。Redis 為記憶體內的鍵值儲存，值可為字串 ( String )、串列 ( List )、雜湊 ( Hash )、集合 ( Set )、有序集合 ( Sorted Set )、串流 ( Stream ) 等資料結構，並提供針對各資料結構的原子操作。
+ **機制** :
  - 單執行緒事件迴圈 : Redis 以單一主執行緒依序執行所有命令，透過 I/O 多工 ( epoll、kqueue 或 select ) 在同一個事件迴圈中監聽大量客戶端連線，事件就緒時讀取請求、執行命令並回寫結果。資料位於記憶體，單一命令的執行時間短，效能瓶頸通常在網路與記憶體而非 CPU；單執行緒執行使命令之間不交錯，每個命令具有原子性，並省去鎖與執行緒切換的成本。MULTI/EXEC 交易與 Lua 腳本執行期間不插入其他客戶端的命令。時間複雜度高的命令 ( 如對大量鍵執行的 KEYS ) 執行期間，其他客戶端的命令皆等待。Redis 6.0 起的 I/O 執行緒負責網路讀寫與協定解析，命令執行仍由主執行緒進行；記憶體釋放 ( UNLINK )、AOF 的 fsync 等耗時工作由背景執行緒處理。
  - RDB 持久化 : 在某個時間點將整個資料集寫成壓縮的二進位快照檔。BGSAVE 以 fork() 建立子行程寫入快照，父行程繼續服務請求，作業系統的寫入時複製 ( Copy-on-Write ) 使父子行程共享未修改的記憶體頁面；SAVE 在主執行緒同步寫入，期間阻塞所有請求。快照可依「若干秒內至少發生若干次寫入」的條件自動觸發。RDB 檔案緊湊，重新啟動時載入速度快；兩次快照之間的寫入在當機時遺失；資料集大時，fork() 本身與寫入時複製產生的記憶體增量造成延遲與額外的記憶體占用。
  - AOF 持久化 : 將每個寫入命令追加至 AOF ( Append Only File )，重新啟動時重播命令以重建資料集。appendfsync 決定刷新磁碟的時機：always 每次寫入皆執行 fsync；everysec ( 預設 ) 每秒執行一次 fsync，當機時最多遺失約一秒的寫入；no 由作業系統決定刷新時機。AOF 重寫 ( BGREWRITEAOF ) 依目前的資料集產生最精簡的命令序列，取代累積的歷史命令以縮小檔案。Redis 4.0 起的混合持久化以 RDB 格式作為 AOF 的開頭、其後追加增量命令；Redis 7.0 起 AOF 由基礎檔、增量檔與清單檔組成 ( Multi-Part AOF )。同時啟用 RDB 與 AOF 時，Redis 以 AOF 重建資料集，因為 AOF 保留的資料較完整。
+ **適用範圍** : 鍵值儲存擅長以已知的鍵進行低延遲的點讀寫，例如快取、工作階段 ( Session ) 儲存、計數器、排行榜 ( 有序集合 )、分散式鎖與速率限制；依值的內容進行條件查詢與跨鍵的關聯查詢，不在此模型的存取方式之內。Redis 的資料集大小受記憶體容量限制，持久化方式決定當機時的資料遺失範圍。
+ **相關術語** : 事件迴圈 ( Event Loop )、I/O 多工、RDB、AOF、fork、寫入時複製 ( Copy-on-Write )、AOF 重寫、appendfsync、Pipeline
+ **出處** : Redis 由 Salvatore Sanfilippo 於 2009 年發布

#### 文件型資料庫 ( Document Database )

+ **定義** : 以文件為儲存單位的資料模型。文件為自我描述的半結構化資料 ( 如 JSON、BSON、XML )，可包含巢狀物件與陣列，以唯一鍵識別並組織於集合 ( Collection ) 中；同一集合內的文件可具有不同結構，綱要於讀取時由應用程式解讀。MongoDB、CouchDB 與 Couchbase 屬於文件型資料庫。
+ **機制** : 一份文件將一個聚合 ( Aggregate ) 的相關資料嵌入同一處儲存，例如訂單與其明細、使用者與其設定，讀取一個聚合為單次存取，不經過資料表聯結。資料庫可對文件內的欄位建立次要索引，包括巢狀欄位與陣列元素 ( MongoDB 稱多鍵索引 )，並以欄位條件查詢與聚合管線處理資料。文件之間的關聯以嵌入或引用表示，引用關係的查詢由應用程式分次查詢，或由資料庫的聯結運算子 ( MongoDB 的 $lookup ) 處理。原子性的基本範圍為單一文件；MongoDB 自 4.0 起支援複本集上的多文件交易，4.2 起擴及分片叢集。
+ **適用範圍** : 文件型資料庫擅長以聚合為單位的讀寫，以及結構多樣或頻繁演進的資料，例如內容管理、產品目錄、使用者設定檔與事件記錄；資料以一對多的樹狀結構為主時，一份文件即涵蓋一次讀取所用的資料。多對多關係以引用表示，查詢時涉及多份文件之間的聯結。
+ **相關術語** : JSON、BSON、集合 ( Collection )、聚合 ( Aggregate )、嵌入 ( Embedding )、引用 ( Reference )、多鍵索引、綱要彈性
+ **出處** : 聚合導向 ( Aggregate-Oriented ) 的資料模型分類：Pramod J. Sadalage 與 Martin Fowler，《NoSQL Distilled》，2012

#### 圖形資料庫 ( Graph Database )

+ **定義** : 以圖結構儲存資料的資料模型，以節點 ( Node，或稱頂點 ) 表示實體，以邊 ( Edge，或稱關係 ) 表示實體之間的連結。屬性圖 ( Property Graph ) 模型中，節點與邊皆可帶有標籤與屬性，例如 Neo4j；RDF 模型以「主詞、述詞、受詞」三元組描述資料。
+ **機制** : 原生圖形儲存採用無索引鄰接 ( Index-Free Adjacency )，每個節點直接存放指向相鄰關係的參照，由一個節點走訪至鄰居的成本與該節點的鄰居數量相關，與資料庫的總資料量無關；關聯式資料庫以聯結表示關係時，每一跳 ( Hop ) 經由索引查找，成本隨資料量以對數成長，查詢深度增加時聯結次數隨之增加。查詢以圖樣式比對與路徑遍歷表達，查詢語言包括 Cypher ( Neo4j，openCypher )、Gremlin ( Apache TinkerPop )、SPARQL ( W3C，用於 RDF ) 與 ISO 標準 GQL。
+ **適用範圍** : 圖形資料庫擅長高度連結資料上的多跳遍歷、可變深度的關係查詢、路徑搜尋與圖樣式比對，例如社群網路、推薦、詐欺偵測、知識圖譜、網路拓樸與權限關係；查詢成本與遍歷觸及的子圖大小相關，涵蓋全部節點的掃描與聚合則走訪整個資料集。
+ **相關術語** : 節點、邊、屬性圖、RDF 三元組、無索引鄰接、遍歷 ( Traversal )、Cypher、Gremlin、SPARQL、GQL
+ **出處** : 無索引鄰接：Ian Robinson、Jim Webber、Emil Eifrem，《Graph Databases》，O'Reilly，2013；GQL：ISO/IEC 39075:2024；RDF 與 SPARQL：W3C 推薦標準

## 治理

+ **文件種類** : 本文件為知識文件，收錄原理、機制、名詞或度量，只描述是什麼、如何運作，不含規範；不標示強度，不適用三層文獻的優先順序與強制約束例外。
+ **用途** : 作為指南的條目來源，提供章節骨架與術語；作為規約的定義來源，提供度量的定義與情境機制的說明。指南與規約的要求來自憲章，本文件不作為展開或微調原則的依據，也不作為規約的條目來源。
+ **衝突** : 指南或規約與本文件矛盾時，不適用優先順序，視為事實錯誤，修正下層文件或本文件。
+ **修訂** : 本文件經開發人員確認才成為依據，以版本控管；修訂時重跑以本文件為條目來源或定義來源的指南與規約，以及其後的程式撰寫。
+ **版本控制** : 版本號依語意版本控制遞增：移除條目或重新界定定義時遞增主要版本；新增條目或子條目、大幅擴充既有條目內容時遞增次要版本；澄清、措詞與拼字修正等非語意改進遞增補丁版本。

**Version**: 1.1.0 | **Ratified**: 2026-12-09 | **Last Amended**: 2026-12-22
