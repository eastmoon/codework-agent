# [CONSTITUTION_NAME] Constitution
<!-- Example: Software Design Constitution；繁體中文寫作「<憲章名稱>憲章」，例如：系統架構與巨觀結構原理憲章 -->

## Scope
<!-- 繁體中文 : 範疇；描述未提供範疇時，刪除本段落 -->

[CONSTITUTION_SCOPE]
<!-- Example: 決定系統的整體骨架、邊界劃分與跨模組協作方式，錯誤的架構決策後期修改成本極高。需分項時，於段落後接 + 清單 -->

## Core Principles
<!-- 繁體中文 : 核心原則 -->

### [PRINCIPLE_1_NAME]
<!-- Example: SD-1.1 關注點分離（Separation of Concerns, SoC） -->

+ 強度 : [PRINCIPLE_1_STRENGTH]
+ 鐵律 :
  - [PRINCIPLE_1_RULES]
+ 細則 :
  - [PRINCIPLE_1_DETAILS]
+ 理由 : [PRINCIPLE_1_RATIONALE]
+ 適用邊界 : [PRINCIPLE_1_BOUNDARY]
+ 範例 : [PRINCIPLE_1_EXAMPLE]
+ 反例 : [PRINCIPLE_1_COUNTEREXAMPLE]
+ 衝突 : [PRINCIPLE_1_CONFLICT]
+ 出處 : [PRINCIPLE_1_SOURCE]
<!-- Example: 強度 : 應；鐵律 : 系統應依據不同的職責與變化頻率拆分為獨立的層次或模組；理由 : 使單一維度的技術替換不致波及核心業務規則；衝突 : AR-2，見原則取捨。 -->
<!-- 欄位依此順序；強度與鐵律必列，其餘欄位沒有內容時刪除；不加入其他欄位 -->

### [PRINCIPLE_2_NAME]
<!-- Example: SD-2.4 LSP（里氏替換原則）（NON-NEGOTIABLE）；強度為必須者於標題末加註（NON-NEGOTIABLE），建議者加註（可選手法），應不加註 -->

+ 強度 : [PRINCIPLE_2_STRENGTH]
+ 鐵律 :
  - [PRINCIPLE_2_RULES]
+ 細則 :
  - [PRINCIPLE_2_DETAILS]
+ 理由 : [PRINCIPLE_2_RATIONALE]
+ 適用邊界 : [PRINCIPLE_2_BOUNDARY]
+ 範例 : [PRINCIPLE_2_EXAMPLE]
+ 反例 : [PRINCIPLE_2_COUNTEREXAMPLE]
+ 衝突 : [PRINCIPLE_2_CONFLICT]
+ 出處 : [PRINCIPLE_2_SOURCE]
<!-- 細則與條目強度不同時，刪除細則欄位，改以四級標題分列各細則，標題加註規則與條目相同，例如 #### 超時（Timeout）（NON-NEGOTIABLE）；細則下的欄位與條目相同；條目的細則欄位改為列出各細則名稱並註明分列於下，例如「「超時」「有限重試」「熔斷與優雅降級」三項細則各自標示強度，分列於下。」 -->

## Trade-offs
<!-- 繁體中文 : 原則取捨；描述未提供原則衝突時，刪除本段落 -->

[TRADEOFFS_INTRO]
<!-- Example: 依原則字典「衝突與仲裁」，說明本憲章條目涉及的衝突與取捨規範。 -->

### [TRADEOFF_1_NAME]
<!-- Example: AR-2 全面容錯 ⇄ 適度設計 -->

+ 涉及條目 : [TRADEOFF_1_PRINCIPLES]
+ 取捨規範 : [TRADEOFF_1_RULES]
+ 仲裁依據 : [TRADEOFF_1_BASIS]
+ 判定 : [TRADEOFF_1_DECISION]
+ 理由 : [TRADEOFF_1_RATIONALE]
<!-- 欄位依此順序；涉及條目與取捨規範必列，其餘欄位沒有內容時刪除；仲裁不另設強度欄位，取捨規範各項的情態用語沿用其涉及條目或細則的強度；涉及條目只寫 編號「名稱」，不加註強度，例如 SD-5.1「為失敗而設計」、SD-1.4「架構權衡與適度設計」、SD-5.5「KISS」 -->

## [SECTION_N_NAME]
<!-- 描述要求的其他段落，依描述順序列於此；描述未要求時刪除本段落 -->

[SECTION_N_CONTENT]

## Strength
<!-- 繁體中文 : 強度標示 -->

| 強度 | 標示方式 | 鐵律情態用語 |
| --- | --- | --- |
| 必須 | 子章節標題加註（NON-NEGOTIABLE） | 必須、須、只能、不得、嚴禁、絕不 |
| 應 | 子章節標題未標示 | 應、不應、優先、避免 |
| 建議 | 子章節標題加註（可選手法） | 可、盡量 |

+ 細則的標示僅作用於該細則，不改變所屬條目的強度；未另行標示的細則沿用所屬條目的強度。
+ 本憲章各條目強度 : [STRENGTH_SUMMARY]
<!-- Example: SD-2.4、SD-2.8 為必須；其餘條目為應；本憲章無（可選手法）條目。 -->

## Governance
<!-- 繁體中文 : 治理 -->

+ 效力 : [EFFECT_RULE]
<!-- 描述未提供時的預設 : 本憲章是規範基準；同一事項另有指南或規約規範時，以較細的一層為準；規約未規範的事項，先依指南，再依本憲章。 -->
+ 強制約束 : [MANDATORY_CONSTRAINT]
<!-- 描述未提供時的預設 : 標示 `NON-NEGOTIABLE` 的條目與細則不適用「以較細的一層為準」，指南與規約僅能加嚴，不得放寬或覆寫。 -->
+ 偏離 : [DEVIATION_RULE]
<!-- 描述未提供時的預設 : 指南或規約偏離本憲章強度為應的條目時，須於規約設計時說明衝突與理由，並於規約中制定規範；標示為可選手法者，指南與規約可自行取捨，無須說明。 -->
+ 修訂 : [AMENDMENT_PROCEDURE]
<!-- 描述未提供時的預設 : 本憲章經開發者確認後成為依據；修訂須經開發者確認並遞增版本，並重新生成依本憲章展開的指南與規約。 -->
+ 版本控制 : 版本號依語意版本控制遞增：
  - 主要版本 : 治理與原則發生不可兼容或重新定義的變更。
  - 次要版本 : 新增原則或章節，或大幅擴展與補充具體的指導方針。
  - 補丁版本 : 澄清、措詞、拼字錯誤修復等非語意改進。
+ 合規審查 : [COMPLIANCE_REVIEW]
<!-- 描述未提供時的預設 : 撰寫指南與規約時，核對其展開未經說明不偏離本憲章。 -->
[GOVERNANCE_RULES]
<!-- 描述提供的其他治理項目，依描述順序以「+ <項目> : <內容>」逐項列出，例如以預存憲章為基礎的治理記錄；描述未提供時刪除本行 -->
+ 版本紀錄 :
  - [DOCUMENT_VERSION] : [VERSION_CHANGE_SUMMARY]
<!-- Example: 1.0.0 : 初版，收錄 SD-1.1～SD-1.4 核心原則與 AR-2 原則取捨。保留舊版憲章的版本紀錄，新版本列於最後 -->

**Version**: [DOCUMENT_VERSION] | **Ratified**: [RATIFICATION_DATE] | **Last Amended**: [LAST_AMENDED_DATE]
<!-- 繁體中文 : **版本**: [DOCUMENT_VERSION] | **通過日期**: [RATIFICATION_DATE] | **最後修訂**: [LAST_AMENDED_DATE] -->
<!-- Example: 版本: 1.0.0 | 通過日期: 2026-12-08 | 最後修訂: 2026-12-08 -->
