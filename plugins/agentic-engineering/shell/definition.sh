#!/usr/bin/env bash
# 記憶定義狀態腳本 ( workkit-inspect-project 與讀取定義的技能使用 )
#
# 用法 : definition.sh status "<專案目錄>" [<定義名稱>...] [--file "<檔案>"]
#        definition.sh detail "<專案目錄>" <定義名稱> [--file "<檔案>"]
#
#   status : 列出記憶定義的填寫狀態；未指定定義名稱時列出全部
#     每個定義一行，以 Tab 分隔 : 定義名稱、狀態、行號；行號以 , 分隔，missing、filled 時為空
#     + missing  : 定義檔案 .claude/memory/definition/<定義名稱>.md 不存在
#     + todo     : 含 TODO( 待辦標記；同時有其他未填寫的項目時，行號一併列出
#     + residual : 不含 TODO(，但有未填寫的項目 ( 見 detail 的類型 )
#     + filled   : 以上皆不符合
#     文獻定義 ( constitution、knowledge、guideline、convention ) 以一級標題切分章節，另有下列狀態 :
#     + empty    : 沒有勾選預存，且所有章節皆為未編輯的範例；行號為範例章節的標題行
#     + sample   : 可執行；已勾選預存或有填寫完成的章節，其餘章節皆為未編輯的範例，應忽略；行號為範例章節的標題行
#     + 有任一章節只填寫一部分時為 todo 或 residual，行號不含未編輯的範例章節
#   detail : 列出單一定義未填寫的項目；沒有時不輸出
#     每個項目一行，以 Tab 分隔 : 行號、章節、段落、類型、項目、目前內容
#     + todo     : 仍含 TODO( 待辦標記
#     + residual : 與範本中含 TODO( 的行移除所有「TODO(<代號>): 」後的內容相同 ( 只刪除待辦標記前綴、保留提示文字 )
#     + blank    : 範本要求填寫的欄位沒有值也沒有子項目，或段落標題之下沒有內容 ( 僅文獻定義 )
#     + absent   : 章節沒有「+ 輸出文件 :」；行號為章節的標題行 ( 僅文獻定義 )
#
#   文獻定義的章節判定 :
#     + 未編輯的範例 : 忽略空白行、行尾空白與 CR 後，內容與範本的範例章節完全相同
#     + 填寫完成     : 不是未編輯的範例，且沒有任何 detail 列出的項目
#     + 只填寫一部分 : 不是未編輯的範例，且有任一 detail 列出的項目
#
#   --file : 以指定的檔案取代定義檔案進行判定，相對路徑以專案目錄為準；不是定義檔案時，待辦標記僅計入範本使用的代號，
#            避免將來源文件本身提到的標記視為未填寫；僅能搭配單一定義名稱
#
# 定義名稱與範本 : 範本為插件內對應技能目錄的 definition.md，對照與 init-project.sh 的 DEFINITION_MAP 一致
#
# 結束代碼 : 0 成功；1 執行失敗；2 參數錯誤或定義名稱不存在
# 本腳本不讀取標準輸入、不互動詢問、不修改任何檔案。

set -u

readonly DEFINITION_DIR=".claude/memory/definition"
# 定義名稱:技能目錄 ; 須與 init-project.sh 的 DEFINITION_MAP 一致
readonly DEFINITION_MAP="architecture:workkit-generate-architecture constitution:wf-constitution knowledge:wf-knowledge guideline:wf-guideline convention:wf-convention checks:workkit-generate-checks"
readonly USAGE='用法 : definition.sh status "<專案目錄>" [<定義名稱>...] [--file "<檔案>"]
       definition.sh detail "<專案目錄>" <定義名稱> [--file "<檔案>"]'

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

# 分析單一定義 : 動作 ( status、detail )、定義名稱、檔案 ( 空白時為定義檔案 )
analyze() {
  local mode="$1" name="$2" path="${3#./}" skill template literature=0 strict=1
  skill="$(skill_of "$name")"
  template="$PLUGIN_DIR/skills/$skill/definition.md"
  [ -f "$template" ] || fail "找不到範本：$template"
  case "$name" in constitution|knowledge|guideline|convention) literature=1 ;; esac
  if [ -z "$path" ]; then
    path="$DEFINITION_DIR/$name.md"
  elif [ "$path" != "$DEFINITION_DIR/$name.md" ] && ! [ "$path" -ef "$DEFINITION_DIR/$name.md" ]; then
    strict=0
  fi

  if [ ! -f "$path" ]; then
    [ "$mode" = status ] && printf '%s\tmissing\t\n' "$name"
    return 0
  fi

  # 以位元組比對，避免不同環境的語系設定影響 UTF-8 文字的比對結果
  LC_ALL=C awk -v mode="$mode" -v name="$name" -v literature="$literature" -v strict="$strict" '
    function rtrim(s) { sub(/[ \t\r]+$/, "", s); return s }
    function trim(s) { s = rtrim(s); sub(/^[ \t]+/, "", s); return s }
    function join(list, n) { return (list == "" ? n : list "," n) }
    function plain(s) { gsub(/TODO\([^)]*\):[ ]?/, "", s); return s }
    # 行開頭「+ <欄位> :」的欄位名稱；沒有時為空字串
    function label(s) {
      if (s !~ /^\+ [^:]+ :/) return ""
      s = substr(s, 3); s = substr(s, 1, index(s, " :") - 1)
      return (index(s, "TODO(") ? "" : s)
    }
    # 該行要求填寫的項目名稱
    function item_name(s, l) {
      if (s ~ /^#[ \t]/ || s == "#") return "章節名稱"
      l = label(s)
      if (l != "") return l
      if (match(s, /TODO\([^)]*\):[ ]?/)) {
        s = substr(s, RSTART + RLENGTH)
        if (match(s, /[:.`*]/)) s = substr(s, 1, RSTART - 1)
        return trim(s)
      }
      return "內容"
    }
    function has_todo_mark(s, code) {
      if (strict) return index(s, "TODO(") > 0
      for (code in codes) if (index(s, "TODO(" code ")") > 0) return 1
      return 0
    }
    function report(no, kind, item) {
      if ((no, kind) in reported) return
      reported[no, kind] = 1; count++
      r_line[count] = no; r_kind[count] = kind; r_item[count] = item
    }
    # 第 i 行之後、同一段落內的第一個非空白行是否為子項目
    function has_child(i) {
      for (i++; i <= total; i++) if (line[i] != "") return line[i] ~ /^[ \t]/
      return 0
    }

    # 第一個檔案 : 範本
    FILENAME == ARGV[1] {
      text = rtrim($0)
      if (text ~ /^# /) in_sample = 1
      if (in_sample && text != "") sample = sample text "\n"
      if (index(text, "TODO(") > 0) {
        candidate = rtrim(plain(text))
        if (candidate ~ /[^ \t]/) { residual[candidate] = 1; residual_item[candidate] = item_name(text) }
        if (label(text) != "") required[label(text)] = 1
        rest = text
        while (match(rest, /TODO\([^)]*\)/)) { codes[substr(rest, RSTART + 5, RLENGTH - 6)] = 1; rest = substr(rest, RSTART + RLENGTH) }
      }
      next
    }
    # 第二個檔案 : 定義
    { total = FNR; line[FNR] = rtrim($0) }

    END {
      # 切分章節 : 章節 0 為第一個一級標題之前的內容
      for (i = 1; i <= total; i++) {
        if (literature && line[i] ~ /^#([ \t]|$)/) { chapters++; start[chapters] = i }
        chapter[i] = chapters + 0
        if (chapters && line[i] != "") body[chapters] = body[chapters] line[i] "\n"
        if (!chapters && literature && line[i] ~ /^[ \t]*- \[[xX]\].*\([ \t]*[a-z0-9-]+[ \t]*\)$/) ticked = 1
      }
      for (c = 1; c <= chapters; c++) if (body[c] == sample) { untouched[c] = 1; samples++; sample_lines = join(sample_lines, start[c]) }

      for (i = 1; i <= total; i++) {
        c = chapter[i]
        if (c in untouched) continue
        text = line[i]
        if (c && text ~ /^## /) section[i] = trim(substr(text, 4)); else if (i > 1 && chapter[i - 1] == c) section[i] = section[i - 1]
        if (c && label(text) == "輸出文件") has_output[c] = 1
        if (has_todo_mark(text)) { has_todo = 1; report(i, "todo", item_name(text)); continue }
        if (text in residual) { report(i, "residual", residual_item[text]); continue }
        if (!c) continue
        if (text == "#") { report(i, "blank", "章節名稱"); continue }
        if (text ~ /^## /) {
          for (j = i + 1; j <= total && line[j] == ""; j++);
          if (j > total || line[j] ~ /^##?([ \t]|$)/) report(i, "blank", trim(substr(text, 4)))
          continue
        }
        l = label(text)
        if (l == "") continue
        value = substr(text, length(l) + 5); gsub(/[` \t]/, "", value)
        if (l == "輸出文件" && value ~ /(^|\/)(\.md)?$/) value = ""
        if (l in required && value == "" && !has_child(i)) report(i, "blank", l)
      }
      for (c = 1; c <= chapters; c++) if (!(c in untouched) && !(c in has_output)) report(start[c], "absent", "輸出文件")

      # 依行號排序
      for (i = 2; i <= count; i++)
        for (j = i; j > 1 && r_line[j - 1] > r_line[j]; j--) {
          t = r_line[j]; r_line[j] = r_line[j - 1]; r_line[j - 1] = t
          t = r_kind[j]; r_kind[j] = r_kind[j - 1]; r_kind[j - 1] = t
          t = r_item[j]; r_item[j] = r_item[j - 1]; r_item[j - 1] = t
        }

      if (mode == "detail") {
        for (i = 1; i <= count; i++) {
          n = r_line[i]; c = chapter[n]
          title = c ? trim(plain(substr(line[start[c]], 2))) : ""
          text = trim(line[n]); gsub(/\t/, " ", text)
          printf "%s\t%s\t%s\t%s\t%s\t%s\n", n, (title == "" ? "—" : title), (section[n] == "" ? "—" : section[n]), r_kind[i], r_item[i], text
        }
        exit
      }
      for (i = 1; i <= count; i++) if (i == 1 || r_line[i] != r_line[i - 1]) all = join(all, r_line[i])
      if (has_todo) status = "todo"
      else if (count) status = "residual"
      else if (samples && !ticked && samples == chapters) { status = "empty"; all = sample_lines }
      else if (samples) { status = "sample"; all = sample_lines }
      else status = "filled"
      printf "%s\t%s\t%s\n", name, status, all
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

case "$action" in status|detail) ;; *) usage_error "不支援的動作：$action ( 可用：status、detail )" ;; esac

all_names=""
for entry in $DEFINITION_MAP; do all_names="${all_names:+$all_names }${entry%%:*}"; done

names=""
file=""
count=0
while [ $# -gt 0 ]; do
  case "$1" in
    --file)
      [ $# -ge 2 ] && [ -n "$2" ] || usage_error "--file 未提供檔案。"
      file="${2//\\//}"
      shift 2
      ;;
    *)
      skill_of "$1" > /dev/null || usage_error "定義名稱不存在：$1 ( 可用：$all_names )"
      names="${names:+$names }$1"
      count=$((count + 1))
      shift
      ;;
  esac
done
if [ "$action" = detail ] || [ -n "$file" ]; then
  [ "$count" -eq 1 ] || usage_error "須指定一個定義名稱。"
fi
names="${names:-$all_names}"

[ -d "$project_dir" ] || usage_error "專案目錄不存在：$project_dir"
cd "$project_dir" || fail "無法進入專案目錄：$project_dir"

# ---------------------------------------------------------------------------
# 執行
# ---------------------------------------------------------------------------

for name in $names; do
  analyze "$action" "$name" "$file"
done
