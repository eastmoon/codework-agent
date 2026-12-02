## 憲章生成工具

使用 `/agentic-engineering:workkit-generate-constitution`，依據提供的憲章描述生成或改寫一份憲章文件；於使用者要求撰寫或修訂單一憲章，或由憲章工作流逐章叫用時使用。

```markdown
/agentic-engineering:workkit-generate-constitution

# 宣告

+ 輸出文件 : [指定檔案目錄與檔案名稱]

# 原則

[列舉原則描述]
```

技能使用注意事項：

+ 技能路徑需為根目錄開始的完整路徑。
+ **輸出文件** 是憲章內容的輸出文件位置，此為必要資訊不可為空。

## 範例

```markdown
# 宣告

+ 輸出文件 : `cache/constitution/software-design.md`

# 原則

+ 核心原則 : 依據 **SOLID** 原則的條目展開為子章節，並詳細詮釋各條目內容。
+ 原則取捨 : 依據前述詮釋的內容，請解釋原則間衝突的取捨規範。
+ 合規要求 : 依據前述詮釋的內容，如何合乎憲章規範。
```
