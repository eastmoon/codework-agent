<!-- 指南文獻預案 : 依據 docs/guidance/specification-driven-document.md 撰寫，每個一級標題為一份指南，每份指南綁定一個方向 -->
<!-- 生成方式 : /agentic-engineering:wf-guideline docs/guideline/specification-requirements.md -->
<!-- 選用 : 工作流會生成本檔的所有章節；專案只採用一個方向時，只以該章節的內容執行 /agentic-engineering:workkit-generate-guideline -->
<!-- Agile BDD / User Story 指南 : 依「05 指南組合」的需求指南描述範本撰寫，方向為 Agile BDD（User Story 與 Given-When-Then） -->
<!-- Use Case 指南 : 依「05 指南組合」的需求指南描述範本撰寫，方向為 Use Case；依撰寫規則刪除 User Story 與 Given-When-Then 的兩個條列 -->
<!-- RFC 規格書指南 : 依「05 指南組合」的需求指南描述範本撰寫，方向為 RFC 規格書；依撰寫規則刪除 User Story 與 Given-When-Then 的兩個條列 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域；位於第一個一級標題之前，工作流不予執行，由 wf-preset-agentic-engineering-memory 收錄預存時對應至預存目錄的領域欄 -->

+ 領域 : 規格驅動文件

# Agile BDD / User Story 指南

## 宣告

+ 指南名稱 : Agile BDD / User Story 指南
+ 輸出文件 : `.claude/memory/guideline/agile-bdd-user-story.md`
+ 方向 : Agile BDD（User Story 與 Given-When-Then）

## 參考文件

+ 問題空間與系統思維原理憲章 : `.claude/memory/constitution/problem-space-and-systems-thinking.md`
+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`
+ 抽象化、建模與結構分解原理憲章 : `.claude/memory/constitution/abstraction-modeling-and-structural-decomposition.md`
+ 非功能性需求與約束條件原理憲章 : `.claude/memory/constitution/non-functional-requirements-and-constraints.md`
+ 驗證、溝通與演進管理原理憲章 : `.claude/memory/constitution/validation-communication-and-evolution-management.md`
+ 軟體設計原則與程式設計範式知識 : `.claude/memory/knowledge/software-design-principles-and-programming-paradigms.md`
+ 資料結構、演算法與計算理論知識 : `.claude/memory/knowledge/data-structures-algorithms-and-theory-of-computation.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 「問題與邊界」章節的詮釋內容如下
  - 僅採用 **問題空間與系統思維原理憲章** 的 SA-1.1、SA-1.2、SA-1.3、SA-1.4 為條目。
+ 「需求撰寫」章節的詮釋內容如下
  - 僅採用 **需求工程與優先級原理憲章** 的 SA-2.1（需求）、SA-2.2、SA-2.3（需求之間的衝突與術語）、SA-2.4、SA-2.5（向上追溯）、SA-2.6、SA-2.7（商業目標拆至使用者故事，以及由下而上分解）、SA-2.8（優先級排序）、SA-2.9 為條目。
+ 「術語與建模」章節的詮釋內容如下
  - 僅採用 **抽象化、建模與結構分解原理憲章** 的 SA-3.1、SA-3.3、SA-3.4、SA-3.5（需求內的業務事實）為條目。
+ 「品質屬性與合規」章節的詮釋內容如下
  - 僅採用 **非功能性需求與約束條件原理憲章** 的 SA-4.1（需求層級的品質指標）、SA-4.2（需求層級的邊界情境）、SA-4.3 為條目。
  - SA-4.3 說明如何識別適用的法規並寫成可驗證的需求；不指定適用的法規，法規屬於 `spec.md` 的需求內容。
+ 「假設管理」章節的詮釋內容如下
  - 僅採用 **驗證、溝通與演進管理原理憲章** 的 SA-5.2、SA-5.3 為條目。
+ 基於 **{{方向}}** 說明每個條目的實行方式，並提供轉譯示範；不只重述原則名稱。
+ 以 **軟體設計原則與程式設計範式知識** 的 SE-1.2「領域驅動設計」名詞撰寫條目；**軟體設計原則與程式設計範式知識** 不作為條目。
+ 以 **資料結構、演算法與計算理論知識** 的 CS-2.4「有限狀態機」名詞撰寫條目；**資料結構、演算法與計算理論知識** 不作為條目。
+ 採用 User Story 時，先追問表面請求背後的根因，再套入 `As a <領域字典角色>, I want <行為>, So that <可衡量的價值>`；每個 User Story 至少包含一個正常路徑、一個替代流程與一個異常或邊界條件。
+ 採用 Given-When-Then 時，`Then` 必須是可觀測的狀態變更或輸出；`Given` 只寫系統狀態與實體，不寫操作步驟，每個 Scenario 的 `When` 只包含一個核心動作，依 SA-2.9 寫為條目。
+ 示範將「快速、簡單、方便」等主觀形容詞替換為具體的閾值或規則。
+ 未確認的外部事實不得補寫為規則，須抽離至 `Assumptions` 區塊，標註待確認並指派驗證的人。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 條目名稱後以括號標示面向者，只撰寫該面向；未列出的憲章條目由其他文件承接或仍由憲章規範，不寫入。指名的憲章條目未寫入指南時，逐一列於總結並說明原因。

# Use Case 指南

## 宣告

+ 指南名稱 : Use Case 指南
+ 輸出文件 : `.claude/memory/guideline/use-case.md`
+ 方向 : Use Case

## 參考文件

+ 問題空間與系統思維原理憲章 : `.claude/memory/constitution/problem-space-and-systems-thinking.md`
+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`
+ 抽象化、建模與結構分解原理憲章 : `.claude/memory/constitution/abstraction-modeling-and-structural-decomposition.md`
+ 非功能性需求與約束條件原理憲章 : `.claude/memory/constitution/non-functional-requirements-and-constraints.md`
+ 驗證、溝通與演進管理原理憲章 : `.claude/memory/constitution/validation-communication-and-evolution-management.md`
+ 軟體設計原則與程式設計範式知識 : `.claude/memory/knowledge/software-design-principles-and-programming-paradigms.md`
+ 資料結構、演算法與計算理論知識 : `.claude/memory/knowledge/data-structures-algorithms-and-theory-of-computation.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 「問題與邊界」章節的詮釋內容如下
  - 僅採用 **問題空間與系統思維原理憲章** 的 SA-1.1、SA-1.2、SA-1.3、SA-1.4 為條目。
+ 「需求撰寫」章節的詮釋內容如下
  - 僅採用 **需求工程與優先級原理憲章** 的 SA-2.1（需求）、SA-2.2、SA-2.3（需求之間的衝突與術語）、SA-2.4、SA-2.5（向上追溯）、SA-2.6、SA-2.7（商業目標拆至使用者故事，以及由下而上分解）、SA-2.8（優先級排序）、SA-2.9 為條目。
+ 「術語與建模」章節的詮釋內容如下
  - 僅採用 **抽象化、建模與結構分解原理憲章** 的 SA-3.1、SA-3.3、SA-3.4、SA-3.5（需求內的業務事實）為條目。
+ 「品質屬性與合規」章節的詮釋內容如下
  - 僅採用 **非功能性需求與約束條件原理憲章** 的 SA-4.1（需求層級的品質指標）、SA-4.2（需求層級的邊界情境）、SA-4.3 為條目。
  - SA-4.3 說明如何識別適用的法規並寫成可驗證的需求；不指定適用的法規，法規屬於 `spec.md` 的需求內容。
+ 「假設管理」章節的詮釋內容如下
  - 僅採用 **驗證、溝通與演進管理原理憲章** 的 SA-5.2、SA-5.3 為條目。
+ 基於 **{{方向}}** 說明每個條目的實行方式，並提供轉譯示範；不只重述原則名稱。
+ 以 **軟體設計原則與程式設計範式知識** 的 SE-1.2「領域驅動設計」名詞撰寫條目；**軟體設計原則與程式設計範式知識** 不作為條目。
+ 以 **資料結構、演算法與計算理論知識** 的 CS-2.4「有限狀態機」名詞撰寫條目；**資料結構、演算法與計算理論知識** 不作為條目。
+ 示範將「快速、簡單、方便」等主觀形容詞替換為具體的閾值或規則。
+ 未確認的外部事實不得補寫為規則，須抽離至 `Assumptions` 區塊，標註待確認並指派驗證的人。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 條目名稱後以括號標示面向者，只撰寫該面向；未列出的憲章條目由其他文件承接或仍由憲章規範，不寫入。指名的憲章條目未寫入指南時，逐一列於總結並說明原因。

# RFC 規格書指南

## 宣告

+ 指南名稱 : RFC 規格書指南
+ 輸出文件 : `.claude/memory/guideline/rfc-specification.md`
+ 方向 : RFC 規格書

## 參考文件

+ 問題空間與系統思維原理憲章 : `.claude/memory/constitution/problem-space-and-systems-thinking.md`
+ 需求工程與優先級原理憲章 : `.claude/memory/constitution/requirements-engineering-and-prioritization.md`
+ 抽象化、建模與結構分解原理憲章 : `.claude/memory/constitution/abstraction-modeling-and-structural-decomposition.md`
+ 非功能性需求與約束條件原理憲章 : `.claude/memory/constitution/non-functional-requirements-and-constraints.md`
+ 驗證、溝通與演進管理原理憲章 : `.claude/memory/constitution/validation-communication-and-evolution-management.md`
+ 軟體設計原則與程式設計範式知識 : `.claude/memory/knowledge/software-design-principles-and-programming-paradigms.md`
+ 資料結構、演算法與計算理論知識 : `.claude/memory/knowledge/data-structures-algorithms-and-theory-of-computation.md`

## 詮釋指南

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 「問題與邊界」章節的詮釋內容如下
  - 僅採用 **問題空間與系統思維原理憲章** 的 SA-1.1、SA-1.2、SA-1.3、SA-1.4 為條目。
+ 「需求撰寫」章節的詮釋內容如下
  - 僅採用 **需求工程與優先級原理憲章** 的 SA-2.1（需求）、SA-2.2、SA-2.3（需求之間的衝突與術語）、SA-2.4、SA-2.5（向上追溯）、SA-2.6、SA-2.7（商業目標拆至使用者故事，以及由下而上分解）、SA-2.8（優先級排序）、SA-2.9 為條目。
+ 「術語與建模」章節的詮釋內容如下
  - 僅採用 **抽象化、建模與結構分解原理憲章** 的 SA-3.1、SA-3.3、SA-3.4、SA-3.5（需求內的業務事實）為條目。
+ 「品質屬性與合規」章節的詮釋內容如下
  - 僅採用 **非功能性需求與約束條件原理憲章** 的 SA-4.1（需求層級的品質指標）、SA-4.2（需求層級的邊界情境）、SA-4.3 為條目。
  - SA-4.3 說明如何識別適用的法規並寫成可驗證的需求；不指定適用的法規，法規屬於 `spec.md` 的需求內容。
+ 「假設管理」章節的詮釋內容如下
  - 僅採用 **驗證、溝通與演進管理原理憲章** 的 SA-5.2、SA-5.3 為條目。
+ 基於 **{{方向}}** 說明每個條目的實行方式，並提供轉譯示範；不只重述原則名稱。
+ 以 **軟體設計原則與程式設計範式知識** 的 SE-1.2「領域驅動設計」名詞撰寫條目；**軟體設計原則與程式設計範式知識** 不作為條目。
+ 以 **資料結構、演算法與計算理論知識** 的 CS-2.4「有限狀態機」名詞撰寫條目；**資料結構、演算法與計算理論知識** 不作為條目。
+ 示範將「快速、簡單、方便」等主觀形容詞替換為具體的閾值或規則。
+ 未確認的外部事實不得補寫為規則，須抽離至 `Assumptions` 區塊，標註待確認並指派驗證的人。
+ 要求保留憲章的條目編號與 `NON-NEGOTIABLE` 標示，只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一項要求並列出所有條目編號，只寫於一個章節；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 憲章條目在 **{{方向}}** 沒有特定寫法時不寫入，列於總結。
+ 條目名稱後以括號標示面向者，只撰寫該面向；未列出的憲章條目由其他文件承接或仍由憲章規範，不寫入。指名的憲章條目未寫入指南時，逐一列於總結並說明原因。
