#!/usr/bin/env bash
# workkit-init-project 建置腳本
#
# 用法 : init-project.sh <項目代號> <check|apply> "<專案目錄>" [--force] [--name "<值>"] [--summary "<值>"]
#
#   check     : 不修改任何檔案，列印 exists、partial 或 missing 其中之一
#   apply     : 建立缺少的內容；partial 時僅補齊缺少的部分；逐行列印建立、補齊或略過的路徑
#   --force   : 覆寫既有檔案
#   --name    : 專案名稱 ( readme )，預設為專案目錄名稱
#   --summary : 專案簡介 ( readme )，預設為待辦標記
#
# 結束代碼 : 0 成功；1 執行失敗；2 參數錯誤
# 本腳本不讀取標準輸入、不互動詢問，所需資訊一律以參數傳入。

set -u

readonly ITEMS="gitattributes gitignore cache readme memory definition agents claude"
readonly MEMORY_DIRS="infrastructure constitution guideline convention"
readonly SUMMARY_TODO="TODO(PROJECT_SUMMARY): 專案簡介待補充。"
readonly USAGE='用法 : init-project.sh <項目代號> <check|apply> "<專案目錄>" [--force] [--name "<值>"] [--summary "<值>"]'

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
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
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
readonly DEFINITION_FILES="architecture.md constitution.md guideline.md convention.md checks.md"

check_definition() {
  local file found=0 total=0
  for file in $DEFINITION_FILES; do
    total=$((total + 1))
    [ -e "$DEFINITION_DIR/$file" ] && found=$((found + 1))
  done
  if [ "$found" -eq "$total" ]; then
    echo exists
  elif [ "$found" -gt 0 ]; then
    echo partial
  else
    echo missing
  fi
}

# 範本內容 : 說明以 HTML 註解撰寫且不含待辦標記語法，待填寫處以待辦標記表示
definition_content() {
  case "$1" in
    architecture.md) printf '%s' '<!-- 架構定義 : workkit-generate-architecture 未於對話中取得專案類型、架構描述或描述文件時，讀取本文件 -->
<!-- 勾選專案類型 ( 將 [ ] 改為 [x] ) 並填寫架構描述；架構描述可刪除待辦標記後留空，改由技能詢問或評估 -->
<!-- 本文件不得殘留待辦標記，否則技能停止 -->

+ 專案類型 : ( 勾選一項 )
  - [ ] 前端
  - [ ] 後端
  - [ ] 應用程式
  - [ ] 函式庫
  - [ ] 網路應用程式
  - [ ] 多專案方案
+ 子專案類型 : ( 專案類型為多專案方案時勾選一項 )
  - [ ] 前端
  - [ ] 後端
  - [ ] 應用程式
  - [ ] 函式庫
+ 函式庫方向 : ( 專案類型或子專案類型為函式庫時勾選一項 )
  - [ ] 前端
  - [ ] 後端
  - [ ] 應用程式
+ 架構描述 : TODO(ARCHITECTURE_DESC): 程式語言與版本、框架、目錄配置等描述' ;;
    constitution.md) printf '%s' '<!-- 憲章定義 : wf-constitution 未於對話中指定來源文件時，讀取本文件 -->
<!-- 每個一級標題為一份憲章，複製範例章節以新增憲章；本文件不得殘留待辦標記，否則工作流停止 -->

# TODO(CONSTITUTION_NAME): 憲章名稱

## 宣告

+ 輸出文件 : `.claude/memory/constitution/TODO(CONSTITUTION_FILE): 檔名.md`

## 原則

+ 核心原則 : TODO(CONSTITUTION_PRINCIPLE): 依據哪些原則展開為子章節，並詳細詮釋各條目內容' ;;
    guideline.md) printf '%s' '<!-- 指南定義 : wf-guideline 未於對話中指定來源文件時，讀取本文件 -->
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
+ 基於 **{{PROGRAM_LANGUAGE}} 程式語言** 增加條目內容的細節，使其符合程式語言的撰寫風格。' ;;
    convention.md) printf '%s' '<!-- 規約定義 : wf-convention 未於對話中指定來源文件時，讀取本文件 -->
<!-- 每個一級標題為一份規約，複製範例章節以新增規約；詮釋規約中指名的名稱須與參考文件段落一致 -->
<!-- 本文件不得殘留待辦標記，否則工作流停止 -->

# TODO(CONVENTION_NAME): 規約名稱

## 宣告

+ 輸出文件 : `.claude/memory/convention/TODO(CONVENTION_FILE): 檔名.md`

## 參考文件

+ TODO(GUIDELINE_NAME): 指南名稱 : `.claude/memory/guideline/TODO(GUIDELINE_FILE): 檔名.md`
  - 若參考的指南檔案不存在 -> 停止進程 -> 列印 `⛔ 參考的指南尚未建立。`

## 詮釋規約

+ 以 **TODO(GUIDELINE_NAME): 指南名稱** 為範本撰寫基礎，逐項將指南條目詮釋為具體的實行範本。' ;;
    checks.md) printf '%s' '<!-- 檢查定義 : workkit-generate-checks 未於對話中指定規約文件時，讀取本文件 -->
<!-- 每個一級標題為一份規約的檢查；多個章節時，技能詢問採用哪一個 -->
<!-- 檢查範圍、輸出目錄可留空 : 檢查範圍依架構記憶推導，輸出目錄為 .claude/checks/ 下的規約檔名目錄 -->
<!-- 本文件不得殘留待辦標記，否則技能停止 -->

# TODO(CONVENTION_NAME): 規約名稱

+ 規約文件 : `.claude/memory/convention/TODO(CONVENTION_FILE): 檔名.md`
+ 檢查範圍 :
+ 輸出目錄 :' ;;
  esac
}

# 目錄不存在時建立；逐一建立缺少的範本，既有範本僅於 --force 覆寫
apply_definition() {
  local file
  if [ ! -d "$DEFINITION_DIR" ]; then
    mkdir -p "$DEFINITION_DIR" || fail "無法建立目錄：$DEFINITION_DIR"
    printf 'created: %s/\n' "$DEFINITION_DIR"
  fi
  for file in $DEFINITION_FILES; do
    write_file "$DEFINITION_DIR/$file" "$(definition_content "$file")"
  done
}

# ---------------------------------------------------------------------------
# agents : 代理人說明
# ---------------------------------------------------------------------------

check_agents() { file_status AGENTS.md; }

apply_agents() {
  write_file AGENTS.md "# AGENTS.md

## 專案簡介

${SUMMARY_TODO}

## 專案架構

+ 架構記憶 : TODO(ARCHITECTURE): 尚未生成架構記憶，預設位置為 \`.claude/memory/infrastructure/architecture.md\`。

## 記憶

+ 記憶位置 : \`.claude/memory/\`
  - 基礎 ( infrastructure ) : 專案架構與執行環境
  - 憲章 ( constitution ) : 核心知識原則
  - 指南 ( guideline ) : 基於憲章的特定操作與撰寫指南
  - 規約 ( convention ) : 基於指南的特定執行規範
  - 定義 ( definition ) : 生成上述記憶所需的描述，供代理工程技能讀取，不屬於記憶內容
+ 覆寫順序 : 專案記憶 \`.claude/memory/\` 優先於插件內的基準記憶；專案未提供的記憶，使用插件基準。"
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
