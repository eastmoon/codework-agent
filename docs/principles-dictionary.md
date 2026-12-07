## 電腦科學領域

程式設計師需要理解的電腦科學原理，涵蓋電腦系統、資料結構與演算法、網路通訊與資訊安全、資料庫與儲存系統。以下由底層至高層，詳盡列舉核心原理：

---

### 一、 電腦系統與計算機基礎原理

理解程式碼如何被硬體執行，是效能調校與排查底層問題的基礎。

* **計算機組織與架構：** CPU 指令週期（擷取、解碼、執行）、管線化（Pipelining）、分支預測（Branch Prediction）、多核與超執行緒（Hyper-Threading）。
* **記憶體階層與管理：** 暫存器、L1/L2/L3 快取（Cache Locality 空間與時間局部性）、虛擬記憶體（Virtual Memory）、分頁（Paging）、記憶體對齊（Memory Alignment）、垃圾回收（GC）演算法（標記清除、分代收集）與手動記憶體管理（RAII、指標生命週期）。
* **作業系統原理：**
	* **行程與執行緒：** Context Switch 成本、行程間通訊（IPC）、執行緒安全（Thread Safety）。
	* **並行與同步：** 互斥鎖（Mutex）、讀寫鎖、信號量（Semaphore）、死鎖（Deadlock）四個必要條件與預防、無鎖編程（Lock-free / CAS 原子操作）。
	* **I/O 模型：** 阻塞（Blocking）、非阻塞（Non-blocking）、I/O 多工（`select`、`poll`、`epoll`、`kqueue`）、非同步 I/O（AIO / `io_uring`）。
* **編譯與執行原理：** 詞法分析、語法分析（AST）、中間碼（IR）、最佳化、連結（靜態與動態連結）、即時編譯（JIT）與提前編譯（AOT）。

---

### 二、 資料結構、演算法與計算理論

決定程式處理資料的空間與時間效率。

* **複雜度分析：** 時間與空間複雜度（Big-O、$\Omega$、$\Theta$）、均攤分析（Amortized Analysis）。
* **核心資料結構原理：** 陣列與動態陣列擴容、鏈結串列、雜湊表（Hash Function 與碰撞解決：開放定址法、鏈結法）、樹狀結構（二元搜尋樹、AVL、紅黑樹、B-Tree / B+Tree、Trie）、圖（鄰接矩陣與串列）、堆積（Heap）。
* **核心演算法範式：** 分治法（Divide and Conquer）、動態規劃（DP，重疊子問題與最佳子結構）、貪婪演算法、回溯法（Backtracking）、圖論搜尋（BFS、DFS、Dijkstra、A*、拓撲排序）。
* **有限狀態機（FSM）：** 狀態定義、事件觸發與轉移表，廣泛用於協定解析、UI 狀態與業務工作流。

---

### 三、 網路通訊與資訊安全原理

現代軟體幾乎皆透過網路協作，必須掌握傳輸機制與防禦邊界。

* **網路協定堆疊（OSI 與 TCP/IP 模型）：**
	* **傳輸層：** TCP 三次握手與四次揮手、滑動視窗、擁塞控制（Slow Start、Congestion Avoidance）、UDP 特性與 QUIC 協定。
	* **應用層：** DNS 解析與快取階層、HTTP/1.1（隊頭阻塞）、HTTP/2（多工複用）、HTTP/3、WebSocket、gRPC（Protobuf 二進位序列化）。
* **安全與密碼學基礎：**
	* **加解密與雜湊：** 對稱加密（AES）、非對稱加密（RSA、ECC）、單向雜湊（SHA-256）與加鹽（Salting）、數位簽章與憑證鏈（PKI / TLS 握手流程）。
	* **身分驗證與授權：** Session/Cookie、JWT 結構與風險、OAuth 2.0 與 OIDC 流程、RBAC 與 ABAC 權限模型。
	* **常見漏洞防禦（OWASP Top 10）：** SQL 注入、XSS、CSRF、SSRF 與不安全的反序列化。

---

### 四、 資料庫與儲存系統原理

確保資料持久化、一致性與高併發讀寫的關鍵。

* **關聯式資料庫原理：**
	* **ACID 特性：** 原子性（透過 Undo Log 實現）、一致性、隔離性（透過鎖與 MVCC 實現）、持久性（透過 Redo Log / WAL 實現）。
	* **交易隔離等級：** Read Uncommitted、Read Committed、Repeatable Read、Serializable，以及對應解決的髒讀、不可重複讀與幻讀。
	* **索引原理：** B+Tree 結構為何適合磁碟 I/O、聚簇索引（Clustered Index）與非聚簇索引、覆蓋索引（Covering Index）與最左前綴原則。
* **儲存引擎與 NoSQL：** LSM-Tree（Log-Structured Merge-Tree，寫入最佳化，用於 RocksDB、Cassandra）、鍵值儲存（Redis 單執行緒事件迴圈與持久化 RDB/AOF）、文件型與圖形資料庫適用場景。

---

## 軟體工程領域

軟體工程原理涵蓋軟體設計原則與程式設計範式、分散式系統架構，以及從開發到上線的工程實踐。以下詳盡列舉核心原理：

---

### 一、 軟體設計原則與程式設計範式

維持程式碼可讀性、可擴充性與可維護性的核心方法論。

* **SOLID 物件導向設計原則：**
	* **SRP（單一職責原則）：** 一個模組或類別只應有一個改變的理由。
	* **OCP（開放封閉原則）：** 對擴充開放，對修改關閉。
	* **LSP（里氏替換原則）：** 子型別必須能夠替換其父型別而不破壞程式正確性。
	* **ISP（介面隔離原則）：** 不應強迫客戶端依賴它不使用的方法。
	* **DIP（依賴反轉原則）：** 高階模組不應依賴低階模組，兩者皆應依賴抽象。
* **通用軟體設計原則：**
	* **DRY（Don't Repeat Yourself）：** 知識與邏輯在系統中應有單一明確的表示。
	* **KISS（Keep It Simple, Stupid）：** 避免過度設計，保持架構與實作簡單。
	* **YAGNI（You Aren't Gonna Need It）：** 僅實作當前確定需要的功能，不為假設的未來需求預寫程式碼。
	* **高內聚、低耦合（High Cohesion, Low Coupling）：** 相關邏輯集中，模組間依賴最小化。
	* **組合優於繼承（Composition over Inheritance）：** 透過介面與物件組合達成行為複用，避免深層繼承樹的脆弱性。
	* **迪米特法則（Law of Demeter / 最少知識原則）：** 物件應對其他物件保持最少了解，避免鏈式深層呼叫。
* **程式設計範式（Paradigms）：** 命令式（Imperative）、物件導向（OOP：封裝、繼承、多型）、函數式（FP：純函數、不可變性 Immutability、高階函數、無副作用）、響應式（Reactive：資料流與非同步事件傳播）。
* **領域驅動設計（DDD）：** 通用語言（Ubiquitous Language）、限界上下文（Bounded Context）、實體（Entity）、值物件（Value Object）、聚合根（Aggregate Root）與領域事件（Domain Event）。

---

### 二、 分散式系統與微服務架構原理

當單機無法承受流量或資料量時，跨節點協作的核心理論。

| 核心理論 / 機制 | 關鍵概念與解決的問題 |
| --- | --- |
| **CAP 定理與 PACELC** | 分區容錯（P）發生時，必須在一致性（C）與可用性（A）之間取捨；無分區時則在延遲（L）與一致性（C）間權衡。 |
| **BASE 理論** | 基本可用（Basically Available）、軟狀態（Soft State）、最終一致性（Eventual Consistency），作為 ACID 的分散式替代方案。 |
| **共識演算法** | Paxos、Raft（Leader 選舉、日誌複製），確保多節點對狀態達成一致（用於 etcd、Consul）。 |
| **分散式交易** | 兩階段提交（2PC）、TCC（Try-Confirm-Cancel）、Saga 模式（編排與協同）、本地訊息表與 Outbox Pattern。 |
| **高可用與容錯機制** | 熔斷（Circuit Breaker）、降級（Degradation）、限流（Rate Limiting：令牌桶、漏桶、滑動視窗）、重試與指數退避（Exponential Backoff + Jitter）。 |
| **資料分片與路由** | 水平分表/分庫（Sharding）、一致性雜湊（Consistent Hashing，減少節點增減時的資料遷移量）。 |
| **快取策略與問題** | Cache-Aside、Write-Through、Write-Back；快取穿透（布隆過濾器）、快取擊穿（互斥鎖）、快取雪崩（隨機過期時間）。 |
| **冪等性（Idempotency）** | 確保同一請求重複執行多次與執行一次結果相同（透過唯一請求 ID、狀態機或樂觀鎖實現）。 |

---

### 三、 軟體工程、測試與可觀測性原理

確保軟體從開發到上線運作都能穩定交付與持續演進的工程規範。

* **版本控制與協作：** Git 底層物件模型（Blob、Tree、Commit、DAG 有向無環圖）、分支策略（Trunk-Based Development、GitHub Flow）。
* **自動化測試金字塔：** 單元測試（隔離外部依賴、Mock/Stub）、整合測試、端對端測試（E2E）、契約測試（Contract Testing），以及測試驅動開發（TDD）的「紅－綠－重構」循環。
* **CI/CD 持續整合與部署：** 不可變基礎設施（Immutable Infrastructure）、藍綠部署（Blue-Green）、金絲雀發布（Canary Release）與功能開關（Feature Flags）。
* **可觀測性三大支柱（Observability）：**
	* **Metrics（指標）：** 聚合數值監控（延遲、流量、錯誤率、飽和度，即四大黃金訊號）。
	* **Logs（日誌）：** 結構化離散事件紀錄。
	* **Traces（分散式追蹤）：** 透過 Trace ID 與 Span 還原跨服務請求的完整呼叫鏈與瓶頸。

---

## 軟體分析領域

軟體分析（Software Analysis，涵蓋需求工程、系統分析與領域建模）的核心目標，是將模糊的商業問題轉化為精確、無歧義且可驗證的系統規格。以下從問題界定、需求工程、建模抽象、系統邊界與品質驗證五個維度，詳盡列舉所須遵循的原理：

---

### 一、 問題空間與系統思維原理

在提出任何技術解決方案之前，先釐清「真正要解決的問題」與「系統在環境中的位置」。

* **問題空間與解決方案空間分離（Separation of Problem and Solution Spaces）：**
	* 分析階段專注於 **What（系統必須達成什麼目的）** 與 **Why（商業價值為何）**，嚴格避免過早陷入 **How（使用哪種資料庫、框架或 UI 細節）**，防止技術偏見限制業務可能性。
* **根本原因分析（Root Cause Analysis / 5 Whys）：**
	* 區分使用者的「表面請求（Surface Request）」與「底層真實需求（Underlying Need）」。使用者常會直接提出自己想像的解決方案（例如「給我一個匯出 Excel 按鈕」），分析師須追問背後目的（其實是為了做跨部門月結核對）。
* **康威定律（Conway's Law）：**
	* 系統的架構與模組邊界，最終會反映設計該系統的組織溝通結構。進行系統分析時，必須將部門職責、權限劃分與跨團隊協作流程納入邊界設計考量。
* **系統邊界與上下文隔離（System Context & Boundary Definition）：**
	* 明確劃分「系統內部負責處理的範圍（In-Scope）」、「外部系統或人工處理的範圍（Out-of-Scope）」以及「系統與外部環境的互動介面（External Actors & Interfaces）」。



---

### 二、 需求工程與優先級原理

確保需求從收集、整理到變更管理都具備可追蹤性與商業價值對齊。

* **優良需求的六大準則（IEEE 830 / ISO/IEC/IEEE 29148）：**
	* **明確性（Unambiguous）：** 每條需求只能有一種解讀方式，避免使用「快速」、「友善」、「大約」等主觀形容詞。
	* **完整性（Complete）：** 涵蓋正常流程（Happy Path）、替代流程（Alternative Flows）以及異常與錯誤處理（Exception Flows）。
	* **一致性（Consistent）：** 需求之間不得存在邏輯衝突或術語定義矛盾。
	* **可驗證性（Verifiable）：** 必須能透過測試、檢查或量化指標證明系統已滿足該需求（即具備明確的驗收條件 Acceptance Criteria）。
	* **可追蹤性（Traceable）：** 需求應具備唯一識別碼，能向上追溯至商業目標，向下追溯至設計規格、程式碼與測試案例（需求追蹤矩陣 RTM）。
	* **必要性與可行性（Necessary & Feasible）：** 符合真實業務痛點，且在現有技術、預算與法規限制下可實現。
* **雙向需求分解原理：**
	* **由上而下（Top-Down）：** 從商業目標（Business Goals）拆解為史詩（Epics）、使用者故事（User Stories）與具體功能規格，確保不偏離戰略方向。
	* **由下而上（Bottom-Up）：** 從現有表單、遺留系統（Legacy System）資料欄位與第一線人員日常操作反推，避免遺漏隱藏的業務規則。
* **價值驅動與優先級排序原理：**
	* 依據商業價值、風險程度與實作成本排序（如 MoSCoW 法則：Must-have, Should-have, Could-have, Won't-have），優先處理高價值或高不確定性的核心路徑。

---

### 三、 抽象化、建模與結構分解原理

面對複雜業務邏輯時，透過結構化方法降低認知負荷並精確表達規則。

* **關注點分離（Separation of Concerns, SoC）：**
	* 將系統拆分為職責互不重疊的獨立維度，例如將「核心業務規則（Domain Logic）」、「工作流狀態（Workflow）」、「權限控制（Authorization）」與「外部介面整合（Integration）」分開分析。
* **資訊隱藏與抽象化（Abstraction & Information Hiding）：**
	* 在業務分析層級隱藏實作細節，只暴露對業務流程有意義的狀態、輸入與輸出；對不同利害關係人提供不同抽象層級的視圖（高階主管看價值流，開發者看狀態機與資料模型）。
* **通用語言（Ubiquitous Language, DDD 核心原理）：**
	* 業務專家、分析師與工程師必須在溝通、文件與程式碼中使用完全一致的領域術語（Glossary），消除「業務說一種話、工程師翻譯成另一種話」造成的資訊失真。
* **多維度正交建模（Orthogonal Multi-View Modeling）：**
	* 單一視角無法完整描述複雜系統，必須從三個互補維度交叉驗證：

| 建模維度 | 核心關注點 | 常用分析工具 / 模型 |
| --- | --- | --- |
| **結構視角（Static / Data）** | 系統中有哪些核心概念、屬性、關聯與基數（1:1, 1:N, N:M）？ | 實體關聯圖（ERD）、領域模型（Domain Model）、資料字典 |
| **行為視角（Dynamic / Process）** | 業務流程如何推進？事件如何觸發狀態改變？ | 業務流程圖（BPMN）、活動圖（Activity Diagram）、循序圖（Sequence Diagram） |
| **狀態視角（State / Lifecycle）** | 核心業務實體（如訂單、合約）在生命週期中有哪些合法狀態與轉移條件？ | 有限狀態機（State Machine Diagram）、狀態轉移表 |

* **正規化與單一事實來源（Normalization & Single Source of Truth, SSOT）：**
	* 在分析資料模型時，確保每項業務事實與主數據（Master Data）只有一個權威定義與儲存來源，避免多處重複定義導致資料不一致。

---

### 四、 非功能性需求（NFR）與約束條件原理

許多系統失敗並非功能缺失，而是分析階段忽略了運行環境的品質屬性與邊界條件。

* **品質屬性權衡原理（Quality Attribute Trade-offs）：**
	* 非功能性需求（效能、可用性、安全性、可維護性、擴充性）彼此之間常存在互斥性（例如極高的一致性通常會犧牲部分可用性與延遲）。分析時必須量化指標（如 P99 延遲、RTO/RPO、併發數），而非籠統要求「系統要穩定」。
* **邊界條件與極端情境分析（Boundary & Edge Case Analysis）：**
	* 針對數值上下限、空值（Null/Empty）、併發衝突（兩人同時修改同一筆資料）、網路中斷重試、時區與幣別精度、歷史資料遷移（Data Migration）進行預先分析。
* **合規與安全左移原理（Compliance & Security by Design）：**
	* 在分析階段即納入法規遵循（如個資法、GDPR、行業資安規範）、稽核軌跡（Audit Trail，誰在何時修改了什麼資料）與最小權限原則，而非上線前才補救。

---

### 五、 驗證、溝通與演進管理原理

軟體分析不是一次性產出靜態文件，而是持續消除假設與不確定性的過程。

* **早期驗證與快速回饋（Early Validation & Prototyping）：**
	* 透過低保真線框圖（Wireframe）、流程走查（Walkthrough）或概念驗證（PoC）讓利害關係人在開發前「看見」需求，修正認知落差的成本在分析階段最低。
* **假設顯性化原理（Explicit Assumption Management）：**
	* 分析過程中所有未經證實的推測（例如「假設外部 API 每天只會呼叫 1,000 次」或「假設客戶都有統一編號」）都必須明確記錄為「假設（Assumptions）」並指派專人驗證，避免隱性假設成為專案地雷。
* **變更影響分析（Change Impact Analysis）：**
	* 當需求發生變更時，依據需求追蹤關係評估該變更對上下游模組、既有資料結構、外部介面及測試範圍的連鎖影響，再決定是否納入範疇。

---

## 軟體設計領域

軟體設計（Software Design，涵蓋系統架構設計、模組與類別設計、介面與資料設計）的核心目標，是將「分析階段釐清的需求規格（What）」轉化為「可落地、易維護、具擴充性且符合品質屬性的技術藍圖（How）」。

以下由高層架構、模組與物件設計、介面與契約、資料與狀態管理，到演進與韌性五個維度，詳盡列舉軟體設計所需遵循的核心原理：

---

### 一、 系統架構與巨觀結構原理

決定系統的整體骨架、邊界劃分與跨模組協作方式，錯誤的架構決策後期修改成本極高。

* **關注點分離（Separation of Concerns, SoC）：**
	* 將系統依據不同的職責與變化頻率拆分為獨立層次或模組（例如將表現層、業務邏輯層、資料存取層分離），使單一維度的技術替換（如更換資料庫或前端框架）不致波及核心業務規則。
* **分層與依賴方向控制（Layered & Clean / Hexagonal Architecture）：**
	* **依賴規則（Dependency Rule）：** 原始碼的依賴方向必須單向指向「更穩定、更抽象的核心領域（Domain）」。外圍基礎設施（資料庫、Web 框架、第三方 API）應依賴內部業務介面，而非核心業務依賴外部工具。
* **限界上下文與模組化邊界（Bounded Context & Modularity）：**
	* 依據業務語意與資料所有權劃分自治模組或微服務。每個模組對外隱藏內部實作與資料表，僅透過明確定義的 API 或領域事件（Domain Events）溝通，避免成為「分散式單體（Distributed Monolith）」。
* **架構權衡與適度設計（Architectural Trade-offs & Right-Sizing）：**
	* 沒有完美的架構，所有設計皆是在效能、一致性、可用性、開發速度與維運成本之間取捨。優先採用「模組化單體（Modular Monolith）」驗證業務邊界，僅在團隊規模、部署獨立性或吞吐量確實需要時才拆分為微服務。

---

### 二、 模組、元件與物件導向設計原理

控制程式碼層級的複雜度，確保邏輯易於理解、測試與擴充。

* **高內聚、低耦合（High Cohesion, Low Coupling）：**
	* **高內聚：** 機能相關、操作相同資料或因同一原因修改的程式碼應集中於同一模組。
	* **低耦合：** 模組間僅透過窄小、穩定的抽象介面互動，減少跨模組的直接依賴與連鎖修改（Ripple Effect）。

* **SOLID 設計五原則：**

| 原則 | 核心定義 | 設計實踐重點 |
| --- | --- | --- |
| **SRP（單一職責原則）** | 一個類別或模組應該只有一個引起它變化的原因（對應單一業務角色或利害關係人）。 | 避免將業務計算、資料持久化與格式序列化混寫在同一個類別中。 |
| **OCP（開放封閉原則）** | 軟體實體（類別、模組、函數）應該對擴充開放，對修改關閉。 | 透過策略模式（Strategy）、外掛機制或介面抽象新增行為，而非不斷修改既有的 `if/else` 或 `switch`。 |
| **LSP（里氏替換原則）** | 子型別（Subtype）必須能夠完全替換其父型別（Base Type），且不破壞程式原有的行為語意。 | 子類別不應縮減父類別的前置條件、放寬後置條件，或拋出父類別未宣告的意外異常。 |
| **ISP（介面隔離原則）** | 客戶端不應被迫依賴它不需要的方法；多個專用介面優於一個臃腫的通用介面。 | 將龐大的 `Service` 介面拆分為角色專用的小介面（如 `Readable` 與 `Writable`）。 |
| **DIP（依賴反轉原則）** | 高階模組不應依賴低階模組，兩者皆應依賴抽象；抽象不應依賴細節，細節應依賴抽象。 | 透過依賴注入（Dependency Injection, DI）將具體實作（如 `MySQLRepository`）注入高階業務服務中。 |

* **包（Package / Module）內聚與耦合六原則（Robert C. Martin）：**
	* **內聚三原則：** 重用發布等價原則（REP）、共同閉包原則（CCP，會同時修改的類別放同一包）、共同重用原則（CRP，不強迫使用者依賴用不到的類別）。
	* **耦合三原則：** 無環依賴原則（ADP，模組依賴圖必須為有向無環圖 DAG，嚴禁循環依賴）、穩定依賴原則（SDP，朝更穩定的方向依賴）、穩定抽象原則（SAP，越穩定的模組應越抽象）。
* **組合優於繼承（Composition over Inheritance）：**
	* 繼承屬於編譯期靜態強耦合，且容易破壞封裝；優先透過「持有介面參考並委派行為（Delegation）」的物件組合方式達成功能複用。
* **最小知識原則 / 迪米特法則（Law of Demeter, LoD）：**
	* 每個單元對其他單元應保持最少了解，只與「直接朋友」對話，避免出現 `a.getB().getC().doSomething()` 這類暴露內部結構的鏈式呼叫（Train Wreck）。



---

### 三、 介面、契約與抽象設計原理

介面是系統中最難修改的部分，良好的介面設計能大幅降低協作摩擦。

* **資訊隱藏與封裝（Information Hiding & Encapsulation）：**
	* 暴露「做什麼（Intent）」而非「怎麼做（Implementation）」。預設將所有成員與狀態設為私有（Private），僅開放維持不變量（Invariants）所需的最小公開操作。
* **契約式設計（Design by Contract, DbC）：**
	* 明確定義每個介面方法的**前置條件（Preconditions）**、**後置條件（Postconditions）**與**類別不變量（Invariants）**，在系統邊界執行「快速失敗（Fail-Fast）」驗證，防止無效狀態在系統內部擴散。
* **最小驚訝原則（Principle of Least Astonishment, POLA）：**
	* 函式名稱、參數順序、回傳值與錯誤行為必須符合開發者直覺與領域慣例（例如 `getX()` 不應偷偷修改資料庫狀態，查詢無結果時一致回傳空集合而非偶爾回傳 `null`）。
* **命令查詢職責分離（CQS / CQRS）：**
	* **方法層級（CQS）：** 每個方法要麼是改變狀態的「命令（Command，不回傳資料）」，要麼是回傳資料的「查詢（Query，無副作用）」，兩者不混為一談。
	* **架構層級（CQRS）：** 當讀寫負載或模型複雜度差異極大時，將寫入模型（強調業務規則與一致性）與讀取模型（強調查詢效能與扁平化視圖）分離設計。
* **Postel 法則（寬容原則 / Robustness Principle）：**
	* 「對自己發送的資料保持嚴格（嚴格遵守格式與契約），對接收的外部輸入保持寬容（妥善處理多餘欄位或非預期格式）」，特別適用於跨服務 API 與協定版本演進。



---

### 四、 資料模型與狀態管理原理

邏輯往往圍繞資料而生，簡潔嚴謹的資料結構能消除大量條件判斷程式碼。

* **讓非法狀態無法被表示（Make Illegal States Unrepresentable）：**
	* 善用強型別系統、值物件（Value Objects，如 `Email`、`Money`）、列舉（Enums）與代數資料型別（ADT / Tagged Unions），在編譯期即杜絕無效狀態組合（例如「已退款但尚未付款」）。
* **不可變性優先（Immutability by Default）：**
	* 將資料結構與值物件設計為不可變（建立後狀態不可更改，修改時回傳新實例），可大幅降低多執行緒併發競爭風險，並使程式行為更易於推理與除錯。
* **單一事實來源（Single Source of Truth, SSOT）：**
	* 每份核心狀態應只有一個權威儲存位置；可透過計算得出的衍生資料（Derived Data）應即時計算或透過明確的同步機制更新，避免手動在多處維護相同狀態副本。
* **顯式狀態機設計（Explicit State Machine）：**
	* 對於具有複雜生命週期的實體，將狀態與合法轉移路徑封裝為明確的狀態機或狀態模式（State Pattern），避免散落各處的布林旗標（如 `isPaid`、`isCancelled`、`isShipped` 組合爆炸）。



---

### 五、 容錯、可演進性與簡潔性原理

確保系統在真實生產環境的異常中存活，並能隨時間持續演進而不腐化。

* **為失敗而設計（Design for Failure）：**
	* 假設網路必然會延遲或中斷、外部相依服務必然會超時或回傳錯誤。所有外部呼叫皆須設計**超時（Timeout）**、**有限重試（Bounded Retry with Backoff）**、**熔斷（Circuit Breaker）**與**優雅降級（Graceful Degradation）**。
* **冪等性設計（Idempotency）：**
	* 所有寫入型 API、訊息消費者（Message Consumer）與排程任務皆應設計為冪等，確保在網路重試或訊息重複投遞時不會產生重複扣款或重複建單。
* **可測試性設計（Design for Testability）：**
	* 將純粹業務邏輯（Pure Logic）與外部副作用（I/O、時間 `Clock`、隨機數 `Random`）隔離，使核心規則無需啟動資料庫或網路即可進行毫秒級的單元測試。
* **可觀測性內建（Observability by Design）：**
	* 在設計階段即規劃關鍵業務事件日誌、錯誤分類碼、健康檢查端點（Health Check）與分散式追蹤上下文傳遞（Trace Context Propagation），而非事後補加除錯輸出。
* **簡潔性三原則（KISS、YAGNI、DRY 的平衡）：**
	* **KISS：** 在滿足需求的前提下選擇最簡單的設計，複雜度必須由實際需求證明其必要性。
	* **YAGNI：** 不為推測的未來需求預留過多抽象層；過早抽象（Premature Abstraction）比適度重複更難維護。
	* **DRY：** 消除「業務知識與規則的重複」，但對於僅是結構巧合相似、未來會朝不同方向演進的程式碼，應保留獨立性而非強行合併。

---

## 程式編寫領域

程式撰寫（Coding / Implementation，涵蓋程式碼風格、物件與函式實作、設計模式應用、壞味道識別與防禦性編程）的核心目標，是將「軟體設計的技術藍圖」轉化為**人類易於閱讀、機器高效執行、且能安全演進的高品質原始碼**。

以下由程式碼微觀風格、函式與結構控制、設計模式（Design Patterns）、程式碼壞味道（Code Smells）與重構、防禦性與效能實作五個維度，詳盡列舉程式撰寫所須遵循的核心原理：

---

### 一、 整潔程式碼（Clean Code）與可讀性原理

程式碼被閱讀的次數遠多於被撰寫的次數，可讀性直接決定維護成本。

* **意圖導向命名（Intention-Revealing Naming）：**
	* 變數、函式與類別名稱應直接說明「它代表什麼」與「它做什麼」，無需依賴註解解釋。
	* **慣例對齊：** 類別與型別使用名詞（如 `OrderProcessor`），函式使用動詞或動詞片語（如 `calculateTotalTax()`），布林值使用 `is`、`has`、`can` 開頭（如 `isEligibleForDiscount`）。避免 `data`、`info`、`temp`、`flag` 等空泛字眼與單字母變數（極短迴圈索引除外）。
* **童子軍規則（The Boy Scout Rule）：**
	* 「離開營地時，讓它比你來時更乾淨。」每次修改既有檔案時，順手改善一處模糊命名、抽出一段重複邏輯或移除死碼（Dead Code），持續對抗技術債累積。
* **認知負荷最小化（Minimizing Cognitive Load）：**
	* **早返回 / 衛語句（Guard Clauses / Early Return）：** 在函式開頭先檢查無效條件並直接 `return` 或拋出異常，消除深層巢狀 `if-else` 金字塔（Arrow Anti-pattern）。
	* **單一抽象層級原則（SLAP, Single Level of Abstraction Principle）：** 同一個函式內的所有敘述應處於相同的業務或技術抽象層級，不應將高階業務流程（如 `validateOrder()`）與低階字串位元操作混寫在同一區塊。
	* **解釋性變數（Explanatory Variables）：** 將複雜的布林條件或數學運算式拆解為具明確語意的區域變數，讓條件判斷讀起來像自然語言。
* **自我文件化與有效註解（Self-Documenting Code & Meaningful Comments）：**
	* 註解應用於解釋 **Why（背後的業務規則、演算法取捨、規避外部 Bug 的原因）**，而非重複描述 **What（程式碼表面正在做的事）**。過時或與程式碼矛盾的註解比沒有註解更具誤導性。

---

### 二、 函式、控制流與局部結構原理

確保每個執行單元精簡、確定性高且易於局部推理（Local Reasoning）。

* **短小且單一職責的函式（Small & Focused Functions）：**
	* 每個函式只完成一件事，參數數量盡量控制在 0～3 個以內；當參數過多時，應封裝為參數物件（Parameter Object）。避免使用「布林旗標參數（Boolean Flag Arguments）」（如 `render(true)`），應拆分為兩個語意明確的函式（如 `renderForPrint()` 與 `renderForScreen()`）。
* **副作用隔離與純函式優先（Side-Effect Isolation & Pure Functions）：**
	* 核心業務計算盡量寫成「相同輸入永遠產生相同輸出、且不修改外部狀態」的純函式；將資料庫讀寫、網路請求、系統時間讀取與檔案 I/O 集中推移至程式邊界（Functional Core, Imperative Shell）。
* **最小化狀態與變數生命週期（Minimize Scope & Mutability）：**
	* 預設使用不可變宣告（如 `const`、`final`、`readonly`），僅在確實需要變更時才使用可變變數；將變數宣告在最接近首次使用的位置，縮小作用域以降低意外修改的風險。
* **消除魔術數字與字串（No Magic Numbers / Strings）：**
	* 所有具備業務含義的常數、狀態碼或閾值，皆須定義為具名的常數（Constant）或列舉（Enum），確保單一修改點與語意清晰。

---

### 三、 設計模式（Design Patterns）應用原理

設計模式是針對特定物件協作痛點的經驗總結，重點在於「識別變化點並加以封裝」，而非為套用而套用。

| 模式分類 | 代表模式 | 解決的程式撰寫痛點 |
| --- | --- | --- |
| **創建型（Creational）** | **Factory Method / Abstract Factory**<br><br>**Builder**<br><br>**Singleton**（謹慎使用） | 將「物件實例化與組裝細節」與「業務使用邏輯」解耦；解決多可選參數建構子（Telescoping Constructor）的可讀性與不可變物件組裝問題。 |
| **結構型（Structural）** | **Adapter（轉接器）**<br><br>**Decorator（裝飾者）**<br><br>**Facade（外觀）**<br><br>**Proxy（代理）** | 在不修改既有類別原始碼的前提下，轉換不相容的第三方介面、動態疊加橫切職責（如快取、日誌、重試）、或為複雜子系統提供簡潔入口。 |
| **行為型（Behavioral）** | **Strategy（策略）**<br><br>**State（狀態）**<br><br>**Observer（觀察者）**<br><br>**Command（命令）**<br><br>**Template Method（模板方法）** | 消除龐大的條件分支（`if/else` 或 `switch`），將可互換的演算法、狀態轉移邏輯或事件通知機制封裝為獨立可擴充的物件。 |

* **模式選用準則：** 先寫出直接清晰的實作，當業務規則確實出現「第二或第三種變體（Rule of Three）」且導致既有程式碼頻繁修改時，再重構引入對應的設計模式，避免過度設計（Over-Engineering）。

---

### 四、 程式碼壞味道（Code Smells）識別與重構原理

壞味道是程式碼結構深層問題的表面徵兆，是觸發重構（Refactoring）的客觀訊號：

* **膨脹類（Bloaters）：**
	* **過長函式（Long Method）與上帝類別（God Class / Large Class）：** 單一檔案或類別承擔過多職責，應透過「提煉函式（Extract Method）」與「提煉類別（Extract Class）」拆解。
	* **基本型別偏執（Primitive Obsession）：** 過度使用 `string` 或 `int` 表示具備驗證規則的領域概念（如電話號碼、貨幣金額、身分證號），應重構為值物件（Value Object）。
* **物件導向濫用（Object-Orientation Abusers）：**
	* **重複的條件分支（Repeated Switches）：** 相同的型別判斷或狀態 `switch` 散落於多處，應透過多型（Polymorphism）或策略／狀態模式取代。
	* **被拒絕的遺贈（Refused Bequest）：** 子類別僅繼承父類別極少數方法或覆寫為空實作，應改用「組合與委派（Composition & Delegation）」取代繼承。
* **變更阻礙（Change Preventers）：**
	* **發散式變化（Divergent Change）：** 一個類別因為多種不同原因（如改資料庫、改報表格式、改稅率）而頻繁被修改——違反單一職責原則（SRP）。
	* **霰彈式修改（Shotgun Surgery）：** 每當進行一項小業務變更時，必須同時修改十幾個不同檔案的零散程式碼——代表相關邏輯內聚性不足，應集中封裝。
* **耦合過緊（Couplers）：**
	* **依戀情結（Feature Envy）：** 某個函式存取另一個物件資料的次數遠多於存取自身所屬物件，代表該行為應該搬移（Move Method）到資料所在的類別中。
	* **訊息鏈（Message Chains）：** 連續呼叫多層 getter（`a.getB().getC().getD()`），暴露內部結構並導致高度脆弱耦合。

---

### 五、 防禦性編程、錯誤處理與資源安全原理

確保程式碼面對異常輸入、併發競爭與系統資源限制時仍能維持正確性與穩定性。

* **不信任外部輸入與快速失敗（Zero-Trust Input & Fail-Fast）：**
	* 所有來自使用者介面、外部 API、設定檔或訊息佇列的輸入，皆須在系統邊界驗證型別、長度、範圍與格式；一旦發現違反前置條件，立即中止執行並回報明確錯誤，避免髒資料污染內部狀態。
* **異常處理紀律（Exception Handling Discipline）：**
	* **禁止吞沒異常（Never Swallow Exceptions）：** 絕不寫空的 `catch (Exception e) {}`，至少須記錄完整上下文日誌或轉換為具備業務語意的領域異常向上傳遞。
	* **不使用異常控制正常流程：** 異常機制僅用於非預期的錯誤狀況，可預期的業務分支（如查無資料、餘額不足）應透過明確的回傳型別（如 `Option`/`Result` 模式或特定狀態物件）表達。
* **確定性資源管理（Deterministic Resource Management）：**
	* 檔案控制代碼（File Handles）、資料庫連線、網路 Socket 與互斥鎖（Locks）等非記憶體資源，必須透過語言提供的自動釋放機制管理（如 Python 的 `with`、C#/Java 的 `using`/`try-with-resources`、C++/Rust 的 **RAII**、Go 的 `defer`），確保即使發生異常也能保證釋放。
* **併發安全與執行緒紀律（Concurrency Safety）：**
	* 避免多執行緒共享可變狀態；若必須共享，應確保鎖的取得順序一致以預防死鎖（Deadlock），並將鎖定的臨界區（Critical Section）範圍縮小至最低限度，絕不在持有鎖的期間執行耗時的外部網路 I/O。
* **可驗證的重構循環（Test-Backed Refactoring）：**
	* 重構定義為「在不改變程式碼外部可觀察行為的前提下，改善其內部結構」。進行任何結構重構前，必須先確保具備自動化單元測試保護網，並以小步提交（Small Commits）持續驗證。

---

## 程式摘要領域

程式摘要（Code Summarization / Reverse Engineering to Logic Description，即將原始碼反向解讀、抽象並還原為自然語言或結構化邏輯規格）是程式碼審查（Code Review）、遺留系統現代化（Legacy Modernization）、技術文件自動生成以及 AI 程式碼理解的核心工程能力。

成功的程式摘要並非「逐行翻譯語法」，而是**去除語法噪音、還原設計意圖、捕捉狀態變化與邊界條件**。以下由抽象層級提升、控制流與資料流追蹤、邊界與異常捕捉、架構與設計模式還原，到表達結構與準確性校驗五個維度，詳盡列舉程式摘要所需遵循的核心原理：

---

### 一、 抽象層級提升原理（Abstraction Lifting）

程式摘要最常見的失敗是「見樹不見林（陷入逐行語法翻譯）」。必須遵循由微觀實作向宏觀意圖躍遷的原理。

* **從「How（語法操作）」轉向「What & Why（業務意圖）」：**
	* 避免描述程式碼的機械動作（例如：「宣告一個空的 `HashMap`，遍歷 `orders` 列表，若 `status == 1` 則放入 map」），而應直接提煉其領域目的（例如：「篩選出所有『已付款』的訂單，並依訂單編號建立快速查詢索引」）。
* **分層金字塔摘要（Hierarchical Pyramidal Summarization）：**
	* 依據閱讀者需求提供不同粒度的抽象視圖，由外而內逐層展開：
		1. **系統／模組層（Architecture View）：** 該模組在整體系統中的角色、外部相依與核心職責。
		2. **介面／公開契約層（API / Contract View）：** 類別或函式的對外承諾（輸入參數、回傳值、前置與後置條件）。
		3. **執行流程層（Control & Data Flow View）：** 內部處理的關鍵階段、決策分支與狀態轉換。
		4. **演算法與實作細節層（Implementation View）：** 特殊資料結構選用、效能最佳化技巧或規避特定 Bug 的變通寫法（Workarounds）。
* **語意分塊（Semantic Chunking）：**
	* 依據高內聚原則將連續的程式碼行切分為具備獨立子目標的邏輯區塊（例如：「1. 輸入校驗」、「2. 權限檢查」、「3. 核心計費」、「4. 持久化與事件發布」），以區塊為單位進行歸納，而非逐行對應。

---

### 二、 資料流、狀態變遷與副作用追蹤原理

程式碼的本質是「資料的轉換」與「狀態的改變」。解讀邏輯時必須精準鎖定資料的生命週期。

* **輸入－轉換－輸出映射（IPO, Input-Process-Output Mapping）：**
	* 明確標示核心資料結構從進入函式到離開函式的形態演變（例如：「將外部傳入的原始 JSON DTO，經過正規化與稅率計算後，轉換為內部的 `Invoice` 領域實體」）。
* **狀態變遷顯性化（Explicit State Transition Extraction）：**
	* 當程式碼透過多個布林旗標或欄位更新來推進業務生命週期時，摘要必須將其還原為明確的「狀態轉移描述」（例如：「當 `retryCount < 3` 且超時發生時，狀態維持 `PENDING`；一旦達到上限，狀態轉移為 `FAILED` 並觸發告警」）。
* **副作用與純粹性隔離（Side-Effect Isolation）：**
	* 嚴格區分「純粹的記憶體運算」與「對外部世界產生的副作用（Side Effects）」。摘要中必須顯著標註所有外部狀態變更，包括：
	* 資料庫的寫入、更新或刪除（含交易邊界 Transaction Boundary）。
	* 外部 API 呼叫、訊息佇列（MQ）事件發布或檔案 I/O。
	* 全域變數、快取（Cache）或傳入參考物件（Pass-by-Reference）的就地修改（In-place Mutation）。

---

### 三、 控制流簡化與邊界條件捕捉原理

複雜的條件判斷與例外處理往往隱藏著系統最關鍵的業務規則，解讀時不可忽略「非正常路徑」。

* **守衛條件與主路徑分離（Guard Clauses vs. Happy Path Separation）：**
	* 先歸納函式開頭的早返回（Early Return）或前置驗證條件（即「拒絕執行的條件」），再集中描述核心業務主流程（Happy Path），避免邏輯被層層巢狀分支打碎。
* **布林邏輯正規化與業務規則還原（Boolean Predicate De-Morgan & Simplification）：**
	* 將複雜、多重否定或位元運算的條件式（如 `!(isExpired || !hasPermission && role != ADMIN)`）還原為正面、符合人類直覺的業務規則描述（「僅限未過期且具備權限的使用者，或系統管理員可執行」）。
* **異常路徑與容錯語意解讀（Exception & Fallback Semantics）：**
	* 不僅說明「正常情況下會發生什麼」，更須摘要「失敗時系統如何反應」：
	* 哪些錯誤會被攔截並降級處理（Fallback / Default Value）？
	* 哪些錯誤會觸發重試（Retry）或補償交易（Rollback / Compensation）？
	* 哪些異常會直接中斷流程並向上拋出？
* **隱含假設與邊界行為識別（Implicit Assumptions & Edge Cases）：**
	* 從程式碼細節中反向推導開發者隱含的前提假設（例如：假設輸入陣列已排序、對 `null` 採取靜默忽略而非報錯、整數除法的無條件捨去、時區強制轉為 UTC+0 等）。



---

### 四、 設計模式與程式慣用法還原原理（Pattern & Idiom Recognition）

識別程式碼中使用的結構慣例，能用精煉的專業術語取代冗長的流程描述。

* **設計模式反向識別（Reverse Design Pattern Mapping）：**
	* 當看到多個實作同一介面的類別在執行期被動態切換時，直接摘要為「採用策略模式（Strategy Pattern）依據支付方式動態選擇結算邏輯」，而非逐一展開每個子類別的呼叫細節。
* **語言慣用法與並發原語抽象（Language Idioms & Concurrency Primitives）：**
	* 將底層同步與資源管理語法（如 `Mutex` 鎖定、CAS 原子操作、Channel 傳遞、`try-with-resources` / RAII）解讀為其所達成的工程目的（例如：「透過細粒度互斥鎖確保多執行緒環境下庫存扣減的原子性，防止超賣」）。
* **橫切關注點過濾（Cross-Cutting Concerns Filtering）：**
	* 在摘要核心業務邏輯時，應將日誌記錄（Logging）、效能指標埋點（Metrics）、分散式追蹤（Tracing）等非業務性基礎設施程式碼與核心業務規則區隔開來，避免干擾主線邏輯閱讀。

---

### 五、 結構化表達與事實忠實度原理（Fidelity & Structuring）

確保生成的邏輯描述精確、無歧義、可追溯，且不參雜過度臆測。

| 核心原理 | 執行準則 | 常見錯誤示範（應避免） |
| --- | --- | --- |
| **嚴格忠於實作（Code Grounding / No Hallucination）** | 摘要必須 100% 基於程式碼實際行為；若註解或函式名稱與實際程式碼邏輯不符（例如函式名為 `getUser` 卻偷偷修改了登入時間），摘要必須如實揭露實際行為並指出矛盾。 | 僅憑函式名稱或過時註解推測功能，遺漏隱藏的狀態修改。 |
| **通用語言對齊（Ubiquitous Language Alignment）** | 將程式碼中的變數與資料表名稱（如 `tbl_ord_hdr`、`usr_lvl_cd`）映射回領域通用的業務術語（「訂單主檔」、「會員等級」），提升跨角色溝通效率。 | 直接在邏輯描述中堆砌未經解釋的縮寫變數名或資料庫欄位代碼。 |
| **多模態邏輯呈現（Structured Representation）** | 依據邏輯特性選擇最適合的表達形式：線性流程用**編號步驟**、多條件組合規則用**決策表（Decision Table）**、生命週期演變用**狀態轉移表**、跨元件互動用**循序描述**。 | 全部擠成一大段無結構的純文字，導致多分支規則難以核對。 |
| **不確定性顯性標註（Explicit Ambiguity Flagging）** | 當程式碼涉及外部黑箱呼叫（如未提供原始碼的第三方 SDK、動態反射 Reflection 或魔術數字）導致部分行為無法從當前上下文完全確認時，明確標註推測邊界。 | 對無法從程式碼驗證的外部行為給予過度武斷的保證。 |

---

### 綜合對照範例：程式碼到邏輯摘要的轉換

以一段典型的訂單折扣計算邏輯為例，展現遵循上述原理的解讀方式：

* **低品質摘要（逐行翻譯語法）：**

```markdown
「此函式接收 `user` 和 `cart`，先判斷 `cart` 是否為空，若為空回傳 0。接著取得 `cart.items` 並加總 `price * qty` 存入 `total`。如果 `user.isVip` 為 true 且 `total >= 1000`，`total` 乘以 0.8；否則如果 `coupon != null` 且未過期，扣除 `coupon.amount`，最後確保 `total` 不小於 0 並回傳。」
```

* **高品質摘要（遵循上述原理的邏輯還原）：**

```markdown
**核心職責：** 計算購物車結帳的最終應付金額（純運算，無外部狀態修改）。
**輸入與邊界保護：** 接收使用者資訊與購物車內容；若購物車無商品，直接回傳 `0`。
**計費與優惠規則（互斥優先級）：**
1. **基礎小計：** 累加所有商品單價與數量的乘積。
2. **折扣套用（VIP 優惠與折價券不可併用）：**
	* **優先規則（VIP 滿額折扣）：** 若為 VIP 會員且基礎小計達 `1,000` 元以上，整筆訂單享 **8 折**優惠。
	* **次要規則（折價券折抵）：** 若不符合 VIP 滿額條件，但持有有效（未過期）折價券，則直接扣減折價券面額。
3. **下限保護（不變量保證）：** 最終應付金額最低為 `0`（避免折價券面額大於小計時產生負數金額）。
```