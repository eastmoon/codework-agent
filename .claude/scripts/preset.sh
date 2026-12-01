#!/usr/bin/env bash
# 預存維護腳本 ( 本專案使用，不隨插件發佈 )
#
# 用法 : preset.sh validate [--hook] <檔案>...
#        preset.sh annotate <指南檔案> <憲章名稱>...
#        preset.sh hook
#
#   validate : 檢查預存文獻格式，每個問題輸出一行 `<檔案>: <問題>`
#     + 檔案位於 plugins/agentic-engineering/memory/constitution/ 或 guideline/，檔名為代號格式
#     + 含一級標題、含 **Version** 版本行
#     + 指南若有 `+ 依據 :` 行，所列名稱皆為某份預存憲章的一級標題；未依據預存憲章的指南可無此行
#     + 不含待辦標記 ( --hook 時略過，待辦標記須由人工補齊，不交由代理人自行填入 )
#   annotate : 於指南的一級標題後寫入或取代 `+ 依據 : <名稱>, <名稱>`
#   hook     : PostToolUse 掛勾入口；自標準輸入讀取工具呼叫 JSON，僅對預存文獻執行 validate --hook，
#              未通過時於標準錯誤列印問題並以結束代碼 2 結束，將問題回饋給代理人
#
# 結束代碼 : 0 通過；1 未通過或執行失敗；2 參數錯誤，或 hook 檢查未通過

set -u

readonly USAGE='用法 : preset.sh validate [--hook] <檔案>...
       preset.sh annotate <指南檔案> <憲章名稱>...
       preset.sh hook'
readonly MEMORY_REL="plugins/agentic-engineering/memory"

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
trim() {
  local value="$1"
  while :; do case "$value" in ' '*|$'\t'*) value="${value#?}" ;; *) break ;; esac; done
  while :; do case "$value" in *' '|*$'\t') value="${value%?}" ;; *) break ;; esac; done
  printf '%s' "$value"
}

# 轉為相對於專案根目錄的路徑；接受相對、POSIX 絕對與 Windows 絕對路徑
relative_path() {
  local path="${1//\\//}" root
  path="${path#./}"
  for root in "$ROOT" "$WIN_ROOT"; do
    [ -n "$root" ] || continue
    if [ "$(lower "${path:0:${#root}+1}")" = "$(lower "$root/")" ]; then
      path="${path:${#root}+1}"
      break
    fi
  done
  printf '%s' "$path"
}

heading_of() {
  local line
  line="$(grep -m 1 '^# ' "$1" 2>/dev/null)" || return 1
  line="${line%$'\r'}"
  printf '%s' "$(trim "${line#\# }")"
}

depends_line_of() {
  local line
  line="$(grep -m 1 '^+ 依據 :' "$1" 2>/dev/null)" || return 1
  printf '%s' "${line%$'\r'}"
}

constitution_exists() {
  local file heading
  for file in "$MEMORY_REL"/constitution/*.md; do
    [ -f "$file" ] || continue
    heading="$(heading_of "$file")" || continue
    [ "$heading" = "$1" ] && return 0
  done
  return 1
}

# ---------------------------------------------------------------------------
# validate
# ---------------------------------------------------------------------------

# 列印單一檔案的問題；hook 模式略過待辦標記
validate_file() {
  local file="$1" mode="$2" kind code name depends value
  local -a names

  case "$file" in
    "$MEMORY_REL"/constitution/*.md) kind=constitution ;;
    "$MEMORY_REL"/guideline/*.md) kind=guideline ;;
    *) printf '%s: 不在預存目錄 %s/constitution/ 或 guideline/\n' "$file" "$MEMORY_REL"; return ;;
  esac
  code="${file##*/}"
  code="${code%.md}"
  [[ "$code" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || printf '%s: 檔名不是代號格式 ( 小寫英數與 - )\n' "$file"
  if [ ! -f "$file" ]; then
    printf '%s: 檔案不存在\n' "$file"
    return
  fi

  heading_of "$file" >/dev/null || printf '%s: 缺少一級標題\n' "$file"
  grep -q '\*\*Version\*\*:[[:space:]]*[0-9]' "$file" || printf '%s: 缺少 **Version** 版本行\n' "$file"

  if [ "$kind" = guideline ]; then
    if depends="$(depends_line_of "$file")"; then
      value="${depends#+ 依據 :}"
      IFS=',' read -ra names <<< "$value"
      for name in "${names[@]}"; do
        name="$(trim "$name")"
        [ -n "$name" ] || continue
        constitution_exists "$name" || printf '%s: 依據的憲章不存在於預存：%s\n' "$file" "$name"
      done
    fi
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
  local file name line tmp joined=""
  file="$(relative_path "$1")"
  shift
  case "$file" in
    "$MEMORY_REL"/guideline/*.md) ;;
    *) fail "僅能標註預存指南：$file" ;;
  esac
  [ -f "$file" ] || fail "檔案不存在：$file"
  heading_of "$file" >/dev/null || fail "缺少一級標題：$file"
  for name in "$@"; do
    name="$(trim "$name")"
    constitution_exists "$name" || fail "依據的憲章不存在於預存：$name"
    joined="${joined:+$joined, }$name"
  done
  line="+ 依據 : $joined"

  tmp="$file.tmp.$$"
  if depends_line_of "$file" >/dev/null; then
    awk -v BINMODE=3 -v new="$line" '
      { raw = $0; cr = ""; if (sub(/\r$/, "", raw)) cr = "\r" }
      !done && index(raw, "+ 依據 :") == 1 { print new cr; done = 1; next }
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
    "$MEMORY_REL"/constitution/*.md|"$MEMORY_REL"/guideline/*.md) ;;
    *) return 0 ;;
  esac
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
  validate) do_validate "$@" ;;
  annotate) do_annotate "$@" ;;
  hook) [ $# -eq 0 ] || usage_error "參數數量錯誤。"; do_hook ;;
  *) usage_error "不支援的動作：$action ( 可用：validate、annotate、hook )" ;;
esac
