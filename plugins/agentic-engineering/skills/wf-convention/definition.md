<!-- 規約定義 : wf-convention 未於對話中指定來源文件時，讀取本文件 -->
<!-- 每個一級標題為一份規約，複製範例章節以新增規約；詮釋規約中指名的名稱須與參考文件段落一致 -->
<!-- 本文件不得殘留待辦標記，否則工作流停止 -->
<!-- 以知識文件為定義來源時，於參考文件加入位於 .claude/memory/knowledge/ 的知識文件 ( 以 workkit-generate-knowledge 生成 )，詮釋規約加入「依 **知識名稱** 的「定義名稱」定義計算」；知識文件不作為範本撰寫基礎或調整原則 -->

# TODO(CONVENTION_NAME): 規約名稱

## 宣告

+ 輸出文件 : `.claude/memory/convention/TODO(CONVENTION_FILE): 檔名.md`

## 參考文件

+ TODO(GUIDELINE_NAME): 指南名稱 : `.claude/memory/guideline/TODO(GUIDELINE_FILE): 檔名.md`
  - 若參考的指南檔案不存在 -> 停止進程 -> 列印 `⛔ 參考的指南尚未建立。`

## 詮釋規約

+ 以 **TODO(GUIDELINE_NAME): 指南名稱** 為範本撰寫基礎，逐項將指南條目詮釋為具體的實行範本。
