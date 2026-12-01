#!/usr/bin/env bash
# workkit-generate-architecture 專案結構腳本
#
# 用法 : architecture.sh <status|scan> "<專案目錄>"
#        architecture.sh agents "<專案目錄>" "<架構記憶路徑>"
#
#   status : 列印 empty 或 non-empty
#   scan   : 列印 [directories] 與 [manifests] 兩個區段
#     [directories] : 深度 3 層以內的目錄，每行一個相對路徑
#     [manifests]   : 可判斷語言、框架、容器、持續整合與專案庫命令介面的設定檔，每行一個相對路徑
#   agents : 於 AGENTS.md 的「## 專案架構」章節寫入「+ 架構記憶 : `<架構記憶路徑>`」
#     + AGENTS.md 不存在 → 略過，不建立
#     + 已有「+ 架構記憶 :」行或專案初始化的舊版說明行 → 取代該行
#     + 有「## 專案架構」章節但無上述行 → 於章節標題後加入
#     + 無「## 專案架構」章節 → 於檔尾附加章節
#     + 僅修改上述一行或附加的章節，不改動 AGENTS.md 的其他內容
#
# 判定與掃描排除 :
#   + .git/、.claude/
#   + 被 .gitignore 忽略的檔案 ( 以 git 判定；專案不在 git 版本庫內時，以暫存的空版本庫套用專案的 .gitignore )
#   + 專案初始化建立的根目錄檔案 : .gitattributes、.gitignore、README.md、AGENTS.md、CLAUDE.md
#   + scan 另排除 node_modules/，避免未忽略的相依套件淹沒輸出
#
# 結束代碼 : 0 成功；1 執行失敗；2 參數錯誤
# 本腳本不讀取標準輸入、不互動詢問；除 agents 更新 AGENTS.md 外，不修改專案內的任何檔案。

set -u

readonly MAX_DEPTH=3
readonly USAGE='用法 : architecture.sh <status|scan> "<專案目錄>"
       architecture.sh agents "<專案目錄>" "<架構記憶路徑>"'

fail() {
  printf 'architecture: %s\n' "$1" >&2
  exit 1
}

usage_error() {
  printf 'architecture: %s\n%s\n' "$1" "$USAGE" >&2
  exit 2
}

# ---------------------------------------------------------------------------
# 參數
# ---------------------------------------------------------------------------

[ $# -ge 2 ] || usage_error "參數數量錯誤。"
action="$1"
project_dir="${2//\\//}"
document_path=""

case "$action" in
  status|scan)
    [ $# -eq 2 ] || usage_error "參數數量錯誤。"
    ;;
  agents)
    [ $# -eq 3 ] || usage_error "參數數量錯誤。"
    document_path="${3//\\//}"
    [ -n "$document_path" ] || usage_error "架構記憶路徑不可為空。"
    ;;
  *) usage_error "不支援的動作：$action ( 可用：status、scan、agents )" ;;
esac
[ -d "$project_dir" ] || fail "專案目錄不存在：$project_dir"
cd "$project_dir" || fail "無法進入專案目錄：$project_dir"

temp_git_dir=""
agents_tmp=""
cleanup() {
  if [ -n "$temp_git_dir" ]; then rm -rf "$temp_git_dir"; fi
  if [ -n "$agents_tmp" ]; then rm -f "$agents_tmp"; fi
}
trap cleanup EXIT

# ---------------------------------------------------------------------------
# 檔案清單
# ---------------------------------------------------------------------------

# 專案不在 git 版本庫內時，建立暫存的空版本庫，僅用於套用專案的 .gitignore
if [ "$action" != agents ]; then
  command -v git >/dev/null 2>&1 || fail "找不到 git，無法判定被 .gitignore 忽略的檔案。"
  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    temp_git_dir="$(mktemp -d)" || fail "無法建立暫存目錄。"
    git init -q "$temp_git_dir" >/dev/null 2>&1 || fail "無法建立暫存版本庫。"
  fi
fi

# 列出專案內未被忽略的檔案 ( 相對路徑 )
list_files() {
  if [ -z "$temp_git_dir" ]; then
    git -c core.quotepath=off ls-files --cached --others --exclude-standard
  else
    git --git-dir="$temp_git_dir/.git" --work-tree=. -c core.quotepath=off \
      ls-files --others --exclude-standard
  fi
}

# 取得檔案清單；git 執行失敗時結束
collect_files() {
  local raw
  raw="$(list_files)" || fail "git ls-files 執行失敗，無法列出專案檔案。"
  printf '%s\n' "$raw" | filter_content
}

# 排除 .git/、.claude/、專案初始化建立的根目錄檔案，以及已不存在的檔案
filter_content() {
  local file
  while IFS= read -r file; do
    case "$file" in
      .git/*|.claude/*) continue ;;
      .gitattributes|.gitignore|README.md|AGENTS.md|CLAUDE.md) continue ;;
    esac
    [ -e "$file" ] || continue
    printf '%s\n' "$file"
  done
}

# 排除路徑中含 node_modules 的檔案
filter_dependencies() {
  grep -v -E '(^|/)node_modules/' || true
}

# ---------------------------------------------------------------------------
# 設定檔判定
# ---------------------------------------------------------------------------

is_manifest() {
  local path="$1" name="${1##*/}"
  case "$path" in
    .github/workflows/*.yml|.github/workflows/*.yaml) return 0 ;;
  esac
  case "$name" in
    # JavaScript / TypeScript
    package.json|tsconfig.json|deno.json) return 0 ;;
    vite.config.*|next.config.*|nuxt.config.*|svelte.config.*|angular.json) return 0 ;;
    # Python
    pyproject.toml|requirements.txt|setup.py|setup.cfg|Pipfile) return 0 ;;
    # Go / Rust / Dart / Swift / PHP / Ruby
    go.mod|Cargo.toml|pubspec.yaml|Package.swift|composer.json|Gemfile) return 0 ;;
    # .NET
    *.csproj|*.fsproj|*.vbproj|*.sln) return 0 ;;
    # Java / Kotlin
    pom.xml|build.gradle|build.gradle.kts|settings.gradle|settings.gradle.kts) return 0 ;;
    # C / C++
    CMakeLists.txt|Makefile) return 0 ;;
    # 容器
    Dockerfile|Dockerfile.*|*.dockerfile) return 0 ;;
    docker-compose.yml|docker-compose.yaml|compose.yml|compose.yaml) return 0 ;;
    # 持續整合
    .gitlab-ci.yml|Jenkinsfile|azure-pipelines.yml|.travis.yml|bitbucket-pipelines.yml) return 0 ;;
    # 專案庫命令介面 ( devops-cli-framework )
    do.bat|do.sh) return 0 ;;
  esac
  return 1
}

# ---------------------------------------------------------------------------
# 動作
# ---------------------------------------------------------------------------

do_status() {
  local files
  files="$(collect_files)" || exit 1
  if [ -n "$files" ]; then
    echo non-empty
  else
    echo empty
  fi
}

do_scan() {
  local files file
  files="$(collect_files)" || exit 1
  files="$(printf '%s\n' "$files" | filter_dependencies)"

  printf '[directories]\n'
  if [ -n "$files" ]; then
    printf '%s\n' "$files" | awk -F/ -v max="$MAX_DEPTH" '
      {
        depth = NF - 1
        if (depth > max) depth = max
        path = ""
        for (i = 1; i <= depth; i++) {
          path = path $i "/"
          print path
        }
      }' | LC_ALL=C sort -u
  fi

  printf '[manifests]\n'
  if [ -n "$files" ]; then
    printf '%s\n' "$files" | awk -F/ -v max="$MAX_DEPTH" 'NF - 1 <= max' | while IFS= read -r file; do
      is_manifest "$file" && printf '%s\n' "$file"
    done | LC_ALL=C sort -u
  fi
}

# ---------------------------------------------------------------------------
# AGENTS.md : 架構記憶位置
# ---------------------------------------------------------------------------

readonly AGENTS_KEY='+ 架構記憶 :'
readonly AGENTS_HEADING='## 專案架構'
# BINMODE=3 使 Windows 的 gawk 保留 CR，維持 AGENTS.md 原有的換行格式；其他平台忽略此變數
readonly AGENTS_LEGACY='+ 專案架構與執行環境記錄於 `.claude/memory/infrastructure/` 的架構記憶。'

do_agents() {
  local line="${AGENTS_KEY} \`${document_path}\`" mode nl=$'\n'

  if [ ! -f AGENTS.md ]; then
    printf 'skipped: AGENTS.md ( 不存在 )\n'
    return 0
  fi
  grep -q $'\r$' AGENTS.md && nl=$'\r\n'

  # 已是最新 → 略過
  if awk -v BINMODE=3 -v line="$line" '{ sub(/\r$/, "") } $0 == line { found = 1; exit } END { exit !found }' AGENTS.md; then
    printf 'skipped: AGENTS.md ( 已是最新 )\n'
    return 0
  fi

  # 決定處理方式 : replace 取代既有行；insert 於章節標題後加入；append 附加章節
  mode="$(awk -v BINMODE=3 -v key="$AGENTS_KEY" -v legacy="$AGENTS_LEGACY" -v heading="$AGENTS_HEADING" '
    { sub(/\r$/, "") }
    index($0, key) == 1 || $0 == legacy { found = "replace"; exit }
    $0 == heading { has_heading = 1 }
    END { if (found) print found; else if (has_heading) print "insert"; else print "append" }
  ' AGENTS.md)" || fail "無法讀取 AGENTS.md。"

  agents_tmp="AGENTS.md.tmp.$$"
  case "$mode" in
    replace)
      awk -v BINMODE=3 -v key="$AGENTS_KEY" -v legacy="$AGENTS_LEGACY" -v new="$line" '
        { raw = $0; cr = ""; if (sub(/\r$/, "", raw)) cr = "\r" }
        !done && (index(raw, key) == 1 || raw == legacy) { print new cr; done = 1; next }
        { print }
      ' AGENTS.md > "$agents_tmp" || fail "無法更新 AGENTS.md。"
      ;;
    insert)
      awk -v BINMODE=3 -v heading="$AGENTS_HEADING" -v new="$line" '
        { raw = $0; cr = ""; if (sub(/\r$/, "", raw)) cr = "\r" }
        pending { if (raw != "") print cr; pending = 0 }
        { print }
        !done && raw == heading { print cr; print new cr; done = 1; pending = 1 }
      ' AGENTS.md > "$agents_tmp" || fail "無法更新 AGENTS.md。"
      ;;
    append)
      cat AGENTS.md > "$agents_tmp" || fail "無法更新 AGENTS.md。"
      if [ -s "$agents_tmp" ] && [ -n "$(tail -c 1 "$agents_tmp")" ]; then
        printf '%s' "$nl" >> "$agents_tmp"
      fi
      printf '%s%s%s%s%s%s' "$nl" "$AGENTS_HEADING" "$nl" "$nl" "$line" "$nl" >> "$agents_tmp" \
        || fail "無法更新 AGENTS.md。"
      ;;
  esac

  cat "$agents_tmp" > AGENTS.md || fail "無法寫入 AGENTS.md。"
  rm -f "$agents_tmp"
  agents_tmp=""

  if [ "$mode" = append ]; then
    printf 'appended: AGENTS.md ( %s )\n' "$AGENTS_HEADING"
  else
    printf 'updated: AGENTS.md ( %s )\n' "$line"
  fi
}

# ---------------------------------------------------------------------------
# 執行
# ---------------------------------------------------------------------------

"do_${action}"
