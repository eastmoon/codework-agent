## 產生指南提示詞預案

使用 `/wf-create-guideline-prompt`，依據指導文件的描述範本產生指南提示詞預案，每份指南一個章節；於新增方向的指南預案，或於既有預案新增、更新指定的指南時使用。

```markdown
/wf-create-guideline-prompt
+ 指導文件 : [指導文件路徑]
+ 方向 : [所有指南共用的方向，如 程式語言與版本]
+ 指南提示詞預案 : [預案的存放路徑]
+ 指南 :
  - [指南類型（等級）] : [生成後指南的輸出文件路徑]
    + 方向 : [此指南專用的方向，選填]
    + 選用章節 : [選用章節與收錄的條目，選填]
    + 標記內容 : [描述範本中其他待辦標記的內容，選填]
      - [代號] : [內容]
```

技能使用注意事項：

+ 檔案路徑以專案根目錄開始的相對路徑表示，例如 `docs/guideline/python.md`；`./` 開頭、`\` 分隔或專案內的絕對路徑，會自動正規化成同一格式。
+ 此技能僅能由使用者以指令叫用，模型不會自行觸發。
+ **指導文件**、**指南提示詞預案**、**指南** 為必要資訊不可為空；每份指南都要有輸出文件。
+ **方向** 為必要資訊；每份指南都有專用的方向時，可省略共用的方向。程式語言須寫到決定可用語法的次版本，例如 `TypeScript 5.2`；`using` 宣告自此版本支援，只寫 `TypeScript 5` 時可能產生 5.0、5.1 不支援的寫法。
+ **指南提示詞預案** 是交給 `wf-guideline` 的描述，**輸出文件** 是生成後的指南，兩者路徑不同。
+ **選用章節** 只能填寫指導文件列有加入內容、且適用於該等級的章節；可用的章節見「調查可用的選用章節」。
+ **標記內容** 填寫描述範本中其他待辦標記的內容，例如風格指南的 `STYLE_TRAITS`；未提供時，執行中會逐項詢問。
+ 指南類型與等級的名稱須與指導文件相同；指導文件沒有該類型的描述範本時停止，須先補入範本。
+ 產出內容依以下原則：
  - 忠於範本：只取代待辦標記、套用等級與加入選用章節，不增刪或改寫範本的規則。
  - 不自行補寫：範本不足或與憲章不一致時，列出並詢問。
  - 保留既有內容：預案已存在時，只新增或更新指定的章節；更新的章節依描述範本重寫，不屬於範本的內容會於計畫中列出後移除。
  - 先確認再寫入：同意執行計畫之前，不寫入任何檔案。
+ 輸出格式：Markdown，完成後依指導文件的「組合檢查」逐項確認。
+ 此技能只產生預案；確認後由使用者執行 `/agentic-engineering:wf-guideline <指南提示詞預案>` 生成指南。
+ 建立或修訂指導文件時，改用 `/wf-semantic-document-of-extended-design`。

## 調查可用的選用章節

不確定 **選用章節** 可填什麼時，先以下列提示詞於對話中調查。它不是此技能的輸入，直接貼入對話即可；只讀取文件，不修改檔案：

```markdown
+ 指導文件 : `docs/guidance/program-design.md`
+ 方向 : C++20
+ 用途 : [專案類型與規模，例如 長期維護的影像處理函式庫；沒有時填「未定」]
+ 調查 **指導文件**「05 指南組合」中可用的選用章節，只讀取，不修改任何檔案
	- 列出每個選用章節：適用的指南類型與等級、條目來源、原則來源
	- 讀取條目來源的知識文件，列出可收錄的條目編號、名稱與包含的子條目
	- 依 **方向** 與 **用途**，說明每個條目加上與不加的差別，並建議 收錄、不收錄 或 視需要；用途為「未定」時，改列出適合收錄的情況
	- 建議須標明依據：指導文件、憲章或知識的條目；沒有文件依據的判斷，標示為模型的判斷
+ 指導文件沒有範本、但 **方向** 可能需要的章節，另列為「候選」
	- 寫明缺少的是原則、知識還是描述範本，不列入可用的選用章節
+ 最後列出可直接貼入 `/wf-create-guideline-prompt` 的 **選用章節** 寫法，只包含建議收錄的條目
```

| 項目 | 作用 |
|---|---|
| 用途 | 選用章節是否值得加入，主要取決於專案；不提供時只能得到一般性的建議 |
| 標明依據 | 區分文件的規定與模型的判斷 |
| 候選 | 沒有描述範本的章節不能填入 **選用章節**；須先補足缺少的原則或知識，再由指導文件加入範本 |

## 範例

### 一種程式語言的多份指南

```
/wf-create-guideline-prompt
+ 指導文件 : `docs/guidance/program-design.md`
+ 方向 : Python 3.10
+ 指南提示詞預案 : `docs/guideline/python.md`
+ 指南 :
  - 語言範式指南（原型） : `.claude/memory/guideline/python-programming-paradigms-prototype.md`
  - 語言範式指南（標準） : `.claude/memory/guideline/python-programming-paradigms-standard.md`
  - 語言範式指南（嚴謹） : `.claude/memory/guideline/python-programming-paradigms-strict.md`
    + 選用章節 : 設計模式 CW-3.1、CW-3.2、CW-3.3
  - 程式摘要指南 : `.claude/memory/guideline/python-code-summarization.md`
```

### 單一指南

```
/wf-create-guideline-prompt
+ 指導文件 : `docs/guidance/program-design.md`
+ 方向 : TypeScript 5.2
+ 指南提示詞預案 : `docs/guideline/typescript.md`
+ 指南 :
  - 語言範式指南（標準） : `.claude/memory/guideline/typescript-programming-paradigms-standard.md`
```

### 各指南的方向不同

```
/wf-create-guideline-prompt
+ 指導文件 : `docs/guidance/user-interface-design.md`
+ 指南提示詞預案 : `docs/guideline/pop-art-web.md`
+ 指南 :
  - 風格指南 : `.claude/memory/guideline/pop-art-style.md`
    + 方向 : 普普風
    + 標記內容 :
      - STYLE_TRAITS : 高飽和原色、粗黑外框、無模糊的位移陰影、漫畫字體、回彈的節奏
  - 元件指南 : `.claude/memory/guideline/web-component.md`
    + 方向 : 網際網路頁面
    + 標記內容 :
      - SLOTS : 無
```
