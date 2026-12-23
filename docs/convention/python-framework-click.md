<!-- 規約文獻預案 : 依據 docs/guidance/program-design.md 撰寫，每個一級標題為一份規約 -->
<!-- 生成方式 : /agentic-engineering:wf-convention docs/convention/python-framework-click.md -->
<!-- Click 8.5 規約 : 依「06 規約組合」的框架規約描述範本撰寫，情境為以裝飾器定義參數的命令列程式 -->
<!-- 版本 : 採用 Click 8.5.1，需要 Python 3.10 以上，與 Python 指南的方向（Python 3.11）相符 -->
<!-- 資安 : 截至 2026-12-23，沒有影響 Click 8.5.1 的公告；CVE-2026-7246（click.edit 的指令注入）只影響 8.3.2 以下，且 PyPI 公告 PYSEC-2026-2132 已撤回 -->
<!-- 範本基礎 : Python 語言範式指南（標準）；專案採用其他等級時，將參考文件的檔名改為 python-programming-paradigms-strict.md 或 python-programming-paradigms-prototype.md -->
<!-- 框架機制 : 2026-12-23 依 Click 8.5.1 原始碼（https://github.com/pallets/click/tree/8.5.1/src/click）與變更紀錄核對；升級版本時須重新核對 -->
<!-- 專案設定 : Python 語言範式指南（標準）沒有交由規約決定的非數值設定 -->
<!-- 範圍 : 不含設定檔格式、日誌框架與測試框架（含 CliRunner），皆另立規約；命令列程式的檔案結構由模組規約決定 -->
<!-- 領域 : 本檔各章節輸出文件所屬的領域，取自所屬指南；位於第一個一級標題之前，工作流不予執行 -->

+ 領域 : Python

# Click 8.5 規約

## 宣告

+ 規約名稱 : Click 8.5 規約
+ 輸出文件 : `.claude/memory/convention/python-framework-click.md`
+ 情境 : Click 8.5 命令列程式

## 參考文件

+ 語言範式指南 : `.claude/memory/guideline/python-programming-paradigms-standard.md`
+ 容錯、可演進性與簡潔性原理憲章 : `.claude/memory/constitution/fault-tolerance-evolvability-and-simplicity.md`
+ 防禦性編程、錯誤處理與資源安全原理憲章 : `.claude/memory/constitution/defensive-programming-error-handling-and-resource-safety.md`

## 詮釋規約

+ 若下列指名的參考文件不存在 -> 停止進程 -> 列印 `⛔ 參考文件尚未建立。`，並列出路徑。
+ 以 **語言範式指南** 為範本撰寫基礎，逐項將指南條目詮釋為 **{{情境}}** 的實行範本。
+ **容錯、可演進性與簡潔性原理憲章** 的 SD-5.1，以及 **防禦性編程、錯誤處理與資源安全原理憲章** 的 CW-5.8 於框架機制層面的寫法，直接寫為規約條目；其餘憲章條目只用於調整指南條目的適用時機與範圍，並寫明理由，不寫為條目。
+ 專案另有外部資安標準時，於本規約引用作為強制約束；標準的內容不依模型的記憶寫入。
+ 框架機制 :
  - 進入點 : 呼叫以 `@click.command` 或 `@click.group` 裝飾的函式時，執行 `Command.main`；預設的獨立模式於結束時呼叫 `sys.exit`，正常結束的代碼為 0，命令函式的回傳值不作為結束代碼。`standalone_mode=False` 時改為回傳結果或傳遞例外。
  - 例外處理 : 獨立模式將 `ClickException` 的訊息輸出至標準錯誤，並以其 `exit_code` 結束；`ClickException` 為 1，`UsageError` 與 `BadParameter` 為 2。`Abort`、`KeyboardInterrupt` 與 `EOFError` 輸出 `Aborted!`，代碼為 1。管線中斷（`errno.EPIPE`）的 `OSError` 不輸出訊息，以代碼 1 結束。其他例外直接向上傳遞，由 Python 輸出追蹤堆疊。
  - 指定結束代碼 : `Context.exit(code)` 先關閉已登記的資源，再以指定的代碼結束。
  - 型別轉換 : 參數依 `type` 轉換，未指定時由 `default` 推斷，兩者皆無時為 `str`；轉換失敗時結束程式，不執行命令函式。以一般函式作為 `type` 時，只有 `ValueError` 轉換為使用錯誤，其他例外直接向上傳遞。
  - 範圍 : `IntRange` 與 `FloatRange` 檢查上下限，超出時失敗；`clamp=True` 時改為修正至邊界值。`FLOAT` 與 `FloatRange` 接受 `nan`；未設定上下限的方向接受無限大。
  - 字串 : `STRING` 不檢查長度與格式，接受空字串。
  - 限定的值 : `Choice` 只接受列出的值，可由列舉類別建立；列舉以成員名稱比對，不以成員的值比對，轉換結果為列舉成員。其他值失敗並列出可用的值。
  - 自訂驗證 : `callback` 於型別轉換後執行，未提供參數且沒有預設值時收到 `None`，布林旗標收到 `False`，`multiple=True` 或 `nargs=-1` 的參數收到空元組；引發 `BadParameter` 時輸出參數名稱與訊息。自訂的 `ParamType` 於 `convert` 中以 `self.fail` 回報失敗。
  - 值的來源 : 依序為命令列、環境變數、`default_map` 與預設值，皆經過相同的型別轉換與 `callback`。
  - 環境變數 : 以 `envvar` 或 `auto_envvar_prefix` 指定；空字串視為未提供。以 `flag_value` 指定非布林值的旗標，其環境變數無法辨識時視為未提供，不回報錯誤。
  - 路徑 : `click.Path` 預設不檢查路徑是否存在；`exists=True` 時檢查，並可檢查類型與權限；`exists=False` 且路徑不存在時，類型與權限的檢查一併略過。預設回傳 `str`，`path_type=pathlib.Path` 時回傳 `Path`。檢查與後續開啟之間，檔案的狀態可能改變。
  - 檔案 : `click.File` 開啟檔案，並於 Context 結束時關閉；寫入模式預設延後至首次寫入時開啟，`atomic=True` 時先寫入同目錄的暫存檔，關閉時取代原檔案；因例外而關閉時同樣取代，原檔案的內容成為未寫完的內容。未指定 `encoding` 時，以 `open` 的預設編碼開啟。
  - 資源釋放 : `Context.with_resource` 登記內容管理器，`Context.call_on_close` 登記清理函式，於 Context 結束時執行，包含發生例外的情況。
  - 共用狀態 : `Context.obj` 傳遞至子命令，`@click.pass_obj` 與 `make_pass_decorator` 將其作為參數傳入；`get_current_context` 由執行緒的區域狀態取得目前的 Context。
  - 未知的參數 : 未定義的選項與多餘的引數預設為使用錯誤；`ignore_unknown_options` 與 `allow_extra_args` 啟用後改為接受。
  - Windows 的引數展開 : 於 Windows 由 `sys.argv` 取得引數時，預設展開萬用字元、使用者目錄與環境變數；`windows_expand_args=False` 停用。
  - 輸出 : `click.echo` 於輸出目標不是終端時移除 ANSI 的 CSI 序列（例如樣式碼），其他控制字元保留；輸出至終端時，外部資料中的控制字元原樣輸出。
  - 敏感資料 : `hide_input=True` 使提示輸入時不顯示內容；命令列引數可由作業系統的行程清單取得。
  - 非同步 : Click 不執行協程；命令函式宣告為 `async def` 時，只產生未執行的協程物件。
  - 外部呼叫 : Click 不發出網路請求，也不提供執行作業的超時機制；超時由發出呼叫的程式碼設定。`click.edit` 等待編輯器結束後才返回，沒有超時參數。
  - 外部程式 : `click.edit` 與 `click.echo_via_pager` 以引數序列啟動編輯器與分頁器，不經過 shell。`click.launch` 以系統的預設程式開啟網址或檔案，不檢查網址的協定與檔案的類型；目標為執行檔時可能直接執行。
  - 注入 : 通過轉換的字串與路徑為未經編碼的原始內容；`nargs=-1` 接收的引數亦同。
+ 專案設定 : 無
+ 指南交由規約決定的非數值設定，依上列專案設定寫入對應的條目，並附上設定檔片段；未列出者不自行決定，列於總結。
+ 條目保留指南的條目編號或名稱，以及 `NON-NEGOTIABLE` 標示，要求只能維持或加嚴。
+ 同一事項由多份憲章規範時，合併為一個條目並列出所有條目編號；要求牴觸時以強度較高者為準，強度相同時列於總結。
+ 每個條目的實行範本附上可直接套用的程式碼或設定檔片段，不只以文字說明寫法。
+ 實行範本只使用 **{{情境}}** 支援的功能，並符合本規約的所有條目；版本差異影響寫法時，寫明適用的版本，並於總結逐一列出供查證。
+ 框架的預設行為已符合條目時，寫明依賴的預設行為，不重複實作。
+ **{{情境}}** 為測試框架時，**防禦性編程、錯誤處理與資源安全原理憲章** 的 CW-5.7 直接寫為規約條目，以該框架的功能落實測試的結構、獨立性與命名；測試的取材與範圍不寫入。不是測試框架時，CW-5.7 不寫入。
+ 檔案結構與量化門檻不寫入，框架規定的檔案位置除外。
+ 實行範本需要憲章與指南未界定的數值時，如超時時間與重試次數，以具名常數表示並註明僅為示意；檢核項目只判定是否設定，不判定數值。
+ 指南條目在 **{{情境}}** 沒有特定寫法時不寫入，列於總結。
+ 框架版本的差異、法規等外部事實，不依模型的記憶寫入，列於總結供查證。
+ 檢核項目依程式碼與專案設定檔的內容判定。
+ 文中引用參考文件時，使用該檔案一級標題的名稱。
