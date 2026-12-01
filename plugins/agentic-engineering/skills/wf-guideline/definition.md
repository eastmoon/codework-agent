<!-- 指南定義 : wf-guideline 未於對話中指定來源文件時，讀取本文件 -->
<!-- 每個一級標題為一份指南，複製範例章節以新增指南；詮釋指南中指名的名稱須與參考文件段落一致 -->
<!-- 本文件不得殘留待辦標記，否則工作流停止 -->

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
