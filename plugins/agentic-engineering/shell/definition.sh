#!/usr/bin/env bash
# 記憶定義狀態腳本 ( workkit-inspect-project 與讀取定義的技能使用 )
#
# 用法 : definition.sh status "<專案目錄>" [<定義名稱>...]
#
#   status : 列出記憶定義的填寫狀態；未指定定義名稱時列出全部
#     每個定義一行，以 Tab 分隔 : 定義名稱、狀態、行號
#     + missing  : 定義檔案 .claude/memory/definition/<定義名稱>.md 不存在
#     + todo     : 含 TODO( 待辦標記
#     + residual : 不含 TODO(，但有行與範本中含 TODO( 的行移除所有「TODO(<代號>): 」後的內容相同
#                  ( 只刪除待辦標記前綴、保留範本提示文字 )；比對前去除行尾空白與 CR
#     + filled   : 以上皆不符合
#     行號以 , 分隔；missing、filled 時為空；同時含待辦標記與殘留提示時狀態為 todo，並列出兩者的行號
#
# 定義名稱與範本 : 範本為插件內對應技能目錄的 definition.md，對照與 init-project.sh 的 DEFINITION_MAP 一致
#
# 結束代碼 : 0 成功；1 執行失敗；2 參數錯誤或定義名稱不存在
# 本腳本不讀取標準輸入、不互動詢問、不修改任何檔案。

set -u

readonly DEFINITION_DIR=".claude/memory/definition"
# 定義名稱:技能目錄 ; 須與 init-project.sh 的 DEFINITION_MAP 一致
readonly DEFINITION_MAP="architecture:workkit-generate-architecture constitution:wf-constitution knowledge:wf-knowledge guideline:wf-guideline convention:wf-convention checks:workkit-generate-checks"
readonly USAGE='用法 : definition.sh status "<專案目錄>" [<定義名稱>...]'

# 插件根目錄 : 本腳本位於 <插件>/shell/，須於切換至專案目錄前解析
PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || {
  printf 'definition: 無法解析插件目錄。\n' >&2
  exit 1
}
readonly PLUGIN_DIR

fail() {
  printf 'definition: %s\n' "$1" >&2
  exit 1
}

usage_error() {
  printf 'definition: %s\n%s\n' "$1" "$USAGE" >&2
  exit 2
}

# 定義名稱對應的技能目錄；不存在時回傳 1
skill_of() {
  local entry
  for entry in $DEFINITION_MAP; do
    if [ "${entry%%:*}" = "$1" ]; then
      printf '%s' "${entry#*:}"
      return 0
    fi
  done
  return 1
}

# 列印單一定義的狀態列
definition_status() {
  local name="$1" skill template path
  skill="$(skill_of "$name")"
  template="$PLUGIN_DIR/skills/$skill/definition.md"
  path="$DEFINITION_DIR/$name.md"
  [ -f "$template" ] || fail "找不到範本：$template"

  if [ ! -f "$path" ]; then
    printf '%s\tmissing\t\n' "$name"
    return 0
  fi

  # 以位元組比對，避免不同環境的語系設定影響 UTF-8 文字的比對結果
  LC_ALL=C awk -v name="$name" '
    function rtrim(s) { sub(/[ \t\r]+$/, "", s); return s }
    function join(list, n) { return (list == "" ? n : list "," n) }
    # 第一個檔案 : 範本；含 TODO( 的行移除所有「TODO(<代號>): 」後作為殘留提示的候選
    FILENAME == ARGV[1] {
      if (index($0, "TODO(") > 0) {
        line = $0
        gsub(/TODO\([^)]*\):[ ]?/, "", line)
        line = rtrim(line)
        if (line ~ /[^ \t]/) residual_candidate[line] = 1
      }
      next
    }
    # 第二個檔案 : 定義
    {
      if (index($0, "TODO(") > 0) {
        has_todo = 1
        all = join(all, FNR)
      } else if (rtrim($0) in residual_candidate) {
        residual = join(residual, FNR)
        all = join(all, FNR)
      }
    }
    END {
      if (has_todo) printf "%s\ttodo\t%s\n", name, all
      else if (residual != "") printf "%s\tresidual\t%s\n", name, residual
      else printf "%s\tfilled\t\n", name
    }
  ' "$template" "$path" || fail "無法讀取定義：$path"
}

# ---------------------------------------------------------------------------
# 參數
# ---------------------------------------------------------------------------

[ $# -ge 2 ] || usage_error "參數不足。"
action="$1"
project_dir="${2//\\//}"
shift 2

[ "$action" = "status" ] || usage_error "不支援的動作：$action ( 可用：status )"

all_names=""
for entry in $DEFINITION_MAP; do all_names="${all_names:+$all_names }${entry%%:*}"; done

names="$all_names"
if [ $# -gt 0 ]; then
  names=""
  for name in "$@"; do
    skill_of "$name" > /dev/null || usage_error "定義名稱不存在：$name ( 可用：$all_names )"
    names="$names $name"
  done
fi

[ -d "$project_dir" ] || usage_error "專案目錄不存在：$project_dir"
cd "$project_dir" || fail "無法進入專案目錄：$project_dir"

# ---------------------------------------------------------------------------
# 執行
# ---------------------------------------------------------------------------

for name in $names; do
  definition_status "$name"
done
