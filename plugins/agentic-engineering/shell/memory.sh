#!/usr/bin/env bash
# 預存記憶腳本 : 讀取插件 memory/catalog.md，列出、解析依賴與複製預存憲章、指南及知識
#
# 用法 : memory.sh list [constitution|guideline|knowledge]
#        memory.sh checkboxes <constitution|guideline|knowledge>
#        memory.sh resolve <代號>...
#        memory.sh info <代號>
#        memory.sh copy "<專案目錄>" <代號>... [--force]
#        memory.sh seed "<專案目錄>" <代號> "<目標路徑>"
#
#   list       : 每行一筆，以 Tab 分隔 : 代號、種類、名稱、檔案、依賴、版本
#   checkboxes : 每行一筆勾選項目 `  - [ ] <名稱> ( <代號> )`，供定義範本使用
#   resolve    : 列出代號與其依賴的完整集合，依賴在前；以 Tab 分隔 : 代號、種類、名稱、目標路徑、版本
#   info       : 列出單一預存的代號、種類、名稱、版本、來源、目標、依賴
#   copy       : 將指定代號 ( 不自動加入依賴 ) 複製至專案的 .claude/memory/<種類>/；既有檔案僅於 --force 覆寫
#   seed       : 將預存複製至指定的目標路徑作為改寫的基礎；目標已存在時略過，不覆寫
#
# 版本以預存文獻治理段落的 **Version** 為準；未記載時為「未記載」。
# 結束代碼 : 0 成功；1 執行失敗；2 參數錯誤或代號不存在
# 本腳本不讀取標準輸入、不互動詢問；除 copy 寫入專案記憶外，不修改任何檔案。

set -u

readonly USAGE='用法 : memory.sh list [constitution|guideline|knowledge]
       memory.sh checkboxes <constitution|guideline|knowledge>
       memory.sh resolve <代號>...
       memory.sh info <代號>
       memory.sh copy "<專案目錄>" <代號>... [--force]
       memory.sh seed "<專案目錄>" <代號> "<目標路徑>"'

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

codes=()
kinds=()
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

load_catalog() {
  local line code kind name file dep
  [ -f "$CATALOG" ] || fail "預存目錄不存在：$CATALOG"
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    case "$line" in
      '| `'*) ;;
      *) continue ;;
    esac
    IFS='|' read -r _ code kind name file dep _ <<< "$line"
    code="$(trim "$code")"
    kind="$(trim "$kind")"
    name="$(trim "$name")"
    file="$(trim "$file")"
    dep="$(trim "$dep")"
    [[ "$code" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || fail "預存目錄的代號格式錯誤：$code"
    case "$kind" in
      constitution|guideline|knowledge) ;;
      *) fail "預存目錄的種類錯誤：$code 為 $kind" ;;
    esac
    [ "$dep" = "—" ] && dep=""
    codes+=("$code")
    kinds+=("$kind")
    names+=("$name")
    files+=("$file")
    deps+=("${dep//,/ }")
  done < "$CATALOG"
}

# 以代號取得索引；不存在時回傳 1
index_of() {
  local i
  for i in "${!codes[@]}"; do
    if [ "${codes[$i]}" = "$1" ]; then
      printf '%s' "$i"
      return 0
    fi
  done
  return 1
}

require_index() {
  index_of "$1" || {
    printf 'memory: 預存代號不存在：%s\n' "$1" >&2
    exit 2
  }
}

version_of() {
  local path="$MEMORY_DIR/$1" version
  [ -f "$path" ] || fail "預存文獻不存在：$path"
  version="$(grep -m 1 '\*\*Version\*\*:' "$path" | sed 's/.*\*\*Version\*\*:[[:space:]]*\([^[:space:]|]*\).*/\1/')"
  printf '%s' "${version:-未記載}"
}

# ---------------------------------------------------------------------------
# 依賴解析 : 深度優先，依賴在前；偵測循環依賴
# ---------------------------------------------------------------------------

resolved=()
visiting=" "

visit() {
  local code="$1" index dep item
  for item in "${resolved[@]+"${resolved[@]}"}"; do
    [ "$item" = "$code" ] && return 0
  done
  case "$visiting" in
    *" $code "*) fail "預存目錄有循環依賴：$code" ;;
  esac
  index="$(require_index "$code")" || exit 2
  visiting="$visiting$code "
  for dep in ${deps[$index]}; do
    visit "$dep"
  done
  visiting="${visiting/ $code / }"
  resolved+=("$code")
}

# ---------------------------------------------------------------------------
# 動作
# ---------------------------------------------------------------------------

do_list() {
  local filter="${1:-}" i
  for i in "${!codes[@]}"; do
    [ -n "$filter" ] && [ "${kinds[$i]}" != "$filter" ] && continue
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "${codes[$i]}" "${kinds[$i]}" "${names[$i]}" "${files[$i]}" \
      "${deps[$i]:-—}" "$(version_of "${files[$i]}")"
  done
}

do_checkboxes() {
  local i
  for i in "${!codes[@]}"; do
    [ "${kinds[$i]}" = "$1" ] || continue
    printf '  - [ ] %s ( %s )\n' "${names[$i]}" "${codes[$i]}"
  done
}

do_resolve() {
  local code index
  for code in "$@"; do
    visit "$code"
  done
  for code in "${resolved[@]}"; do
    index="$(index_of "$code")"
    printf '%s\t%s\t%s\t%s\t%s\n' "$code" "${kinds[$index]}" "${names[$index]}" \
      ".claude/memory/${files[$index]}" "$(version_of "${files[$index]}")"
  done
}

do_info() {
  local index
  index="$(require_index "$1")" || exit 2
  printf '代號: %s\n種類: %s\n名稱: %s\n版本: %s\n檔案: %s\n來源: %s\n目標: %s\n依賴: %s\n' \
    "${codes[$index]}" "${kinds[$index]}" "${names[$index]}" "$(version_of "${files[$index]}")" \
    "${files[$index]}" "$MEMORY_DIR/${files[$index]}" ".claude/memory/${files[$index]}" "${deps[$index]:-—}"
}

do_copy() {
  local project_dir="${1//\\//}" force=0 code index source target verb list=()
  shift
  for code in "$@"; do
    case "$code" in
      --force) force=1 ;;
      *) list+=("$code") ;;
    esac
  done
  [ ${#list[@]} -gt 0 ] || usage_error "未指定預存代號。"
  [ -d "$project_dir" ] || fail "專案目錄不存在：$project_dir"

  # 先確認所有代號與來源存在，避免只複製部分預存
  for code in "${list[@]}"; do
    index="$(require_index "$code")" || exit 2
    [ -f "$MEMORY_DIR/${files[$index]}" ] || fail "預存文獻不存在：$MEMORY_DIR/${files[$index]}"
  done

  cd "$project_dir" || fail "無法進入專案目錄：$project_dir"
  for code in "${list[@]}"; do
    index="$(index_of "$code")"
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
    printf '%s: %s ( 預存 %s v%s )\n' "$verb" "$target" "$code" "$(version_of "${files[$index]}")"
  done
}

do_seed() {
  local project_dir="${1//\\//}" code="$2" target="${3//\\//}" index source
  index="$(require_index "$code")" || exit 2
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
  printf 'seeded: %s ( 預存 %s v%s )\n' "$target" "$code" "$(version_of "${files[$index]}")"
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
    case "${1:-}" in ''|constitution|guideline|knowledge) ;; *) usage_error "不支援的種類：$1" ;; esac
    ;;
  checkboxes)
    [ $# -eq 1 ] || usage_error "參數數量錯誤。"
    case "$1" in constitution|guideline|knowledge) ;; *) usage_error "不支援的種類：$1" ;; esac
    ;;
  resolve) [ $# -ge 1 ] || usage_error "未指定預存代號。" ;;
  info) [ $# -eq 1 ] || usage_error "參數數量錯誤。" ;;
  copy) [ $# -ge 2 ] || usage_error "參數不足。" ;;
  seed) [ $# -eq 3 ] || usage_error "參數數量錯誤。" ;;
  *) usage_error "不支援的動作：$action ( 可用：list、checkboxes、resolve、info、copy、seed )" ;;
esac

load_catalog
"do_${action}" "$@"
