#!/usr/bin/env bash
# workkit-init-project 建置腳本
#
# 用法 : init-project.sh <項目代號> <check|apply> "<專案目錄>" [--force] [--name "<值>"] [--summary "<值>"]
#
#   check     : 不修改任何檔案，列印 exists、partial 或 missing 其中之一
#   apply     : 建立缺少的內容；partial 時僅補齊缺少的部分；逐行列印建立、補齊或略過的路徑
#   --force   : 覆寫既有檔案
#   --name    : 專案名稱 ( readme )，預設為專案目錄名稱
#   --summary : 專案簡介 ( readme、agents )，預設為待辦標記
#
# definition 的範本來源為插件內各技能目錄的 definition.md，複製時更名為正式名稱
#
# 結束代碼 : 0 成功；1 執行失敗；2 參數錯誤
# 本腳本不讀取標準輸入、不互動詢問，所需資訊一律以參數傳入。

set -u

readonly ITEMS="gitattributes gitignore cache readme memory definition agents claude"
readonly MEMORY_DIRS="infrastructure knowledge constitution guideline convention"
readonly SUMMARY_TODO="TODO(PROJECT_SUMMARY): 專案簡介待補充。"
readonly USAGE='用法 : init-project.sh <項目代號> <check|apply> "<專案目錄>" [--force] [--name "<值>"] [--summary "<值>"]'

# 插件根目錄 : 本腳本位於 <插件>/shell/，須於切換至專案目錄前解析
PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || {
  printf 'init-project: 無法解析插件目錄。\n' >&2
  exit 1
}
readonly PLUGIN_DIR

fail() {
  printf 'init-project: %s\n' "$1" >&2
  exit 1
}

usage_error() {
  printf 'init-project: %s\n%s\n' "$1" "$USAGE" >&2
  exit 2
}

# ---------------------------------------------------------------------------
# 參數
# ---------------------------------------------------------------------------

[ $# -ge 3 ] || usage_error "參數不足。"
item="$1"
action="$2"
project_dir="${3//\\//}"
shift 3

force=0
name=""
summary=""
while [ $# -gt 0 ]; do
  case "$1" in
    --force) force=1; shift ;;
    --name) [ $# -ge 2 ] || usage_error "--name 未提供值。"; name="$2"; shift 2 ;;
    --summary) [ $# -ge 2 ] || usage_error "--summary 未提供值。"; summary="$2"; shift 2 ;;
    *) usage_error "不支援的選項：$1" ;;
  esac
done

case " $ITEMS " in
  *" $item "*) ;;
  *) usage_error "不支援的項目代號：$item ( 可用：$ITEMS )" ;;
esac
case "$action" in
  check|apply) ;;
  *) usage_error "不支援的動作：$action ( 可用：check、apply )" ;;
esac
[ -d "$project_dir" ] || fail "專案目錄不存在：$project_dir"
cd "$project_dir" || fail "無法進入專案目錄：$project_dir"

# ---------------------------------------------------------------------------
# 共用函式
# ---------------------------------------------------------------------------

# 檔案存在 → exists；否則 missing
file_status() {
  if [ -e "$1" ]; then echo exists; else echo missing; fi
}

# 寫入檔案：不存在時建立；已存在時僅於 --force 覆寫，否則略過
write_file() {
  local path="$1" content="$2" verb="created"
  if [ -e "$path" ]; then
    if [ "$force" -ne 1 ]; then
      printf 'skipped: %s\n' "$path"
      return 0
    fi
    verb="overwritten"
  fi
  printf '%s\n' "$content" > "$path" || fail "無法寫入檔案：$path"
  printf '%s: %s\n' "$verb" "$path"
}

# 檔案中任一行 ( 去除前後空白與 CR ) 等於任一候選字串 → 0；否則 1
has_line() {
  local file="$1" line candidate
  shift
  [ -f "$file" ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    # 僅去除前後的空白與 Tab；[:space:] 在部分環境會將 UTF-8 字元的位元組 0xA0 視為空白
    while :; do case "$line" in ' '*|$'\t'*) line="${line#?}" ;; *) break ;; esac; done
    while :; do case "$line" in *' '|*$'\t') line="${line%?}" ;; *) break ;; esac; done
    for candidate in "$@"; do
      [ "$line" = "$candidate" ] && return 0
    done
  done < "$file"
  return 1
}

# 檔案非空且結尾不是換行 → 補上換行，避免附加內容接在最後一行
ensure_trailing_newline() {
  if [ -s "$1" ] && [ -n "$(tail -c 1 "$1")" ]; then
    printf '\n' >> "$1" || fail "無法寫入檔案：$1"
  fi
}

# ---------------------------------------------------------------------------
# gitattributes : Git 屬性
# ---------------------------------------------------------------------------

check_gitattributes() { file_status .gitattributes; }

apply_gitattributes() {
  write_file .gitattributes '# Auto detect text files and perform LF normalization
*       text=auto eol=lf
*.bat   text eol=crlf
*.sh    text eol=lf'
}

# ---------------------------------------------------------------------------
# gitignore : Git 忽略規則
# ---------------------------------------------------------------------------

check_gitignore() { file_status .gitignore; }

apply_gitignore() {
  write_file .gitignore '# OS-specific files
.DS_Store
.DS_Store?
._*
.Spotlight-V100
.Trashes
ehthumbs.db
Thumbs.db

# User-specific configurations
.idea/
*.iml'
}

# ---------------------------------------------------------------------------
# cache : 快取目錄忽略
# ---------------------------------------------------------------------------

readonly CACHE_RULES="cache/ .claude/cache/"

# 規則以 / 開頭或不以 / 結尾的寫法視為相同規則
cache_rule_present() {
  local base="${1%/}"
  has_line .gitignore "$base" "$base/" "/$base" "/$base/"
}

check_cache() {
  local rule found=0 total=0
  for rule in $CACHE_RULES; do
    total=$((total + 1))
    cache_rule_present "$rule" && found=$((found + 1))
  done
  if [ "$found" -eq "$total" ]; then
    echo exists
  elif [ "$found" -gt 0 ]; then
    echo partial
  else
    echo missing
  fi
}

apply_cache() {
  local rule verb="appended" missing=""
  for rule in $CACHE_RULES; do
    cache_rule_present "$rule" || missing="$missing $rule"
  done
  if [ -z "$missing" ]; then
    printf 'skipped: .gitignore\n'
    return 0
  fi
  [ -e .gitignore ] || verb="created"
  ensure_trailing_newline .gitignore
  {
    [ -s .gitignore ] && printf '\n'
    printf '# Cache folder\n'
    for rule in $missing; do printf '%s\n' "$rule"; done
  } >> .gitignore || fail "無法寫入檔案：.gitignore"
  for rule in $missing; do
    printf '%s: .gitignore ( %s )\n' "$verb" "$rule"
  done
}

# ---------------------------------------------------------------------------
# readme : 專案說明
# ---------------------------------------------------------------------------

check_readme() { file_status README.md; }

apply_readme() {
  local project_name="${name:-$(basename "$(pwd)")}"
  local project_summary="${summary:-$SUMMARY_TODO}"
  write_file README.md "# ${project_name}

${project_summary}"
}

# ---------------------------------------------------------------------------
# memory : 專案記憶目錄
# ---------------------------------------------------------------------------

check_memory() {
  local dir
  [ -d .claude/memory ] || { echo missing; return 0; }
  for dir in $MEMORY_DIRS; do
    [ -d ".claude/memory/$dir" ] || { echo partial; return 0; }
  done
  echo exists
}

# 子目錄不存在時建立；空目錄放置 .gitkeep，使其可被版本控制追蹤
apply_memory() {
  local dir path
  for dir in $MEMORY_DIRS; do
    path=".claude/memory/$dir"
    if [ -d "$path" ]; then
      printf 'skipped: %s/\n' "$path"
    else
      mkdir -p "$path" || fail "無法建立目錄：$path"
      printf 'created: %s/\n' "$path"
    fi
    if [ -z "$(ls -A "$path")" ]; then
      : > "$path/.gitkeep" || fail "無法寫入檔案：$path/.gitkeep"
      printf 'created: %s/.gitkeep\n' "$path"
    fi
  done
}

# ---------------------------------------------------------------------------
# definition : 記憶定義範本
# ---------------------------------------------------------------------------

readonly DEFINITION_DIR=".claude/memory/definition"
# 正式名稱:技能目錄 ; 範本來源為插件內該技能目錄的 definition.md
readonly DEFINITION_MAP="architecture.md:workkit-generate-architecture constitution.md:wf-constitution knowledge.md:wf-knowledge guideline.md:wf-guideline convention.md:wf-convention checks.md:workkit-generate-checks"

check_definition() {
  local entry found=0 total=0
  for entry in $DEFINITION_MAP; do
    total=$((total + 1))
    [ -e "$DEFINITION_DIR/${entry%%:*}" ] && found=$((found + 1))
  done
  if [ "$found" -eq "$total" ]; then
    echo exists
  elif [ "$found" -gt 0 ]; then
    echo partial
  else
    echo missing
  fi
}

# 自各技能目錄複製 definition.md 並更名為正式名稱；既有範本僅於 --force 覆寫
apply_definition() {
  local entry name skill source path verb list

  # 先確認所有範本來源存在，避免只建立部分範本
  for entry in $DEFINITION_MAP; do
    source="$PLUGIN_DIR/skills/${entry#*:}/definition.md"
    [ -f "$source" ] || fail "找不到範本來源：$source"
  done

  if [ ! -d "$DEFINITION_DIR" ]; then
    mkdir -p "$DEFINITION_DIR" || fail "無法建立目錄：$DEFINITION_DIR"
    printf 'created: %s/\n' "$DEFINITION_DIR"
  fi

  for entry in $DEFINITION_MAP; do
    name="${entry%%:*}"
    skill="${entry#*:}"
    source="$PLUGIN_DIR/skills/$skill/definition.md"
    path="$DEFINITION_DIR/$name"
    verb="created"
    if [ -e "$path" ]; then
      if [ "$force" -ne 1 ]; then
        printf 'skipped: %s\n' "$path"
        continue
      fi
      verb="overwritten"
    fi
    case "$name" in
      constitution.md|knowledge.md|guideline.md|convention.md)
        # 以插件預存目錄產生勾選清單，取代範本中的「<!-- 預存清單 -->」標記行
        list="$(bash "$PLUGIN_DIR/shell/memory.sh" checkboxes "${name%.md}")" || fail "無法讀取預存目錄。"
        awk -v list="$list" '{ sub(/\r$/, "") } $0 == "<!-- 預存清單 -->" { if (list != "") print list; next } { print }' \
          "$source" > "$path" || fail "無法複製範本：$source"
        ;;
      *)
        cp "$source" "$path" || fail "無法複製範本：$source"
        ;;
    esac
    printf '%s: %s ( 來源 : skills/%s/definition.md )\n' "$verb" "$path" "$skill"
  done
}

# ---------------------------------------------------------------------------
# agents : 代理人說明
# ---------------------------------------------------------------------------

check_agents() { file_status AGENTS.md; }

apply_agents() {
  local project_summary="${summary:-$SUMMARY_TODO}"
  write_file AGENTS.md "# AGENTS.md

## 專案簡介

${project_summary}

## 專案架構

+ 架構記憶 : TODO(ARCHITECTURE): 尚未生成架構記憶，預設位置為 \`.claude/memory/infrastructure/architecture.md\`。

## 記憶

+ 記憶位置 : \`.claude/memory/\`
  - 基礎 ( infrastructure ) : 專案架構與執行環境
  - 知識 ( knowledge ) : 提供指南條目與規約定義的原理、機制、名詞或度量，不含規範
  - 憲章 ( constitution ) : 核心原則
  - 指南 ( guideline ) : 基於憲章與知識的特定操作與撰寫指南
  - 規約 ( convention ) : 基於指南的特定執行規範
  - 定義 ( definition ) : 生成上述記憶所需的描述，供代理工程技能讀取，不屬於記憶內容
+ 覆寫順序 : 專案記憶 \`.claude/memory/\` 優先於插件內的基準記憶；代理工程插件的預存憲章、知識、指南與規約須複製至專案才會使用，專案缺少記憶時不會自動讀取。"
}

# ---------------------------------------------------------------------------
# claude : Claude 入口
# ---------------------------------------------------------------------------

claude_has_import() {
  grep -qE '(^|[[:space:]])@AGENTS\.md([[:space:]]|$)' CLAUDE.md
}

check_claude() {
  [ -e CLAUDE.md ] || { echo missing; return 0; }
  if claude_has_import; then echo exists; else echo partial; fi
}

apply_claude() {
  if [ ! -e CLAUDE.md ] || [ "$force" -eq 1 ]; then
    write_file CLAUDE.md "@AGENTS.md"
    return 0
  fi
  if claude_has_import; then
    printf 'skipped: CLAUDE.md\n'
    return 0
  fi
  ensure_trailing_newline CLAUDE.md
  printf '\n@AGENTS.md\n' >> CLAUDE.md || fail "無法寫入檔案：CLAUDE.md"
  printf 'appended: CLAUDE.md ( @AGENTS.md )\n'
}

# ---------------------------------------------------------------------------
# 執行
# ---------------------------------------------------------------------------

"${action}_${item}"
