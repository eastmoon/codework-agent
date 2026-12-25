<!-- 指南定義 : wf-guideline 未於對話中指定來源文件時，讀取本文件 -->
<!-- 預存指南 : 勾選的項目 ( 將 [ ] 改為 [x] ) 連同其依賴的憲章與知識原樣複製至 .claude/memory/，已存在的檔案不覆寫；預存目錄標示領域時依領域分組列出，領域行不是項目 -->
<!-- 每個一級標題為一份自訂指南，複製範例章節以新增指南；僅使用預存指南時，範例章節可保留不編輯 -->
<!-- 以預存指南為基礎改寫時，於宣告加入「+ 基礎 : 預存 <代號>」，並於詮釋指南描述要修正的細節，例如依 Python 3.10 修正語法細節 -->
<!-- 詮釋指南中指名的名稱須與參考文件段落一致；未編輯的範例章節會被忽略；章節只填寫一部分時工作流停止，並列出未填寫的項目 -->
<!-- 以知識文件為條目來源時，於參考文件加入位於 .claude/memory/knowledge/ 的知識文件 ( 以 workkit-generate-knowledge 生成 )，詮釋指南改為「以 **知識名稱** 內容為條目」與「依據 **憲章名稱** 撰寫各條目的要求與範例；**憲章名稱** 不作為條目」 -->

+ 預存指南 : ( 勾選需要的項目 )
<!-- 預存清單 -->

# TODO(GUIDELINE_NAME): 指南名稱

## 宣告

+ 輸出文件 : `.claude/memory/guideline/TODO(GUIDELINE_FILE): 檔名.md`
+ PROGRAM_LANGUAGE : TODO(PROGRAM_LANGUAGE): 程式語言

## 參考文件

+ TODO(CONSTITUTION_NAME): 憲章名稱 : `.claude/memory/constitution/TODO(CONSTITUTION_FILE): 檔名.md`
  - 若參考的憲章檔案不存在 -> 停止進程 -> 列印 `⛔ 參考的憲章尚未建立。`

## 詮釋指南

+ 遵守 **TODO(CONSTITUTION_NAME): 憲章名稱** 內容為條目。
+ 基於 **{{PROGRAM_LANGUAGE}} 程式語言** 增加條目內容的細節，使其符合程式語言的撰寫風格。
