## 指南生成工具

使用 `/agentic-engineering:workkit-generate-guideline` 技能，依據指定格式來生成指南文件

```markdown
/agentic-engineering:workkit-generate-guideline

# 宣告

+ 輸出文件 : [指定檔案目錄與檔案名稱]
+ [變數宣告]

# 參考文件

[列舉參考的文件]

# 詮釋指南

[列舉詮釋規則與項目]
```

技能使用注意事項：

+ 技能路徑需為根目錄開始的完整路徑。
+ **輸出文件** 是指南內容的輸出文件位置，此為必要資訊不可為空。

## 範例

```markdown
# 宣告

+ 輸出文件 : `cache/guideline/coding.md`
+ PROGRAM_LANGUAGE : Python

# 參考文件

+ 軟體設計憲章 : `cache/constitution/software-design.md`
  - 若軟體設計憲章檔案不存在 -> 停止進程 -> 列印 `⛔ 軟體設計憲章尚未建立。`
+ 程式指南憲章 : `cache/constitution/coding-guideline.md`
  - 若程式指南憲章檔案不存在 -> 停止進程 -> 列印 `⛔ 程式指南憲章尚未建立。`

# 詮釋指南

+ 程式撰寫規範章節的詮釋內容如下
  - 遵守 **程式指南憲章** 內容為條目。
  - 基於 **{{PROGRAM_LANGUAGE}} 程式語言** 增加條目內容的細節，使其符合程式語言的撰寫風格。
  - 不可出現違反 **{{PROGRAM_LANGUAGE}} 程式語言** 語法規則的原則細節。
+ 設計約束章節的詮釋內容如下
  - 遵守 **軟體設計憲章** 內容為條目。
  - 基於 **{{PROGRAM_LANGUAGE}} 程式語言** 語法規則。
  - 詮釋憲章指引下的撰寫原則細節。
```
