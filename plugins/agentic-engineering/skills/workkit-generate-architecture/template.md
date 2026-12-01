# [PROJECT_NAME] 架構
<!-- Example: shop-portal 架構 -->

## 專案類型

| 項目 | 值 | 依據 |
|---|---|---|
| 類型 | [PROJECT_TYPE] | [PROJECT_TYPE_SOURCE] |
| 組成 | [PROJECT_COMPOSITION] | [PROJECT_COMPOSITION_SOURCE] |
| 函式庫方向 | [LIBRARY_DIRECTION] | [LIBRARY_DIRECTION_SOURCE] |
| 子專案類型 | [SUB_PROJECT_TYPE] | [SUB_PROJECT_TYPE_SOURCE] |
| 子專案路徑規則 | `[SUB_PROJECT_PATH_RULE]` | [SUB_PROJECT_PATH_RULE_SOURCE] |
<!-- Example: | 類型 | 網路應用程式 | 使用者勾選 | -->
<!-- Example: | 組成 | 1 個前端與 1 個後端 | 專案分類 | -->
<!-- Condition: 函式庫方向列僅於專案類型或子專案類型為函式庫時保留 -->
<!-- Condition: 子專案類型列與子專案路徑規則列僅於專案類型為多專案方案時保留 -->
<!-- Example: | 子專案路徑規則 | `app/{{SUB_PROJECT_NAME}}/` | 基本描述 | -->

## 目錄地圖

| 路徑 | 用途 | 所屬子專案 | 可寫入 | 依據 |
|---|---|---|---|---|
| `[DIRECTORY_PATH]` | [DIRECTORY_PURPOSE] | [DIRECTORY_OWNER] | [DIRECTORY_WRITABLE] | [DIRECTORY_SOURCE] |
<!-- Example: | `app/frontend/src/` | 原始碼 | 前端 | 是 | 基本描述 | -->
<!-- Example: | `app/frontend/test/` | 測試 | 前端 | 是 | 基本描述 | -->
<!-- Example: | `conf/` | 運維與配置 | — | 是 | 基本描述 | -->
<!-- Example: | `doc/` | 文件 | — | 否 | 基本描述 | -->
<!-- Example: | `cache/` | 快取 | — | 否 | 基本描述 | -->
<!-- Condition: 欄位與順序固定，供掛勾腳本解析；可寫入僅為「是」或「否」，專案層級目錄的所屬子專案為「—」 -->

## 子專案：[SUB_PROJECT_NAME]
<!-- Condition: 依專案類型重複本章；單一專案 1 章，網路應用程式為前端、後端 2 章，多專案方案 1 章由所有子專案共用 -->
<!-- Example: 子專案：前端 -->

| 項目 | 值 | 依據 |
|---|---|---|
| 基本類型 | [BASE_TYPE] | [BASE_TYPE_SOURCE] |
| 程式語言與版本 | [LANGUAGE] | [LANGUAGE_SOURCE] |
| 框架 | [FRAMEWORK] | [FRAMEWORK_SOURCE] |
| 原始碼目錄 | `[SOURCE_DIR]` | [SOURCE_DIR_SOURCE] |
| 測試目錄 | `[TEST_DIR]` | [TEST_DIR_SOURCE] |
| 產出物 | [ARTIFACT] | [ARTIFACT_SOURCE] |
<!-- Example: | 程式語言與版本 | TypeScript 5 | 架構描述：『以 TypeScript 與 React 18 開發』 | -->
<!-- Example: | 框架 | React 18 | `package.json` | -->
<!-- Condition: 產出物依基本類型決定：前端為網頁、後端為服務、應用程式為可執行檔、函式庫為套件 -->

### 環境

| 項目 | 值 | 依據 |
|---|---|---|
| 執行環境映像檔與版本 | [RUNTIME_IMAGE] | [RUNTIME_IMAGE_SOURCE] |
| 相依服務 | [DEPENDENT_SERVICES] | [DEPENDENT_SERVICES_SOURCE] |
| 連接埠 | [PORTS] | [PORTS_SOURCE] |
| 掛載目錄 | [MOUNTS] | [MOUNTS_SOURCE] |
| 測試指令 | [TEST_COMMAND] | [TEST_COMMAND_SOURCE] |
<!-- Example: | 執行環境映像檔與版本 | node:20 | 架構描述：『以 Node.js 20 容器執行』 | -->
<!-- Example: | 相依服務 | 無 | 使用者回覆 | -->

## 開發運維

| 項目 | 值 | 依據 |
|---|---|---|
| 持續整合框架 | [CI_FRAMEWORK] | [CI_FRAMEWORK_SOURCE] |
| 專案庫命令介面 | [REPOSITORY_CLI] | [REPOSITORY_CLI_SOURCE] |
<!-- Example: | 持續整合框架 | gitlab-ci | `.gitlab-ci.yml` | -->
<!-- Example: | 專案庫命令介面 | devops-cli-framework | `do.bat` | -->

## 待確認
<!-- Condition: 有待確認項目時保留本章 -->

| 項目 | 推斷或舊值 | 依據 | 原因 |
|---|---|---|---|
| [PENDING_ITEM] | [PENDING_VALUE] | [PENDING_SOURCE] | [PENDING_REASON] |
<!-- Example: | 前端 / 測試指令 | npm test | `package.json` | 使用者未確認 | -->

## Governance

[GOVERNANCE_RULES]
<!-- Example: 專案類型、目錄配置或環境變更時，重新生成本文件並依語意版本遞增版本號，於變更說明中記錄差異 -->

**Version**: [DOCUMENT_VERSION] | **Ratified**: [RATIFICATION_DATE] | **Last Amended**: [LAST_AMENDED_DATE]
<!-- Example: Version: 1.0.0 | Ratified: 2026-12-01 | Last Amended: 2026-12-01 -->
