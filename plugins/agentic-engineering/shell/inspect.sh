#!/usr/bin/env bash
# workkit-inspect-project 專案檢視腳本
#
# 用法 : inspect.sh run "<專案目錄>"
#
#   run : 依檢核清單 ( skills/workkit-inspect-project/checklist.md ) 檢視專案的建置狀態
#     + 寫入 <專案目錄>/.claude/cache/workkit-inspect-project/result.md，依序為「## 建議動作」與「## 檢核結果」
#     + 標準輸出列印「## 建議動作」、「## 總結」與 result.md 的位置
#     + 檢核清單為本腳本的判定規格；修改檢核時須同步修改本腳本
#
# 依賴的插件腳本 : init-project.sh ( check )、definition.sh ( status、detail )、memory.sh ( resolve )
#
# 結束代碼 : 0 檢視完成 ( 不論檢核是否通過 )；1 執行失敗；2 參數錯誤
# 本腳本不讀取標準輸入、不互動詢問；除 result.md 外不修改任何檔案。

set -u

readonly USAGE='用法 : inspect.sh run "<專案目錄>"'
readonly CACHE_DIR=".claude/cache/workkit-inspect-project"
readonly RESULT_PATH="$CACHE_DIR/result.md"
readonly DEFINITION_DIR=".claude/memory/definition"
readonly DEFAULT_ARCHITECTURE=".claude/memory/infrastructure/architecture.md"

# 插件根目錄 : 本腳本位於 <插件>/shell/，須於切換至專案目錄前解析
PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || {
  printf 'inspect: 無法解析插件目錄。\n' >&2
  exit 1
}
readonly PLUGIN_DIR
readonly SHELL_DIR="$PLUGIN_DIR/shell"
readonly INIT_ITEMS_PATH="$PLUGIN_DIR/skills/workkit-init-project/references/init-items.md"

fail() {
  printf 'inspect: %s\n' "$1" >&2
  exit 1
}

usage_error() {
  printf 'inspect: %s\n%s\n' "$1" "$USAGE" >&2
  exit 2
}

# ---------------------------------------------------------------------------
# 參數
# ---------------------------------------------------------------------------

[ $# -eq 2 ] || usage_error "參數數量錯誤。"
[ "$1" = "run" ] || usage_error "不支援的動作：$1 ( 可用：run )"
project_dir="${2//\\//}"
[ -d "$project_dir" ] || usage_error "專案目錄不存在：$project_dir"
cd "$project_dir" || fail "無法進入專案目錄：$project_dir"

work_dir="$(mktemp -d 2>/dev/null || mktemp -d -t inspect)" || fail "無法建立暫存目錄。"
trap 'rm -rf "$work_dir"' EXIT
readonly RESULTS="$work_dir/results"
readonly ACTIONS="$work_dir/actions"
readonly HINTS="$work_dir/hints"
: > "$RESULTS"; : > "$ACTIONS"; : > "$HINTS"

# ---------------------------------------------------------------------------
# 共用函式
# ---------------------------------------------------------------------------

# 去除前後空白、Tab 與 CR；[:space:] 在部分環境會將 UTF-8 字元的位元組 0xA0 視為空白，故不使用
trim() {
  local value="${1%$'\r'}"
  while :; do case "$value" in ' '*|$'\t'*) value="${value#?}" ;; *) break ;; esac; done
  while :; do case "$value" in *' '|*$'\t') value="${value%?}" ;; *) break ;; esac; done
  printf '%s' "$value"
}

# 路徑正規化 : 去除包住路徑的反引號與引號、分隔符號統一為 /、去除開頭的 ./
normalize_path() {
  local value
  value="$(trim "$1")"
  value="${value//\`/}"
  value="${value//\"/}"
  value="${value//\'/}"
  value="${value//\\//}"
  value="$(trim "$value")"
  while :; do case "$value" in ./*) value="${value#./}" ;; *) break ;; esac; done
  printf '%s' "$value"
}

# 表格儲存格 : | 改為 \|，換行改為空白
cell() {
  local value="${1//|/\\|}"
  printf '%s' "${value//$'\n'/ }"
}

# 新增一筆檢核結果 : 編號、檢核項目、結果 ( pass、fail、na )、位置、說明
add_result() {
  printf '%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4" "$5" >> "$RESULTS"
}

result_of() {
  awk -F'\t' -v id="$1" '$1 == id { print $3; exit }' "$RESULTS"
}

# 定義中第一個一級標題之前，標示 [x] 或 [X] 的預存項目代號
definition_presets() {
  LC_ALL=C awk '
    { sub(/\r$/, "") }
    /^# / { exit }
    /^[ \t]*- \[[xX]\]/ {
      if (match($0, /\([ \t]*[a-z0-9-]+[ \t]*\)[ \t]*$/)) {
        code = substr($0, RSTART + 1, RLENGTH - 1)
        gsub(/[ \t()]/, "", code)
        print code
      }
    }
  ' "$1"
}

# 定義中每個一級標題章節一行 : 章節名稱、欄位值 ( 第一個符合「+ <欄位> :」的行 )，以 Tab 分隔
# 標題行號列於第三個參數 ( 以 , 分隔 ) 的章節為未編輯的範例，不列出
definition_field() {
  LC_ALL=C awk -v field="$2" -v skip=",${3:-}," '
    function flush() { if (inside) print name "\t" value }
    { sub(/\r$/, "") }
    /^# / { flush(); inside = !index(skip, "," NR ","); name = substr($0, 3); value = ""; found = 0; next }
    inside && !found && index($0, "+ " field " :") == 1 {
      value = substr($0, length("+ " field " :") + 1)
      found = 1
    }
    END { flush() }
  ' "$1"
}

# 列出定義未填寫的項目 : 定義名稱
definition_lines() {
  local number chapter section kind item content reason where
  while IFS="$(printf '\t')" read -r number chapter section kind item content; do
    [ -n "$number" ] || continue
    case "$kind" in
      todo) reason="仍為待辦標記" ;;
      residual) reason="提示文字尚未取代" ;;
      blank) reason="沒有內容" ;;
      absent) reason="缺少此欄位" ;;
      *) reason="$kind" ;;
    esac
    where=""
    [ "$chapter" = "—" ] || where="，章節「$chapter」"
    [ "$section" = "—" ] || where="$where 的「$section」"
    printf '  - 第 %s 行%s : %s，%s : `` %s ``\n' "$number" "$where" "$item" "$reason" "$content"
  done <<EOF
$(bash "$SHELL_DIR/definition.sh" detail . "$1")
EOF
}

# 定義的狀態 ( 取自 definition.sh )
def_status() { awk -F'\t' -v n="$1" '$1 == n { print $2; exit }' "$work_dir/definitions"; }
def_numbers() { awk -F'\t' -v n="$1" '$1 == n { print $3; exit }' "$work_dir/definitions"; }
# 定義可供工作流執行 : 已填寫，或其餘章節皆為應忽略的範例
def_ready() { case "$(def_status "$1")" in filled|sample) return 0 ;; *) return 1 ;; esac; }

# ---------------------------------------------------------------------------
# 取得專案狀態
# ---------------------------------------------------------------------------

[ -f "$INIT_ITEMS_PATH" ] || fail "找不到建置清單：$INIT_ITEMS_PATH"
init_codes="$(LC_ALL=C awk '
  /^## 2\./ { section = 1; next }
  /^## / { section = 0 }
  section && /^\| `/ { split($0, cols, "|"); code = cols[2]; gsub(/[` \t]/, "", code); print code }
' "$INIT_ITEMS_PATH")"
[ -n "$init_codes" ] || fail "建置清單第 2 節沒有項目：$INIT_ITEMS_PATH"

init_pending=""
for code in $init_codes; do
  status="$(bash "$SHELL_DIR/init-project.sh" "$code" check . 2> "$work_dir/stderr")" \
    || fail "專案初始化狀態檢查失敗 ( $code )：$(cat "$work_dir/stderr")"
  [ "$status" = "exists" ] || init_pending="${init_pending:+$init_pending, }$code"
  [ "$status" = "exists" ] || init_states="${init_states:+$init_states、}$code ( $status )"
done

bash "$SHELL_DIR/definition.sh" status . > "$work_dir/definitions" 2> "$work_dir/stderr" \
  || fail "記憶定義狀態檢查失敗：$(cat "$work_dir/stderr")"

# ---------------------------------------------------------------------------
# C1 專案初始化
# ---------------------------------------------------------------------------

if [ -z "$init_pending" ]; then
  init_count=0
  for code in $init_codes; do init_count=$((init_count + 1)); done
  add_result C1.1 "建置清單項目皆已建立" pass "init-project.sh check" "$init_count 項皆為 exists"
else
  add_result C1.1 "建置清單項目皆已建立" fail "${init_states:-}" "缺少或部分缺少的項目須建置"
fi

summary_hits=""
summary_files=0
for file in README.md AGENTS.md; do
  [ -f "$file" ] || continue
  summary_files=$((summary_files + 1))
  for number in $(grep -n 'TODO(PROJECT_SUMMARY)' "$file" | cut -d: -f1); do
    summary_hits="${summary_hits:+$summary_hits、}\`$file\` 第 $number 行"
  done
done
if [ "$summary_files" -eq 0 ]; then
  add_result C1.2 "專案簡介已填寫" na "README.md、AGENTS.md" "兩個檔案皆不存在，由 C1.1 判定"
elif [ -z "$summary_hits" ]; then
  add_result C1.2 "專案簡介已填寫" pass "README.md、AGENTS.md" "不含 TODO(PROJECT_SUMMARY)"
else
  add_result C1.2 "專案簡介已填寫" fail "$summary_hits" "仍為專案簡介的待辦標記"
  printf -- '+ %s仍為專案簡介的待辦標記，請直接編輯補齊。\n' "$summary_hits" >> "$HINTS"
fi

# ---------------------------------------------------------------------------
# C2 記憶定義
# ---------------------------------------------------------------------------

# 編號 定義名稱 檢核項目
c2_items="C2.1 architecture 架構定義已填寫
C2.2 constitution 憲章定義已填寫
C2.3 guideline 指南定義已填寫
C2.4 convention 規約定義已填寫
C2.5 checks 檢查定義已填寫
C2.6 knowledge 知識定義已填寫"

while read -r id name label; do
  status="$(def_status "$name")"
  numbers="$(def_numbers "$name")"
  path="$DEFINITION_DIR/$name.md"
  case "$status" in
    filled)   add_result "$id" "$label" pass "$path" "已填寫" ;;
    sample)   add_result "$id" "$label" pass "$path" "已填寫，忽略第 ${numbers//,/、} 行起未編輯的範例章節" ;;
    empty)    add_result "$id" "$label" fail "$path 第 ${numbers//,/、} 行" "沒有勾選預存，範例章節也未編輯" ;;
    missing)  add_result "$id" "$label" fail "$path" "定義不存在" ;;
    todo)     add_result "$id" "$label" fail "$path 第 ${numbers//,/、} 行" "有未填寫的項目，含待辦標記" ;;
    residual) add_result "$id" "$label" fail "$path 第 ${numbers//,/、} 行" "有未填寫的項目" ;;
    *)        fail "無法取得定義狀態：$name" ;;
  esac
done <<EOF
$c2_items
EOF

# ---------------------------------------------------------------------------
# C3 階段產出
# ---------------------------------------------------------------------------

# C3.1 架構記憶 : 路徑取自 AGENTS.md 的「+ 架構記憶 :」行
architecture_path="$DEFAULT_ARCHITECTURE"
if [ -f AGENTS.md ]; then
  line="$(LC_ALL=C awk '{ sub(/\r$/, "") } index($0, "+ 架構記憶 :") == 1 { print substr($0, length("+ 架構記憶 :") + 1); exit }' AGENTS.md)"
  case "$line" in
    *'TODO('*|'') ;;
    *) architecture_path="$(normalize_path "$line")" ;;
  esac
fi
if [ -f "$architecture_path" ]; then
  add_result C3.1 "架構記憶已產出" pass "$architecture_path" "檔案存在"
else
  add_result C3.1 "架構記憶已產出" fail "$architecture_path" "檔案不存在"
fi

# 憲章、知識、指南、規約 : 定義已填寫時依輸出文件與勾選預存判定；未填寫時依記憶目錄判定
# optional 為 yes 時 ( 知識 )，已填寫且未宣告任何輸出文件或勾選預存的定義視為不使用，判定為通過
check_documents() {
  local id="$1" label="$2" name="$3" kind="$4" presets="$5" stage="$6" optional="${7:-no}"
  local path="$DEFINITION_DIR/$name.md" outputs missing="" problems="" count=0 chapter value target skip

  if ! def_ready "$name"; then
    if ls ".claude/memory/$kind/"*.md > /dev/null 2>&1; then
      add_result "$id" "$label" pass ".claude/memory/$kind/" "定義未記錄，依記憶目錄判定"
      printf -- '+ %s的產出已存在，但定義 `%s` 未填寫，產出可能以對話輸入生成；若日後需以定義重新生成，須先補齊定義。\n' "$stage" "$path" >> "$HINTS"
    else
      add_result "$id" "$label" fail "$path" "定義未填寫，無法取得產出路徑"
    fi
    return 0
  fi

  # sample 的行號為應忽略的範例章節
  skip="$(def_numbers "$name")"
  outputs="$work_dir/outputs"
  : > "$outputs"
  while IFS="$(printf '\t')" read -r chapter value; do
    [ -n "$chapter" ] || continue
    value="$(normalize_path "$value")"
    if [ -z "$value" ]; then
      problems="${problems:+$problems、}章節「$(trim "$chapter")」未宣告輸出文件"
    else
      printf '%s\n' "$value" >> "$outputs"
    fi
  done <<EOF
$(definition_field "$path" "輸出文件" "$skip")
EOF

  if [ "$presets" = "yes" ]; then
    # 定義只列出代號，種類由定義決定；以 <種類>/<代號> 識別交給 memory.sh
    codes="$(definition_presets "$path" | sed "s|^|$kind/|" | tr '\n' ' ')"
    if [ -n "$(trim "$codes")" ]; then
      # shellcheck disable=SC2086
      bash "$SHELL_DIR/memory.sh" resolve $codes > "$work_dir/resolved" 2> "$work_dir/stderr" \
        || fail "預存解析失敗：$(cat "$work_dir/stderr")"
      awk -F'\t' '{ print $4 }' "$work_dir/resolved" >> "$outputs"
    fi
  fi

  while read -r target; do
    [ -n "$target" ] || continue
    count=$((count + 1))
    [ -f "$target" ] || missing="${missing:+$missing、}$target"
  done < "$outputs"

  if [ "$count" -eq 0 ] && [ -z "$problems" ]; then
    if [ "$optional" = "yes" ]; then
      add_result "$id" "$label" pass "$path" "定義未宣告任何輸出文件或勾選的預存，視為不使用 ( 選用 )"
      return 0
    fi
    problems="定義未宣告任何輸出文件或勾選的預存"
  fi
  if [ -n "$problems" ]; then
    add_result "$id" "$label" fail "$path" "$problems"
  elif [ -n "$missing" ]; then
    add_result "$id" "$label" fail "$missing" "輸出文件不存在"
  else
    add_result "$id" "$label" pass "$path" "$count 個輸出文件皆存在"
  fi
}

check_documents C3.2 "憲章已產出" constitution constitution yes 憲章
check_documents C3.3 "指南已產出" guideline guideline yes 指南
check_documents C3.4 "規約已產出" convention convention yes 規約

# C3.5 規約檢查 : 每個檢查定義章節的輸出目錄皆含 manifest.txt
checks_pending="$work_dir/checks-pending"
: > "$checks_pending"
checks_path="$DEFINITION_DIR/checks.md"
if [ "$(def_status checks)" != "filled" ]; then
  if ls .claude/checks/*/manifest.txt > /dev/null 2>&1; then
    add_result C3.5 "規約檢查已產出" pass ".claude/checks/" "定義未記錄，依檢查目錄判定"
    printf -- '+ 規約檢查的產出已存在，但定義 `%s` 未填寫，產出可能以對話輸入生成；若日後需以定義重新生成，須先補齊定義。\n' "$checks_path" >> "$HINTS"
  else
    add_result C3.5 "規約檢查已產出" fail "$checks_path" "定義未填寫，無法取得產出路徑"
  fi
else
  missing=""; problems=""; count=0
  conventions="$(definition_field "$checks_path" "規約文件")"
  outdirs="$(definition_field "$checks_path" "輸出目錄")"
  index=0
  while IFS="$(printf '\t')" read -r chapter convention; do
    [ -n "$chapter" ] || continue
    index=$((index + 1))
    count=$((count + 1))
    convention="$(normalize_path "$convention")"
    outdir="$(printf '%s\n' "$outdirs" | sed -n "${index}p" | cut -f2)"
    outdir="$(normalize_path "$outdir")"
    if [ -z "$convention" ]; then
      problems="${problems:+$problems、}章節「$(trim "$chapter")」未指定規約文件"
      continue
    fi
    if [ -z "$outdir" ]; then
      base="${convention##*/}"
      outdir=".claude/checks/${base%.*}"
    fi
    outdir="${outdir%/}"
    if [ ! -f "$outdir/manifest.txt" ]; then
      missing="${missing:+$missing、}$outdir/manifest.txt"
      printf '%s\n' "$convention" >> "$checks_pending"
    fi
  done <<EOF
$conventions
EOF
  if [ "$count" -eq 0 ]; then
    add_result C3.5 "規約檢查已產出" fail "$checks_path" "定義未包含任何章節"
  elif [ -n "$problems" ]; then
    add_result C3.5 "規約檢查已產出" fail "$checks_path" "$problems"
  elif [ -n "$missing" ]; then
    add_result C3.5 "規約檢查已產出" fail "$missing" "執行清單不存在"
  else
    add_result C3.5 "規約檢查已產出" pass "$checks_path" "$count 個章節的執行清單皆存在"
  fi
fi

# C3.6 知識 : 選用；定義已填寫且未包含任何章節或勾選的預存時視為不使用
check_documents C3.6 "知識已產出" knowledge knowledge yes 知識 yes

# ---------------------------------------------------------------------------
# 建議動作
# ---------------------------------------------------------------------------

# 順序 階段 叫用指令 定義名稱 定義項目 產出項目
stages="1|專案初始化|/agentic-engineering:workkit-init-project|-|-|C1.1
2|架構記憶|/agentic-engineering:workkit-generate-architecture|architecture|C2.1|C3.1
3|憲章|/agentic-engineering:wf-constitution|constitution|C2.2|C3.2
4|知識|/agentic-engineering:wf-knowledge|knowledge|C2.6|C3.6
5|指南|/agentic-engineering:wf-guideline|guideline|C2.3|C3.3
6|規約|/agentic-engineering:wf-convention|convention|C2.4|C3.4
7|規約檢查|/agentic-engineering:workkit-generate-checks|checks|C2.5|C3.5"

prompt_block() {
  printf '```markdown\n%s\n```\n\n' "$1" >> "$ACTIONS"
}

next_found=0
incomplete=0
while IFS='|' read -r order stage command name def_id out_id; do
  [ "$(result_of "$out_id")" = "pass" ] && continue
  incomplete=$((incomplete + 1))
  if [ "$next_found" -eq 0 ]; then state="下一步"; next_found=1; else state="前置完成後執行"; fi
  printf '### %s. %s ( %s )\n\n' "$order" "$stage" "$state" >> "$ACTIONS"

  def_ok=1
  fill_note="填寫完成後送出："
  if [ "$name" != "-" ] && [ "$(result_of "$def_id")" != "pass" ]; then
    def_ok=0
    path="$DEFINITION_DIR/$name.md"
    case "$(def_status "$name")" in
      missing)
        fill_note="範本建立並填寫完成後送出："
        printf -- '+ 定義 `%s` 不存在；專案初始化的 `definition` 項目會建立範本。\n\n' "$path" >> "$ACTIONS" ;;
      empty)
        fill_note="勾選或填寫完成後送出："
        printf -- '+ 定義 `%s` 沒有勾選預存，範例章節也未編輯；勾選需要的預存，或填寫範例章節，擇一即可。\n\n' "$path" >> "$ACTIONS" ;;
      *)
        printf -- '+ 定義 `%s` 須先填寫，連同範本提示文字一併取代：\n' "$path" >> "$ACTIONS"
        definition_lines "$name" >> "$ACTIONS"
        printf '\n' >> "$ACTIONS" ;;
    esac
  fi

  case "$order" in
    1)
      prompt_block "$command
+ 建置項目 : $init_pending" ;;
    2)
      if [ "$def_ok" -eq 1 ]; then
        prompt_block "$command"
      else
        printf '可先填寫定義，或填寫下方欄位後送出：\n\n' >> "$ACTIONS"
        prompt_block "$command
+ 專案類型 :
+ 架構描述 :"
      fi ;;
    4)
      if [ "$def_ok" -eq 0 ]; then
        printf -- '+ 知識文件為選用；不使用時刪除定義中的範例章節且不勾選預存即為完成，無須執行工作流。\n\n' >> "$ACTIONS"
        printf '使用時%s\n\n' "$fill_note" >> "$ACTIONS"
      fi
      prompt_block "$command" ;;
    7)
      if [ "$def_ok" -eq 1 ] && [ -s "$checks_pending" ]; then
        while read -r convention; do
          prompt_block "$command
+ 規約文件 : $convention"
        done < "$checks_pending"
      else
        [ "$def_ok" -eq 1 ] || printf '%s\n\n' "$fill_note" >> "$ACTIONS"
        prompt_block "$command"
      fi ;;
    *)
      [ "$def_ok" -eq 1 ] || printf '%s\n\n' "$fill_note" >> "$ACTIONS"
      prompt_block "$command" ;;
  esac
done <<EOF
$stages
EOF

if [ "$incomplete" -eq 0 ]; then
  printf '所有建置階段皆已完成。\n\n' >> "$ACTIONS"
fi
if [ -s "$HINTS" ]; then
  { printf '### 其他提示\n\n'; cat "$HINTS"; printf '\n'; } >> "$ACTIONS"
fi
if [ "$incomplete" -gt 0 ] || [ -s "$HINTS" ]; then
  printf '### 完成後重新檢視\n\n' >> "$ACTIONS"
  prompt_block "/agentic-engineering:workkit-inspect-project"
fi

# ---------------------------------------------------------------------------
# 輸出
# ---------------------------------------------------------------------------

passed="$(awk -F'\t' '$3 == "pass"' "$RESULTS" | wc -l | tr -d ' ')"
failed="$(awk -F'\t' '$3 == "fail"' "$RESULTS" | wc -l | tr -d ' ')"
skipped="$(awk -F'\t' '$3 == "na"' "$RESULTS" | wc -l | tr -d ' ')"

mkdir -p "$CACHE_DIR" || fail "無法建立快取目錄：$CACHE_DIR"
{
  printf '## 建議動作\n\n'
  cat "$ACTIONS"
  printf '## 檢核結果\n\n'
  printf '| 編號 | 檢核項目 | 結果 | 位置 | 說明 |\n|---|---|---|---|---|\n'
  while IFS="$(printf '\t')" read -r id label result location note; do
    case "$result" in
      pass) mark="✅ 通過" ;;
      fail) mark="❌ 未通過" ;;
      *)    mark="➖ 不適用" ;;
    esac
    printf '| %s | %s | %s | %s | %s |\n' "$id" "$(cell "$label")" "$mark" "$(cell "$location")" "$(cell "$note")"
  done < "$RESULTS"
} > "$RESULT_PATH" || fail "無法寫入檢視結果：$RESULT_PATH"

printf '## 建議動作\n\n'
cat "$ACTIONS"
printf '## 總結\n\n'
printf -- '+ 通過 %s 項、未通過 %s 項、不適用 %s 項。\n' "$passed" "$failed" "$skipped"
[ "$failed" -eq 0 ] && printf -- '+ 所有階段皆已完成。\n'
printf -- '+ 完整內容 : `%s`，含檢核結果表。\n' "$RESULT_PATH"
