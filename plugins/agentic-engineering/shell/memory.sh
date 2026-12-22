#!/usr/bin/env bash
# 預存記憶腳本 : 讀取插件 memory/catalog.md，列出、解析依賴與複製預存憲章、指南、規約及知識
#
# 用法 : memory.sh list [constitution|guideline|convention|knowledge]
#        memory.sh checkboxes <constitution|guideline|convention|knowledge>
#        memory.sh resolve <識別>...
#        memory.sh info <識別>
#        memory.sh copy "<專案目錄>" <識別>... [--force]
#        memory.sh seed "<專案目錄>" <識別> "<目標路徑>"
#
#   識別       : `<種類>/<代號>`，例如 constitution/clean-code-and-readability；代號於同一種類內唯一，
#                不同種類可使用相同代號；識別即 catalog 檔案欄去除 .md
#   list       : 每行一筆，以 Tab 分隔 : 識別、種類、領域、名稱、檔案、依賴、版本；未標示領域時領域為 —
#   checkboxes : 指定種類的勾選清單，供定義範本使用；種類由定義決定
#                + 有任一預存標示領域時依領域分組 : 領域行 `  - <領域>`，其下每筆 `    - [ ] <名稱> ( <代號> )`；
#                  領域依目錄中首次出現的順序，未標示領域者列於最後的「未分類」之下
#                + 皆未標示領域時不分組 : 每行一筆 `  - [ ] <名稱> ( <代號> )`
#   resolve    : 列出識別與其依賴的完整集合，依賴在前；以 Tab 分隔 : 識別、種類、名稱、目標路徑、版本
#   info       : 列出單一預存的識別、代號、種類、領域、名稱、版本、來源、目標、依賴
#   copy       : 將指定識別 ( 不自動加入依賴 ) 複製至專案的 .claude/memory/<種類>/；既有檔案僅於 --force 覆寫
#   seed       : 將預存複製至指定的目標路徑作為改寫的基礎；目標已存在時略過，不覆寫
#
# 版本以預存文獻治理段落的 **Version** ( 或繁體中文寫法 **版本** ) 為準；未記載時為「未記載」。
# 結束代碼 : 0 成功；1 執行失敗；2 參數錯誤或識別不存在
# 本腳本不讀取標準輸入、不互動詢問；除 copy 寫入專案記憶外，不修改任何檔案。

set -u

readonly USAGE='用法 : memory.sh list [constitution|guideline|convention|knowledge]
       memory.sh checkboxes <constitution|guideline|convention|knowledge>
       memory.sh resolve <識別>...
       memory.sh info <識別>
       memory.sh copy "<專案目錄>" <識別>... [--force]
       memory.sh seed "<專案目錄>" <識別> "<目標路徑>"
       識別 : <種類>/<代號>，例如 constitution/clean-code-and-readability'
readonly CODE_PATTERN='[a-z0-9]+(-[a-z0-9]+)*'
readonly REF_PATTERN="^(constitution|guideline|convention|knowledge)/$CODE_PATTERN\$"

fail() {
  printf 'memory: %s\n' "$1" >&2
  exit 1
}

usage_error() {
  printf 'memory: %s\n%s\n' "$1" "$USAGE" >&2
  exit 2
}

# 插件根目錄 : 本腳本位於 <插件>/shell/，須於切換目錄前解析
# Windows 的 Git Bash 以 pwd -W 取得 D:/... 形式，供其他工具讀取；其他平台使用 pwd
PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && { pwd -W 2>/dev/null || pwd; })" || fail "無法解析插件目錄。"
readonly PLUGIN_DIR
readonly MEMORY_DIR="$PLUGIN_DIR/memory"
readonly CATALOG="$MEMORY_DIR/catalog.md"

# ---------------------------------------------------------------------------
# 目錄
# ---------------------------------------------------------------------------

readonly NO_DOMAIN="—"
readonly UNCLASSIFIED="未分類"

refs=()
codes=()
kinds=()
domains=()
names=()
files=()
deps=()

trim() {
  local value="$1"
  # 僅去除前後的空白與 Tab；[:space:] 在部分環境會將 UTF-8 字元的位元組 0xA0 視為空白
  while :; do case "$value" in ' '*|$'\t'*) value="${value#?}" ;; *) break ;; esac; done
  while :; do case "$value" in *' '|*$'\t') value="${value%?}" ;; *) break ;; esac; done
  value="${value//\`/}"
  printf '%s' "$value"
}

# 以識別取得索引；不存在時回傳 1
index_of() {
  local i
  for i in "${!refs[@]}"; do
    if [ "${refs[$i]}" = "$1" ]; then
      printf '%s' "$i"
      return 0
    fi
  done
  return 1
}

load_catalog() {
  local line code kind domain name file dep ref item list
  [ -f "$CATALOG" ] || fail "預存目錄不存在：$CATALOG"
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    case "$line" in
      '| `'*) ;;
      *) continue ;;
    esac
    # 欄位 : 代號、種類、領域、名稱、檔案、依賴、說明
    IFS='|' read -r _ code kind domain name file dep _ <<< "$line"
    code="$(trim "$code")"
    kind="$(trim "$kind")"
    domain="$(trim "$domain")"
    name="$(trim "$name")"
    file="$(trim "$file")"
    dep="$(trim "$dep")"
    [[ "$code" =~ ^$CODE_PATTERN$ ]] || fail "預存目錄的代號格式錯誤：$code"
    case "$kind" in
      constitution|guideline|convention|knowledge) ;;
      *) fail "預存目錄的種類錯誤：$code 為 $kind" ;;
    esac
    ref="$kind/$code"
    [ -n "$domain" ] || fail "預存目錄的領域為空：$ref ( 未標示領域時為 $NO_DOMAIN )"
    [ "$domain" = "$UNCLASSIFIED" ] && fail "預存目錄的領域不可為「$UNCLASSIFIED」：$ref ( 未標示領域時為 $NO_DOMAIN )"
    [ "$file" = "$ref.md" ] || fail "預存目錄的檔案與種類、代號不一致：$ref 為 $file"
    index_of "$ref" > /dev/null && fail "預存目錄的識別重複：$ref"
    list=""
    if [ "$dep" != "—" ]; then
      for item in ${dep//,/ }; do
        [[ "$item" =~ $REF_PATTERN ]] || fail "預存目錄的依賴不是識別格式：$ref 依賴 $item"
        list="${list:+$list }$item"
      done
    fi
    refs+=("$ref")
    codes+=("$code")
    kinds+=("$kind")
    domains+=("$domain")
    names+=("$name")
    files+=("$file")
    deps+=("$list")
  done < "$CATALOG"
}

require_index() {
  [[ "$1" =~ $REF_PATTERN ]] || usage_error "識別格式錯誤：$1"
  index_of "$1" || {
    printf 'memory: 預存不存在：%s\n' "$1" >&2
    exit 2
  }
}

version_of() {
  local path="$MEMORY_DIR/$1" version
  [ -f "$path" ] || fail "預存文獻不存在：$path"
  version="$(LC_ALL=C grep -m 1 -E '\*\*(Version|版本)\*\*:' "$path" | tr -d '\r' \
    | LC_ALL=C sed -E 's/.*\*\*(Version|版本)\*\*:[[:space:]]*([^[:space:]|]*).*/\2/')"
  printf '%s' "${version:-未記載}"
}

# ---------------------------------------------------------------------------
# 依賴解析 : 深度優先，依賴在前；偵測循環依賴
# ---------------------------------------------------------------------------

resolved=()
visiting=" "

visit() {
  local ref="$1" index dep item
  for item in "${resolved[@]+"${resolved[@]}"}"; do
    [ "$item" = "$ref" ] && return 0
  done
  case "$visiting" in
    *" $ref "*) fail "預存目錄有循環依賴：$ref" ;;
  esac
  index="$(require_index "$ref")" || exit 2
  visiting="$visiting$ref "
  for dep in ${deps[$index]}; do
    visit "$dep"
  done
  visiting="${visiting/ $ref / }"
  resolved+=("$ref")
}

# ---------------------------------------------------------------------------
# 動作
# ---------------------------------------------------------------------------

do_list() {
  local filter="${1:-}" i
  for i in "${!refs[@]}"; do
    [ -n "$filter" ] && [ "${kinds[$i]}" != "$filter" ] && continue
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${refs[$i]}" "${kinds[$i]}" "${domains[$i]}" "${names[$i]}" "${files[$i]}" \
      "${deps[$i]:-—}" "$(version_of "${files[$i]}")"
  done
}

do_checkboxes() {
  local kind="$1" i domain item seen grouped=0 order=()
  # 該種類標示的領域，依目錄中首次出現的順序
  for i in "${!refs[@]}"; do
    [ "${kinds[$i]}" = "$kind" ] || continue
    domain="${domains[$i]}"
    [ "$domain" = "$NO_DOMAIN" ] && continue
    grouped=1
    seen=0
    for item in "${order[@]+"${order[@]}"}"; do
      [ "$item" = "$domain" ] && { seen=1; break; }
    done
    [ "$seen" -eq 1 ] || order+=("$domain")
  done

  if [ "$grouped" -eq 0 ]; then
    for i in "${!refs[@]}"; do
      [ "${kinds[$i]}" = "$kind" ] || continue
      printf '  - [ ] %s ( %s )\n' "${names[$i]}" "${codes[$i]}"
    done
    return 0
  fi

  # 未標示領域者列於最後的「未分類」之下
  for domain in "${order[@]}" "$NO_DOMAIN"; do
    seen=0
    for i in "${!refs[@]}"; do
      [ "${kinds[$i]}" = "$kind" ] && [ "${domains[$i]}" = "$domain" ] || continue
      if [ "$seen" -eq 0 ]; then
        if [ "$domain" = "$NO_DOMAIN" ]; then
          printf '  - %s\n' "$UNCLASSIFIED"
        else
          printf '  - %s\n' "$domain"
        fi
        seen=1
      fi
      printf '    - [ ] %s ( %s )\n' "${names[$i]}" "${codes[$i]}"
    done
  done
}

do_resolve() {
  local ref index
  for ref in "$@"; do
    visit "$ref"
  done
  for ref in "${resolved[@]}"; do
    index="$(index_of "$ref")"
    printf '%s\t%s\t%s\t%s\t%s\n' "$ref" "${kinds[$index]}" "${names[$index]}" \
      ".claude/memory/${files[$index]}" "$(version_of "${files[$index]}")"
  done
}

do_info() {
  local index
  index="$(require_index "$1")" || exit 2
  printf '識別: %s\n代號: %s\n種類: %s\n領域: %s\n名稱: %s\n版本: %s\n檔案: %s\n來源: %s\n目標: %s\n依賴: %s\n' \
    "${refs[$index]}" "${codes[$index]}" "${kinds[$index]}" "${domains[$index]}" "${names[$index]}" "$(version_of "${files[$index]}")" \
    "${files[$index]}" "$MEMORY_DIR/${files[$index]}" ".claude/memory/${files[$index]}" "${deps[$index]:-—}"
}

do_copy() {
  local project_dir="${1//\\//}" force=0 ref index source target verb list=()
  shift
  for ref in "$@"; do
    case "$ref" in
      --force) force=1 ;;
      *) list+=("$ref") ;;
    esac
  done
  [ ${#list[@]} -gt 0 ] || usage_error "未指定預存識別。"
  [ -d "$project_dir" ] || fail "專案目錄不存在：$project_dir"

  # 先確認所有識別與來源存在，避免只複製部分預存
  for ref in "${list[@]}"; do
    index="$(require_index "$ref")" || exit 2
    [ -f "$MEMORY_DIR/${files[$index]}" ] || fail "預存文獻不存在：$MEMORY_DIR/${files[$index]}"
  done

  cd "$project_dir" || fail "無法進入專案目錄：$project_dir"
  for ref in "${list[@]}"; do
    index="$(index_of "$ref")"
    source="$MEMORY_DIR/${files[$index]}"
    target=".claude/memory/${files[$index]}"
    verb="created"
    if [ -e "$target" ]; then
      if [ "$force" -ne 1 ]; then
        printf 'skipped: %s\n' "$target"
        continue
      fi
      verb="overwritten"
    fi
    mkdir -p "$(dirname "$target")" || fail "無法建立目錄：$(dirname "$target")"
    cp "$source" "$target" || fail "無法複製預存：$source"
    printf '%s: %s ( 預存 %s v%s )\n' "$verb" "$target" "$ref" "$(version_of "${files[$index]}")"
  done
}

do_seed() {
  local project_dir="${1//\\//}" ref="$2" target="${3//\\//}" index source
  index="$(require_index "$ref")" || exit 2
  source="$MEMORY_DIR/${files[$index]}"
  [ -f "$source" ] || fail "預存文獻不存在：$source"
  [ -d "$project_dir" ] || fail "專案目錄不存在：$project_dir"
  cd "$project_dir" || fail "無法進入專案目錄：$project_dir"
  target="${target#./}"
  if [ -e "$target" ]; then
    printf 'skipped: %s\n' "$target"
    return 0
  fi
  mkdir -p "$(dirname "$target")" || fail "無法建立目錄：$(dirname "$target")"
  cp "$source" "$target" || fail "無法複製預存：$source"
  printf 'seeded: %s ( 預存 %s v%s )\n' "$target" "$ref" "$(version_of "${files[$index]}")"
}

# ---------------------------------------------------------------------------
# 執行
# ---------------------------------------------------------------------------

[ $# -ge 1 ] || usage_error "參數不足。"
action="$1"
shift

case "$action" in
  list)
    [ $# -le 1 ] || usage_error "參數數量錯誤。"
    case "${1:-}" in ''|constitution|guideline|convention|knowledge) ;; *) usage_error "不支援的種類：$1" ;; esac
    ;;
  checkboxes)
    [ $# -eq 1 ] || usage_error "參數數量錯誤。"
    case "$1" in constitution|guideline|convention|knowledge) ;; *) usage_error "不支援的種類：$1" ;; esac
    ;;
  resolve) [ $# -ge 1 ] || usage_error "未指定預存識別。" ;;
  info) [ $# -eq 1 ] || usage_error "參數數量錯誤。" ;;
  copy) [ $# -ge 2 ] || usage_error "參數不足。" ;;
  seed) [ $# -eq 3 ] || usage_error "參數數量錯誤。" ;;
  *) usage_error "不支援的動作：$action ( 可用：list、checkboxes、resolve、info、copy、seed )" ;;
esac

load_catalog
"do_${action}" "$@"
