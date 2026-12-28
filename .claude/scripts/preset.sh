#!/usr/bin/env bash
# 預存維護腳本 ( 本專案使用，不隨插件發佈 )
#
# 用法 : preset.sh plan <檔案或目錄>...
#        preset.sh import <檔案或目錄>...
#        preset.sh validate [--hook] <檔案>...
#        preset.sh annotate <指南或規約檔案> <名稱>...
#        preset.sh domains
#        preset.sh hook
#
#   plan     : 分析要收錄至預存的已生成文獻，每行一筆，以 Tab 分隔 :
#              動作、識別、名稱、來源、來源版本、預存版本、依賴、領域
#     + 參數為文獻檔案或目錄；目錄名稱為 constitution、knowledge、guideline、convention 時收錄其中的 .md，
#       其餘目錄 ( 如 .claude/memory ) 收錄其下這四個子目錄的 .md；種類取自文獻所在的目錄名稱
#     + 識別為 <種類>/<代號>，代號為檔名，於同一種類內唯一；目標為 plugins/agentic-engineering/memory/<識別>.md
#     + 動作 : new ( 預存不存在 )、overwrite ( 來源版本較新 )、skip ( 版本相同且內容一致 )
#     + 依賴 : 指南與規約 `+ 依據 :` 所列名稱對應的識別，以 `, ` 分隔；未記錄依據時為「未記錄」，
#       憲章與知識為「—」；名稱以收錄後的預存文獻的一級標題對應 : 指南對應憲章或知識，規約對應指南、憲章或知識
#     + 領域 : 領域參考源中對應到此識別的領域 ( 見 domains )；未對應時為「未對應」
#     + 順序 : 憲章、知識、指南、規約，同種類依代號排序
#     + 有任一問題時不輸出計畫，於標準錯誤逐行列出問題並以結束代碼 1 結束 :
#       無法判定種類、已位於預存目錄、代號格式錯誤、識別重複、缺少一級標題或版本行、版本格式錯誤、
#       含待辦標記、版本相同但內容不同、版本較預存舊、依據無法對應或對應到多份、
#       既有預存指南或規約的依據於收錄後無法對應，以及 domains 的問題
#   import   : 依 plan 的分析結果複製 new 與 overwrite 的文獻；有任一問題時不複製任何檔案
#   validate : 檢查預存文獻格式，每個問題輸出一行 `<檔案>: <問題>`
#     + 檔案位於 plugins/agentic-engineering/memory/constitution/、guideline/、convention/ 或 knowledge/，檔名為代號格式
#     + 含一級標題、含版本行 **Version** 或 **版本** ( 範本的繁體中文寫法 )
#     + 指南或規約若有 `+ 依據 :` 行，所列名稱皆恰為一份可依據的預存文獻的一級標題；未記錄依據者可無此行
#       可依據的種類 : 指南為憲章或知識，規約為指南、憲章或知識
#     + 不含待辦標記 ( --hook 時略過，待辦標記須由人工補齊，不交由代理人自行填入 )
#   annotate : 於預存指南或規約的一級標題後寫入或取代 `+ 依據 : <名稱>, <名稱>`；名稱為可依據的預存文獻的一級標題
#   domains  : 列出領域參考源的對應，每行一筆，以 Tab 分隔 : 識別、領域、描述檔；依描述檔與章節的順序
#     + 領域參考源為生成預存所用的描述 docs/constitution/*-domain.md、docs/knowledge/*-domain.md、docs/guideline/*.md 與 docs/convention/*.md
#     + 指南與規約描述未宣告領域時不提供對應，不視為問題
#     + 描述檔第一個一級標題之前的 `+ 領域 : <名稱>` 為該檔所有章節的領域；工作流不執行一級標題之前的內容
#     + 章節的 `+ 輸出文件 :` 路徑以上層目錄為種類、檔名為代號，組成識別；不依路徑的其餘部分對應
#     + 有任一問題時不輸出，於標準錯誤逐行列出問題並以結束代碼 1 結束 :
#       有章節但缺少或有多行領域、領域名稱不可用、輸出文件無法判定識別、同一識別對應到不同領域
#   hook     : PostToolUse 掛勾入口；自標準輸入讀取工具呼叫 JSON，僅對預存文獻執行 validate --hook，
#              未通過時於標準錯誤列印問題並以結束代碼 2 結束，將問題回饋給代理人
#
# `+ 依據 :` 行指一級標題之後、第一個二級標題之前的行；條目內以知識為來源的依據行不屬於此行。
#
# 結束代碼 : 0 通過；1 未通過或執行失敗；2 參數錯誤，或 hook 檢查未通過

set -u

readonly USAGE='用法 : preset.sh plan <檔案或目錄>...
       preset.sh import <檔案或目錄>...
       preset.sh validate [--hook] <檔案>...
       preset.sh annotate <指南或規約檔案> <名稱>...
       preset.sh domains
       preset.sh hook'
readonly MEMORY_REL="plugins/agentic-engineering/memory"
# 領域參考源 : 生成預存所用的描述檔
readonly DOMAIN_SOURCES="docs/constitution/*-domain.md docs/knowledge/*-domain.md docs/guideline/*.md docs/convention/*.md"
# 收錄與輸出的種類順序 : 依賴在前
readonly KINDS="constitution knowledge guideline convention"
readonly CODE_PATTERN='^[a-z0-9]+(-[a-z0-9]+)*$'
readonly VERSION_PATTERN='^[0-9]+(\.[0-9]+){0,2}$'
# 版本行 : 範本的 `**Version**:`，或其繁體中文寫法 `**版本**:`
readonly VERSION_LINE='\*\*(Version|版本)\*\*:'

usage_error() {
  printf 'preset: %s\n%s\n' "$1" "$USAGE" >&2
  exit 2
}

fail() {
  printf 'preset: %s\n' "$1" >&2
  exit 1
}

# 專案根目錄 : 本腳本位於 <專案>/.claude/scripts/
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)" || fail "無法解析專案目錄。"
readonly ROOT
WIN_ROOT="$(cd "$ROOT" && pwd -W 2>/dev/null || true)"
readonly WIN_ROOT
cd "$ROOT" || fail "無法進入專案目錄：$ROOT"

# ---------------------------------------------------------------------------
# 共用函式
# ---------------------------------------------------------------------------

lower() {
  printf '%s' "$1" | tr 'A-Z' 'a-z'
}

# 僅去除前後的空白與 Tab；[:space:] 在部分環境會將 UTF-8 字元的位元組 0xA0 視為空白
# 結果存入 trimmed，不啟動子殼層，供逐筆處理大量資料的迴圈使用
trimmed=""
trim_value() {
  trimmed="$1"
  while :; do case "$trimmed" in ' '*|$'\t'*) trimmed="${trimmed#?}" ;; *) break ;; esac; done
  while :; do case "$trimmed" in *' '|*$'\t') trimmed="${trimmed%?}" ;; *) break ;; esac; done
}

# 同 trim_value，結果改為輸出
trim() {
  trim_value "$1"
  printf '%s' "$trimmed"
}

# 轉為相對於專案根目錄的路徑；接受相對、POSIX 絕對與 Windows 絕對路徑
relative_path() {
  local path="${1//\\//}" root
  path="${path#./}"
  # 相對路徑不會與根目錄相符，略過比對以免逐檔啟動 tr
  case "$path" in /*|[A-Za-z]:/*) ;; *) printf '%s' "$path"; return ;; esac
  for root in "$ROOT" "$WIN_ROOT"; do
    [ -n "$root" ] || continue
    if [ "$(lower "${path:0:${#root}+1}")" = "$(lower "$root/")" ]; then
      path="${path:${#root}+1}"
      break
    fi
  done
  printf '%s' "$path"
}

is_kind() {
  case "$1" in constitution|knowledge|guideline|convention) return 0 ;; esac
  return 1
}

heading_of() {
  local line
  line="$(grep -m 1 '^# ' "$1" 2>/dev/null)" || return 1
  line="${line%$'\r'}"
  printf '%s' "$(trim "${line#\# }")"
}

# 版本行 `**Version**:` 或 `**版本**:` ( 範本的繁體中文寫法 ) 的版本字串；未記載時無輸出
version_of() {
  local line
  line="$(LC_ALL=C grep -m 1 -E "$VERSION_LINE" "$1" 2>/dev/null)" || return 0
  line="${line%$'\r'}"
  printf '%s' "$line" | LC_ALL=C sed -E 's/.*\*\*(Version|版本)\*\*:[[:space:]]*([^[:space:]|]*).*/\2/'
}

# 比較兩個以 . 分隔的數字版本，輸出 -1、0 或 1
version_cmp() {
  local -a a b
  local i x y
  IFS=. read -ra a <<< "$1"
  IFS=. read -ra b <<< "$2"
  for i in 0 1 2; do
    x="${a[$i]:-0}"
    y="${b[$i]:-0}"
    if ((10#$x > 10#$y)); then printf '1'; return; fi
    if ((10#$x < 10#$y)); then printf -- '-1'; return; fi
  done
  printf '0'
}

# 第一個二級標題之前的 `+ 依據 :` 行；條目內的依據行不計
depends_line_of() {
  local line
  line="$(LC_ALL=C awk '{ sub(/\r$/, "") } /^## / { exit } index($0, "+ 依據 :") == 1 { print; exit }' "$1" 2>/dev/null)"
  [ -n "$line" ] || return 1
  printf '%s' "$line"
}

# `+ 依據 :` 行所列名稱，每行一個；無此行時回傳 1
depends_names_of() {
  local line name
  local -a list
  line="$(depends_line_of "$1")" || return 1
  IFS=',' read -ra list <<< "${line#+ 依據 :}"
  for name in ${list[@]+"${list[@]}"}; do
    name="$(trim "$name")"
    [ -n "$name" ] && printf '%s\n' "$name"
  done
  return 0
}

# 種類可依據的種類 : 指南依據憲章或知識，規約依據指南、憲章或知識
dependency_kinds() {
  case "$1" in
    guideline) printf 'constitution knowledge' ;;
    convention) printf 'constitution knowledge guideline' ;;
  esac
}

# 可依據的種類名稱，用於問題訊息
dependency_label() {
  case "$1" in
    guideline) printf '憲章或知識' ;;
    convention) printf '指南、憲章或知識' ;;
  esac
}

# 可作為依據的預存憲章、知識與指南 : 種類與一級標題的平行陣列，由 load_headings 讀入
h_kind=()
h_name=()

# 讀入可作為依據的預存的一級標題，供 dependency_matches 查詢；標題的判定同 heading_of
# 以單一 grep 讀取全部檔案 : Windows 的 Git Bash 啟動程序很慢，逐檔讀取會使檢查耗時數分鐘
# 不可於 $( ) 中呼叫，否則讀入的標題不會傳回
load_headings() {
  local line kind
  h_kind=()
  h_name=()
  while IFS= read -r line; do
    # 每行為 <檔案>:# <標題>
    case "$line" in "$MEMORY_REL"/*':# '*) ;; *) continue ;; esac
    kind="${line#"$MEMORY_REL"/}"
    line="${line#*:# }"
    trim_value "${line%$'\r'}"
    h_kind+=("${kind%%/*}")
    h_name+=("$trimmed")
  done <<EOF
$(grep -m 1 -H '^# ' "$MEMORY_REL"/constitution/*.md "$MEMORY_REL"/knowledge/*.md "$MEMORY_REL"/guideline/*.md 2>/dev/null)
EOF
}

# 一級標題與名稱相同、可作為該種類依據的預存數量 : 名稱、種類；須先執行 load_headings
dependency_matches() {
  local i allowed count=0
  allowed=" $(dependency_kinds "$2") "
  for i in ${h_kind[@]+"${!h_kind[@]}"}; do
    case "$allowed" in *" ${h_kind[$i]} "*) ;; *) continue ;; esac
    [ "${h_name[$i]}" = "$1" ] && count=$((count + 1))
  done
  printf '%s' "$count"
}

# 名稱恰對應一份可依據的預存時無輸出；否則輸出問題 : 名稱、種類；須先執行 load_headings
dependency_problem() {
  case "$(dependency_matches "$1" "$2")" in
    1) ;;
    0) printf '依據的%s不存在於預存：%s' "$(dependency_label "$2")" "$1" ;;
    *) printf '依據的名稱對應到多份預存%s：%s' "$(dependency_label "$2")" "$1" ;;
  esac
}

# ---------------------------------------------------------------------------
# plan、import : 分析要收錄的文獻
# ---------------------------------------------------------------------------

problems=()
sources=()

add_problem() {
  problems+=("$1")
}

# 將參數展開為文獻檔案，存入 sources
expand_sources() {
  local arg path base kind file found
  for arg in "$@"; do
    path="$(relative_path "$arg")"
    path="${path%/}"
    if [ -f "$path" ]; then
      sources+=("$path")
    elif [ -d "$path" ]; then
      found=0
      base="${path##*/}"
      if is_kind "$base"; then
        for file in "$path"/*.md; do
          [ -f "$file" ] || continue
          sources+=("$file")
          found=1
        done
      else
        for kind in $KINDS; do
          for file in "$path/$kind"/*.md; do
            [ -f "$file" ] || continue
            sources+=("$file")
            found=1
          done
        done
      fi
      [ "$found" -eq 1 ] || add_problem "$path: 目錄中沒有可收錄的文獻"
    else
      add_problem "$path: 路徑不存在"
    fi
  done
}

# 分析結果 : 平行陣列，每個來源文獻一筆
a_action=()
a_kind=()
a_code=()
a_name=()
a_source=()
a_version=()
a_preset_version=()
a_deps=()
a_domain=()

# 收錄後可作為依據的預存憲章、知識與指南 : 識別與名稱的平行陣列
m_ref=()
m_name=()

# 名稱對應到的收錄後識別，每行一個 : 名稱、依據者的種類
refs_of_name() {
  local i allowed
  allowed=" $(dependency_kinds "$2") "
  for i in ${m_ref[@]+"${!m_ref[@]}"}; do
    case "$allowed" in *" ${m_ref[$i]%%/*} "*) ;; *) continue ;; esac
    [ "${m_name[$i]}" = "$1" ] && printf '%s\n' "${m_ref[$i]}"
  done
}

# 將文獻的依據名稱對應為識別，結果存入 mapped ( 以 `, ` 分隔 )；問題加入 problems : 檔案、種類
# 不可於 $( ) 中呼叫，否則問題不會傳回
mapped=""
map_depends() {
  local file="$1" kind="$2" name matches count label
  label="$(dependency_label "$kind")"
  mapped=""
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    matches="$(refs_of_name "$name" "$kind")"
    count="$(printf '%s' "$matches" | grep -c .)"
    case "$count" in
      1) mapped="${mapped:+$mapped, }$matches" ;;
      0) add_problem "$file: 依據的${label}不在預存與本次收錄中：$name" ;;
      *) add_problem "$file: 依據的名稱對應到多份${label}：$name" ;;
    esac
  done <<EOF
$(depends_names_of "$file")
EOF
}

# 領域參考源的對應 : 識別、領域與描述檔的平行陣列
d_ref=()
d_domain=()
d_source=()

# 領域名稱可用時無輸出；否則輸出問題
domain_name_problem() {
  case "$1" in
    '') printf '領域名稱為空' ;;
    *'|'*|*','*|*'、'*|*'`'*) printf '領域名稱只能是一個名稱，不可含「|」「,」「、」或反引號：%s' "$1" ;;
    '—'|'未分類'|'未對應') printf '領域名稱不可為「%s」' "$1" ;;
  esac
}

# 讀取領域參考源，存入 d_ref、d_domain、d_source；問題加入 problems
# 不可於 $( ) 中呼叫，否則對應與問題不會傳回
load_domains() {
  local file line domain count body path kind code ref problem i found
  local -a outputs
  for file in $DOMAIN_SOURCES; do
    [ -f "$file" ] || continue
    domain=""
    count=0
    body=0
    outputs=()
    while IFS= read -r line || [ -n "$line" ]; do
      line="${line%$'\r'}"
      case "$line" in
        '# '*) body=1 ;;
        '+ 領域 :'*)
          if [ "$body" -eq 0 ]; then
            count=$((count + 1))
            domain="$(trim "${line#+ 領域 :}")"
          fi
          ;;
        '+ 輸出文件 :'*)
          if [ "$body" -eq 1 ]; then
            path="${line#+ 輸出文件 :}"
            outputs+=("$(trim "${path//\`/}")")
          fi
          ;;
      esac
    done < "$file"

    # 沒有章節的描述不提供對應
    [ ${#outputs[@]} -gt 0 ] || continue
    if [ "$count" -eq 0 ]; then
      # 指南與規約描述可不宣告領域，其文獻為未對應
      case "$file" in docs/guideline/*|docs/convention/*) continue ;; esac
      add_problem "$file: 第一個一級標題之前缺少 + 領域 : 行"
      continue
    elif [ "$count" -gt 1 ]; then
      add_problem "$file: 第一個一級標題之前有多行 + 領域 :"
      continue
    fi
    problem="$(domain_name_problem "$domain")"
    if [ -n "$problem" ]; then
      add_problem "$file: $problem"
      continue
    fi

    for path in "${outputs[@]}"; do
      kind="${path%/*}"
      kind="${kind##*/}"
      code="${path##*/}"
      code="${code%.md}"
      if ! is_kind "$kind" || [ "$code.md" != "${path##*/}" ] || ! [[ "$code" =~ $CODE_PATTERN ]]; then
        add_problem "$file: 輸出文件無法判定識別：$path"
        continue
      fi
      ref="$kind/$code"
      found=0
      for i in ${d_ref[@]+"${!d_ref[@]}"}; do
        [ "${d_ref[$i]}" = "$ref" ] || continue
        found=1
        [ "${d_domain[$i]}" = "$domain" ] \
          || add_problem "$file: $ref 的領域為 $domain，與 ${d_source[$i]} 的 ${d_domain[$i]} 不同"
      done
      [ "$found" -eq 1 ] && continue
      d_ref+=("$ref")
      d_domain+=("$domain")
      d_source+=("$file")
    done
  done
}

# 識別在領域參考源中的領域；未對應時無輸出
domain_of_ref() {
  local i
  for i in ${d_ref[@]+"${!d_ref[@]}"}; do
    if [ "${d_ref[$i]}" = "$1" ]; then
      printf '%s' "${d_domain[$i]}"
      return 0
    fi
  done
}

analyze() {
  local file dir kind code ref target name version preset_version action order domain seen=" " i found
  load_domains
  expand_sources "$@"
  [ ${#sources[@]} -gt 0 ] || { add_problem "未找到可收錄的文獻"; return; }

  for file in "${sources[@]}"; do
    dir="${file%/*}"
    [ "$dir" = "$file" ] && dir="."
    kind="${dir##*/}"
    code="${file##*/}"
    code="${code%.md}"
    if ! is_kind "$kind"; then
      add_problem "$file: 不在 constitution/、knowledge/、guideline/ 或 convention/ 目錄，無法判定種類"
      continue
    fi
    case "$file" in
      "$MEMORY_REL"/*) add_problem "$file: 已位於預存目錄，不可收錄"; continue ;;
    esac
    if ! [[ "$code" =~ $CODE_PATTERN ]]; then
      add_problem "$file: 檔名不是代號格式 ( 小寫英數與 - )"
      continue
    fi
    ref="$kind/$code"
    case "$seen" in
      *" $ref "*) add_problem "$file: 識別 $ref 重複指定"; continue ;;
    esac
    seen="$seen$ref "

    name="$(heading_of "$file")" || add_problem "$file: 缺少一級標題"
    version="$(version_of "$file")"
    if [ -z "$version" ]; then
      add_problem "$file: 缺少版本行 **Version** 或 **版本**"
    elif ! [[ "$version" =~ $VERSION_PATTERN ]]; then
      add_problem "$file: 版本格式錯誤：$version"
    fi
    grep -q 'TODO(' "$file" && add_problem "$file: 含待辦標記 TODO(，須先補齊"

    target="$MEMORY_REL/$ref.md"
    action=new
    preset_version="—"
    if [ -f "$target" ]; then
      preset_version="$(version_of "$target")"
      if ! [[ "$preset_version" =~ $VERSION_PATTERN ]]; then
        add_problem "$target: 預存缺少可比較的版本"
      elif [[ "$version" =~ $VERSION_PATTERN ]]; then
        order="$(version_cmp "$version" "$preset_version")"
        case "$order" in
          1) action=overwrite ;;
          0)
            if cmp -s "$file" "$target"; then
              action=skip
            else
              add_problem "$file: 版本與預存相同 ( v$version ) 但內容不同，須遞增文獻版本"
            fi
            ;;
          *) add_problem "$file: 版本 v$version 較預存的 v$preset_version 舊" ;;
        esac
      fi
    fi

    a_action+=("$action")
    a_kind+=("$kind")
    a_code+=("$code")
    a_name+=("$name")
    a_source+=("$file")
    a_version+=("${version:-—}")
    a_preset_version+=("${preset_version:-—}")
    a_deps+=("—")
    domain="$(domain_of_ref "$ref")"
    a_domain+=("${domain:-未對應}")
  done

  # 收錄後可作為依據的憲章、知識與指南 : 本次新增或覆寫者以來源為準，其餘沿用預存
  for i in ${a_kind[@]+"${!a_kind[@]}"}; do
    case "${a_kind[$i]}" in constitution|knowledge|guideline) ;; *) continue ;; esac
    case "${a_action[$i]}" in new|overwrite) ;; *) continue ;; esac
    m_ref+=("${a_kind[$i]}/${a_code[$i]}")
    m_name+=("${a_name[$i]}")
  done
  for kind in constitution knowledge guideline; do
    for file in "$MEMORY_REL/$kind"/*.md; do
      [ -f "$file" ] || continue
      code="${file##*/}"
      ref="$kind/${code%.md}"
      found=0
      for i in ${m_ref[@]+"${!m_ref[@]}"}; do
        [ "${m_ref[$i]}" = "$ref" ] && found=1
      done
      [ "$found" -eq 1 ] && continue
      name="$(heading_of "$file")" || continue
      m_ref+=("$ref")
      m_name+=("$name")
    done
  done

  # 收錄的指南與規約 : 依據對應為識別
  for i in ${a_kind[@]+"${!a_kind[@]}"}; do
    case "${a_kind[$i]}" in guideline|convention) ;; *) continue ;; esac
    if depends_line_of "${a_source[$i]}" > /dev/null; then
      map_depends "${a_source[$i]}" "${a_kind[$i]}"
      a_deps[$i]="${mapped:-—}"
    else
      a_deps[$i]="未記錄"
    fi
  done

  # 未在本次收錄的既有預存指南與規約 : 依據於收錄後仍須可對應
  for kind in guideline convention; do
    for file in "$MEMORY_REL/$kind"/*.md; do
      [ -f "$file" ] || continue
      code="${file##*/}"
      case "$seen" in *" $kind/${code%.md} "*) continue ;; esac
      map_depends "$file" "$kind"
    done
  done
}

# 依處理順序列出分析結果的索引 : 憲章、知識、指南、規約，同種類依代號排序
ordered_indexes() {
  local i rank
  for i in ${a_kind[@]+"${!a_kind[@]}"}; do
    case "${a_kind[$i]}" in constitution) rank=1 ;; knowledge) rank=2 ;; guideline) rank=3 ;; *) rank=4 ;; esac
    printf '%s\t%s\t%s\n' "$rank" "${a_code[$i]}" "$i"
  done | LC_ALL=C sort -t "$(printf '\t')" -k1,1n -k2,2 | cut -f3
}

report_problems() {
  local problem
  for problem in "${problems[@]}"; do
    printf '%s\n' "$problem" >&2
  done
}

do_plan() {
  [ $# -ge 1 ] || usage_error "未指定要收錄的檔案或目錄。"
  local i
  analyze "$@"
  if [ ${#problems[@]} -gt 0 ]; then
    report_problems
    return 1
  fi
  for i in $(ordered_indexes); do
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${a_action[$i]}" "${a_kind[$i]}/${a_code[$i]}" "${a_name[$i]}" \
      "${a_source[$i]}" "${a_version[$i]}" "${a_preset_version[$i]}" "${a_deps[$i]}" "${a_domain[$i]}"
  done
}

do_domains() {
  [ $# -eq 0 ] || usage_error "參數數量錯誤。"
  local i
  load_domains
  if [ ${#problems[@]} -gt 0 ]; then
    report_problems
    return 1
  fi
  for i in ${d_ref[@]+"${!d_ref[@]}"}; do
    printf '%s\t%s\t%s\n' "${d_ref[$i]}" "${d_domain[$i]}" "${d_source[$i]}"
  done
}

do_import() {
  [ $# -ge 1 ] || usage_error "未指定要收錄的檔案或目錄。"
  local i target
  analyze "$@"
  if [ ${#problems[@]} -gt 0 ]; then
    report_problems
    return 1
  fi
  for i in $(ordered_indexes); do
    target="$MEMORY_REL/${a_kind[$i]}/${a_code[$i]}.md"
    case "${a_action[$i]}" in
      skip)
        printf 'skipped: %s ( v%s 與預存相同 )\n' "$target" "${a_version[$i]}"
        continue
        ;;
    esac
    mkdir -p "${target%/*}" || fail "無法建立目錄：${target%/*}"
    cp "${a_source[$i]}" "$target" || fail "無法複製：${a_source[$i]}"
    if [ "${a_action[$i]}" = overwrite ]; then
      printf 'overwritten: %s ( v%s → v%s，來源 %s )\n' "$target" "${a_preset_version[$i]}" "${a_version[$i]}" "${a_source[$i]}"
    else
      printf 'created: %s ( v%s，來源 %s )\n' "$target" "${a_version[$i]}" "${a_source[$i]}"
    fi
  done
}

# ---------------------------------------------------------------------------
# validate
# ---------------------------------------------------------------------------

# 列印單一檔案的問題；hook 模式略過待辦標記；須先執行 load_headings
validate_file() {
  local file="$1" mode="$2" kind code name problem

  case "$file" in
    "$MEMORY_REL"/constitution/*.md) kind=constitution ;;
    "$MEMORY_REL"/guideline/*.md) kind=guideline ;;
    "$MEMORY_REL"/convention/*.md) kind=convention ;;
    "$MEMORY_REL"/knowledge/*.md) kind=knowledge ;;
    *) printf '%s: 不在預存目錄 %s/constitution/、guideline/、convention/ 或 knowledge/\n' "$file" "$MEMORY_REL"; return ;;
  esac
  code="${file##*/}"
  code="${code%.md}"
  [[ "$code" =~ $CODE_PATTERN ]] || printf '%s: 檔名不是代號格式 ( 小寫英數與 - )\n' "$file"
  if [ ! -f "$file" ]; then
    printf '%s: 檔案不存在\n' "$file"
    return
  fi

  heading_of "$file" >/dev/null || printf '%s: 缺少一級標題\n' "$file"
  [[ "$(version_of "$file")" =~ ^[0-9] ]] || printf '%s: 缺少版本行 **Version** 或 **版本**\n' "$file"

  if [ "$kind" = guideline ] || [ "$kind" = convention ]; then
    while IFS= read -r name; do
      [ -n "$name" ] || continue
      problem="$(dependency_problem "$name" "$kind")"
      [ -z "$problem" ] || printf '%s: %s\n' "$file" "$problem"
    done <<EOF
$(depends_names_of "$file")
EOF
  fi

  if [ "$mode" != hook ] && grep -q 'TODO(' "$file"; then
    printf '%s: 含待辦標記 TODO(\n' "$file"
  fi
}

do_validate() {
  local mode=full file problems=""
  if [ "${1:-}" = --hook ]; then
    mode=hook
    shift
  fi
  [ $# -ge 1 ] || usage_error "未指定檔案。"
  load_headings
  for file in "$@"; do
    problems+="$(validate_file "$(relative_path "$file")" "$mode")"
    [ -n "$problems" ] && problems+=$'\n'
  done
  problems="$(printf '%s' "$problems" | sed '/^$/d')"
  if [ -n "$problems" ]; then
    printf '%s\n' "$problems"
    return 1
  fi
  return 0
}

# ---------------------------------------------------------------------------
# annotate
# ---------------------------------------------------------------------------

do_annotate() {
  [ $# -ge 2 ] || usage_error "參數不足。"
  local file kind name line tmp problem joined=""
  file="$(relative_path "$1")"
  shift
  case "$file" in
    "$MEMORY_REL"/guideline/*.md) kind=guideline ;;
    "$MEMORY_REL"/convention/*.md) kind=convention ;;
    *) fail "僅能標註預存指南或預存規約：$file" ;;
  esac
  [ -f "$file" ] || fail "檔案不存在：$file"
  heading_of "$file" >/dev/null || fail "缺少一級標題：$file"
  load_headings
  for name in "$@"; do
    name="$(trim "$name")"
    problem="$(dependency_problem "$name" "$kind")"
    [ -z "$problem" ] || fail "$problem"
    joined="${joined:+$joined, }$name"
  done
  line="+ 依據 : $joined"

  tmp="$file.tmp.$$"
  if depends_line_of "$file" >/dev/null; then
    # 僅取代第一個二級標題之前的依據行，不動條目內的依據行
    LC_ALL=C awk -v BINMODE=3 -v new="$line" '
      { raw = $0; cr = ""; if (sub(/\r$/, "", raw)) cr = "\r" }
      index(raw, "## ") == 1 { body = 1 }
      !done && !body && index(raw, "+ 依據 :") == 1 { print new cr; done = 1; next }
      { print }
    ' "$file" > "$tmp" || fail "無法更新：$file"
  else
    awk -v BINMODE=3 -v new="$line" '
      { raw = $0; cr = ""; if (sub(/\r$/, "", raw)) cr = "\r" }
      pending { if (raw != "") print cr; pending = 0 }
      { print }
      !done && index(raw, "# ") == 1 { print cr; print new cr; done = 1; pending = 1 }
    ' "$file" > "$tmp" || fail "無法更新：$file"
  fi
  cat "$tmp" > "$file" || fail "無法寫入：$file"
  rm -f "$tmp"
  printf 'updated: %s ( %s )\n' "$file" "$line"
}

# ---------------------------------------------------------------------------
# hook
# ---------------------------------------------------------------------------

do_hook() {
  local input path problems
  input="$(cat)"
  path="$(printf '%s' "$input" | tr -d '\r\n' | sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
  [ -n "$path" ] || return 0
  path="${path//\\\\/\\}"
  path="$(relative_path "$path")"
  case "$path" in
    "$MEMORY_REL"/constitution/*.md|"$MEMORY_REL"/guideline/*.md|"$MEMORY_REL"/convention/*.md|"$MEMORY_REL"/knowledge/*.md) ;;
    *) return 0 ;;
  esac
  load_headings
  problems="$(validate_file "$path" hook)"
  if [ -n "$problems" ]; then
    printf '預存格式檢查未通過，請修正：\n%s\n' "$problems" >&2
    exit 2
  fi
  return 0
}

# ---------------------------------------------------------------------------
# 執行
# ---------------------------------------------------------------------------

[ $# -ge 1 ] || usage_error "參數不足。"
action="$1"
shift
case "$action" in
  plan) do_plan "$@" ;;
  import) do_import "$@" ;;
  validate) do_validate "$@" ;;
  annotate) do_annotate "$@" ;;
  domains) do_domains "$@" ;;
  hook) [ $# -eq 0 ] || usage_error "參數數量錯誤。"; do_hook ;;
  *) usage_error "不支援的動作：$action ( 可用：plan、import、validate、annotate、domains、hook )" ;;
esac
