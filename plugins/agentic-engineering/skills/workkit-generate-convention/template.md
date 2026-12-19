# [PROJECT_NAME] Convention
<!-- Example: Python Module Convention, Python Readability Convention, etc. -->

+ 依據 : [CONVENTION_DEPENDS]
<!-- 文獻依據：被載入的指南、憲章與知識文件的一級標題，以 `, ` 分隔；依技能步驟 5 產生，無任何名稱時刪除此行 -->
<!-- Example: + 依據 : Python 程式指南, 程式結構量化憲章, 程式度量知識 -->

## [SECTION_1_NAME]
<!-- Example: Additional Constraints, Security Requirements, Performance Standards, etc. -->

[SECTION_1_CONTENT]
<!-- Example: Technology stack requirements, compliance standards, deployment policies, etc. -->

### [PRINCIPLE_1_NAME]
<!-- Example: I. Library-First -->
[PRINCIPLE_1_DESCRIPTION]
<!-- Example: Every feature starts as a standalone library; Libraries must be self-contained, independently testable, documented; Clear purpose required - no organizational-only libraries -->
<!-- 使用知識文件的定義時，說明末尾加入定義行，例如：定義 : 程式度量知識「邏輯行數」 -->

**CHECKLIST**:
[PRINCIPLE_1_CHECKLIST]
<!-- Example: - [ ] Every feature has a standalone library entry point; - [ ] No library exists solely for organizational purposes without a clear, independent purpose -->

### [PRINCIPLE_2_NAME]
<!-- Example: II. CLI Interface -->
[PRINCIPLE_2_DESCRIPTION]
<!-- Example: Every library exposes functionality via CLI; Text in/out protocol: stdin/args → stdout, errors → stderr; Support JSON + human-readable formats -->

**CHECKLIST**:
[PRINCIPLE_2_CHECKLIST]
<!-- Example: - [ ] Every library exposes a CLI entry point; - [ ] CLI reads from stdin/args and writes to stdout, errors go to stderr; - [ ] CLI supports both JSON and human-readable output formats -->

## Governance
<!-- Example: Constitution supersedes all other practices; Amendments require documentation, approval, migration plan -->

[GOVERNANCE_RULES]
<!-- Example: All PRs/reviews must verify compliance; Complexity must be justified; Use [GUIDANCE_FILE] for runtime development guidance -->

**Version**: [DOCUMENT_VERSION] | **Ratified**: [RATIFICATION_DATE] | **Last Amended**: [LAST_AMENDED_DATE]
<!-- Example: Version: 2.1.1 | Ratified: 2025-06-13 | Last Amended: 2025-07-16 -->
