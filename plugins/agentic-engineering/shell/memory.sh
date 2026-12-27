#!/usr/bin/env bash
# 預存記憶腳本 : 讀取插件 memory/catalog.md，列出、解析依賴、複製與更新預存憲章、指南、規約及知識
#
# 用法 : memory.sh list [constitution|guideline|convention|knowledge]
#        memory.sh checkboxes <constitution|guideline|convention|knowledge>
#        memory.sh resolve <識別>...
#        memory.sh info <識別>
#        memory.sh copy "<專案目錄>" <識別>... [--force]
#        memory.sh seed "<專案目錄>" <識別> "<目標路徑>"
#        memory.sh recorded "<專案目錄>"
#        memory.sh plan "<專案目錄>" [<識別>...]
#        memory.sh plan "<專案目錄>" --missing-only <識別>...
#        memory.sh apply "<專案目錄>" [<識別>...] [--overwrite <識別>]... [--keep <識別>]...
#        memory.sh apply "<專案目錄>" --missing-only <識別>...
#
#   識別       : `<種類>/<代號>`，例如 constitution/clean-code-and-readability；代號於同一種類內唯一，
#                不同種類可使用相同代號；識別即 catalog 檔案欄去除 .md
#   list       : 每行一筆，以 Tab 分隔 : 識別、種類、領域、名稱、檔案、依賴、版本、說明；未標示領域時領域為 —
#   checkboxes : 指定種類的勾選清單，供定義範本使用；種類由定義決定
#                + 有任一預存標示領域時依領域分組 : 領域行 `  - <領域>`，其下每筆 `    - [ ] <名稱> ( <代號> )`；
#                  領域依目錄中首次出現的順序，未標示領域者列於最後的「未分類」之下
#                + 皆未標示領域時不分組 : 每行一筆 `  - [ ] <名稱> ( <代號> )`
#   resolve    : 列出識別與其依賴的完整集合，依賴在前；以 Tab 分隔 : 識別、種類、名稱、目標路徑、版本
#   info       : 列出單一預存的識別、代號、種類、領域、名稱、版本、來源、目標、依賴
#   copy       : 將指定識別 ( 不自動加入依賴 ) 複製至專案的 .claude/memory/<種類>/；既有檔案僅於 --force 覆寫；
#                複製的項目寫入收錄紀錄
#   seed       : 將預存複製至指定的目標路徑作為改寫的基礎；目標已存在時略過，不覆寫；不寫入收錄紀錄
#   recorded   : 每行一筆，以 Tab 分隔 : 專案已收錄的識別、收錄的版本；尚無收錄紀錄時不輸出
#   plan       : 不修改任何檔案；對象為指定的識別、收錄紀錄中的識別，以及兩者的依賴
#                每行一筆，以 Tab 分隔 : 動作、識別、名稱、預存版本、專案版本
#     + create     : 專案沒有此檔案 → 複製
#     + skip       : 專案內容與預存一致 → 略過
#     + update     : 專案未修改，預存有新內容 → 更新
#     + modified   : 專案已修改，預存自上次收錄後沒有變更 → 保留
#     + ahead      : 專案收錄的版本較此插件的預存新 → 保留
#     + conflict   : 專案已修改且預存有新內容，或既有檔案沒有收錄紀錄且內容不同 → 須指定 --overwrite 或 --keep
#     + retired    : 收錄紀錄中的識別已不在預存目錄 → 保留專案檔案，不再更新
#     + definition : 第二欄為種類，第三欄為指定的識別與其依賴所屬的記憶定義狀態 :
#                    ready ( 可勾選 )、missing ( 定義不存在 )、no-list ( 定義沒有預存勾選區塊 )
#     + exists     : 僅於 --missing-only : 專案已有此檔案且內容與預存不同 → 不變更
#   apply      : 重新分析後執行 create 與 update，更新收錄紀錄，並於記憶定義勾選指定的識別與其依賴；逐行列印結果
#     + --overwrite : 以預存覆寫該識別的專案檔案，不論動作為何
#     + --keep      : 保留該識別的專案檔案，並視為已檢視目前的預存；預存再次變更前不再詢問
#     + conflict 未指定處理時不修改檔案與紀錄，列印為 pending
#     + 定義的勾選清單缺少該項目時補上；僅由收錄紀錄帶入的識別不變更定義；定義為 missing 或 no-list 時不修改
#
#   --missing-only : 用於 plan 與 apply，只新增專案缺少的檔案；須指定識別，不可與 --overwrite、--keep 並用
#     + 對象僅為指定的識別與其依賴，不納入收錄紀錄中的其他識別
#     + 專案已有的檔案不比對修改狀態，一律不變更，亦不更新其收錄紀錄；動作只有 create、skip、exists 與 definition
#     + 記憶定義僅檢查並勾選本次新增的識別
#
# 收錄紀錄 : 專案的 .claude/memory/preset.tsv，每行以 Tab 分隔 : 識別、版本、預存內容的 SHA-256；
#            應隨專案納入版本控制。雜湊計算忽略 CR，換行格式不同不視為修改。
# 版本以預存文獻治理段落的 **Version** ( 或繁體中文寫法 **版本** ) 為準；未記載時為「未記載」。
# 結束代碼 : 0 成功；1 執行失敗；2 參數錯誤或識別不存在
# 本腳本不讀取標準輸入、不互動詢問；除 copy、seed 與 apply 寫入專案記憶外，不修改任何檔案。

set -u
export LC_ALL=C

readonly USAGE='用法 : memory.sh list [constitution|guideline|convention|knowledge]
       memory.sh checkboxes <constitution|guideline|convention|knowledge>
       memory.sh resolve <識別>...
       memory.sh info <識別>
       memory.sh copy "<專案目錄>" <識別>... [--force]
       memory.sh seed "<專案目錄>" <識別> "<目標路徑>"
       memory.sh recorded "<專案目錄>"
       memory.sh plan "<專案目錄>" [<識別>...]
       memory.sh plan "<專案目錄>" --missing-only <識別>...
       memory.sh apply "<專案目錄>" [<識別>...] [--overwrite <識別>]... [--keep <識別>]...
       memory.sh apply "<專案目錄>" --missing-only <識別>...
       識別 : <種類>/<代號>，例如 constitution/clean-code-and-readability'
readonly CODE_PATTERN='[a-z0-9]+(-[a-z0-9]+)*'
readonly REF_PATTERN="^(constitution|guideline|convention|knowledge)/$CODE_PATTERN\$"
readonly TARGET_DIR=".claude/memory"
readonly RECORD="$TARGET_DIR/preset.tsv"
readonly TAB=$'\t'
readonly CR=$'\r'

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
# 共用函式 : trim、index_of 等的結果寫入 REPLY，避免於迴圈中建立子行程
# ---------------------------------------------------------------------------

# 去除前後空白與所有反引號；僅去除空白與 Tab，[:space:] 在部分環境會將 UTF-8 字元的位元組 0xA0 視為空白
trim() {
  REPLY="$1"
  while :; do case "$REPLY" in ' '*|"$TAB"*) REPLY="${REPLY#?}" ;; *) break ;; esac; done
  while :; do case "$REPLY" in *' '|*"$TAB") REPLY="${REPLY%?}" ;; *) break ;; esac; done
  REPLY="${REPLY//\`/}"
}

# 版本 $1 小於 $2 → 0；任一版本不是數字格式時視為無法比較 → 1
version_lt() {
  local pattern='^[0-9]+(\.[0-9]+){0,2}$' a1 a2 a3 b1 b2 b3
  [[ "$1" =~ $pattern && "$2" =~ $pattern ]] || return 1
  IFS=. read -r a1 a2 a3 <<< "$1"
  IFS=. read -r b1 b2 b3 <<< "$2"
  a1=$((10#$a1)); a2=$((10#${a2:-0})); a3=$((10#${a3:-0}))
  b1=$((10#$b1)); b2=$((10#${b2:-0})); b3=$((10#${b3:-0}))
  [ "$a1" -ne "$b1" ] && { [ "$a1" -lt "$b1" ]; return; }
  [ "$a2" -ne "$b2" ] && { [ "$a2" -lt "$b2" ]; return; }
  [ "$a3" -lt "$b3" ]
}

sha256() {
  if command -v sha256sum > /dev/null 2>&1; then
    sha256sum "$@"
  else
    shasum -a 256 "$@"
  fi
}

# 列出目錄 $1 下各檔案的內容資訊，每行 : <雜湊> <Tab> <版本> <Tab> <檔案>；不存在的檔案不列出
describe_files() (
  cd "$1" 2> /dev/null || exit 0
  shift
  present=()
  for file in "$@"; do
    [ -f "$file" ] && present+=("$file")
  done
  [ ${#present[@]} -gt 0 ] || exit 0
  versions="$(awk '
    FNR == 1 { found = 0 }
    !found && match($0, /\*\*(Version|版本)\*\*:[ \t]*[^ \t|\r]+/) {
      value = substr($0, RSTART, RLENGTH); sub(/.*:[ \t]*/, "", value)
      print FILENAME "\t" value; found = 1
    }' "${present[@]}")" || exit 1
  with_cr="$(awk '/\r/ && !seen[FILENAME]++ { print FILENAME }' BINMODE=3 "${present[@]}")" || exit 1
  hashes="$(sha256 "${present[@]}")" || exit 1
  while read -r hash file; do
    file="${file#\*}"
    case $'\n'"$with_cr"$'\n' in
      *$'\n'"$file"$'\n'*) hash="$(tr -d '\r' < "$file" | sha256)"; hash="${hash%% *}" ;;
    esac
    version="未記載"
    while IFS="$TAB" read -r name value; do
      [ "$name" = "$file" ] && { version="$value"; break; }
    done <<< "$versions"
    printf '%s\t%s\t%s\n' "$hash" "$version" "$file"
  done <<< "$hashes"
)

# 自 describe_files 的輸出 $1 取得檔案 $2 的雜湊與版本，寫入 found_hash、found_version
lookup() {
  local hash version file
  found_hash=""
  found_version=""
  while IFS="$TAB" read -r hash version file; do
    [ "$file" = "$2" ] && { found_hash="$hash"; found_version="$version"; return 0; }
  done <<< "$1"
}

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
notes=()

# 以識別取得索引並寫入 REPLY；不存在時回傳 1
index_of() {
  local i
  for i in "${!refs[@]}"; do
    [ "${refs[$i]}" = "$1" ] && { REPLY="$i"; return 0; }
  done
  return 1
}

load_catalog() {
  local line code kind domain name file dep note ref item list
  [ -f "$CATALOG" ] || fail "預存目錄不存在：$CATALOG"
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%"$CR"}"
    case "$line" in
      '| `'*) ;;
      *) continue ;;
    esac
    # 欄位 : 代號、種類、領域、名稱、檔案、依賴、說明
    IFS='|' read -r _ code kind domain name file dep note _ <<< "$line"
    trim "$code"; code="$REPLY"
    trim "$kind"; kind="$REPLY"
    trim "$domain"; domain="$REPLY"
    trim "$name"; name="$REPLY"
    trim "$file"; file="$REPLY"
    trim "$dep"; dep="$REPLY"
    trim "$note"; note="$REPLY"
    [[ "$code" =~ ^$CODE_PATTERN$ ]] || fail "預存目錄的代號格式錯誤：$code"
    case "$kind" in
      constitution|guideline|convention|knowledge) ;;
      *) fail "預存目錄的種類錯誤：$code 為 $kind" ;;
    esac
    ref="$kind/$code"
    [ -n "$domain" ] || fail "預存目錄的領域為空：$ref ( 未標示領域時為 $NO_DOMAIN )"
    [ "$domain" = "$UNCLASSIFIED" ] && fail "預存目錄的領域不可為「$UNCLASSIFIED」：$ref ( 未標示領域時為 $NO_DOMAIN )"
    [ "$file" = "$ref.md" ] || fail "預存目錄的檔案與種類、代號不一致：$ref 為 $file"
    index_of "$ref" && fail "預存目錄的識別重複：$ref"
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
    notes+=("$note")
  done < "$CATALOG"
}

# 檢查識別並將索引寫入 REPLY
require_index() {
  [[ "$1" =~ $REF_PATTERN ]] || usage_error "識別格式錯誤：$1"
  index_of "$1" || {
    printf 'memory: 預存不存在：%s\n' "$1" >&2
    exit 2
  }
}

# 列出預存的內容資訊，格式同 describe_files；任一檔案不存在時失敗
describe_presets() {
  local file
  for file in "$@"; do
    [ -f "$MEMORY_DIR/$file" ] || fail "預存文獻不存在：$MEMORY_DIR/$file"
  done
  describe_files "$MEMORY_DIR" "$@"
}

# ---------------------------------------------------------------------------
# 依賴解析 : 深度優先，依賴在前；偵測循環依賴
# ---------------------------------------------------------------------------

p_refs=()
p_index=()
visited=" "
visiting=" "

visit() {
  local ref="$1" index dep
  case "$visited" in *" $ref "*) return 0 ;; esac
  case "$visiting" in
    *" $ref "*) fail "預存目錄有循環依賴：$ref" ;;
  esac
  require_index "$ref"
  index="$REPLY"
  visiting="$visiting$ref "
  for dep in ${deps[$index]}; do
    visit "$dep"
  done
  visiting="${visiting/ $ref / }"
  visited="$visited$ref "
  p_refs+=("$ref")
  p_index+=("$index")
}

# ---------------------------------------------------------------------------
# 收錄紀錄
# ---------------------------------------------------------------------------

rec_refs=()
rec_versions=()
rec_hashes=()

load_record() {
  local line ref version hash
  [ -f "$RECORD" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%"$CR"}"
    case "$line" in ''|'#'*) continue ;; esac
    IFS="$TAB" read -r ref version hash <<< "$line"
    [[ "$ref" =~ $REF_PATTERN && "$hash" =~ ^[0-9a-f]{64}$ ]] || fail "收錄紀錄格式錯誤，請修正或還原 $RECORD：$line"
    rec_refs+=("$ref")
    rec_versions+=("$version")
    rec_hashes+=("$hash")
  done < "$RECORD"
}

record_index() {
  local i
  for i in "${!rec_refs[@]}"; do
    [ "${rec_refs[$i]}" = "$1" ] && { REPLY="$i"; return 0; }
  done
  return 1
}

# 新增或取代紀錄 : 識別、版本、雜湊
set_record() {
  if record_index "$1"; then
    rec_versions[$REPLY]="$2"
    rec_hashes[$REPLY]="$3"
  else
    rec_refs+=("$1")
    rec_versions+=("$2")
    rec_hashes+=("$3")
  fi
}

# 依識別排序，減少多人協作時的合併衝突
save_record() {
  local i
  {
    printf '# 預存收錄紀錄，由代理工程插件維護，請勿手動編輯\n'
    printf '# 識別\t版本\t預存內容 SHA-256\n'
    for i in "${!rec_refs[@]}"; do
      printf '%s\t%s\t%s\n' "${rec_refs[$i]}" "${rec_versions[$i]}" "${rec_hashes[$i]}"
    done | sort
  } > "$RECORD.tmp" && mv -f "$RECORD.tmp" "$RECORD" || fail "無法寫入收錄紀錄：$RECORD"
}

# ---------------------------------------------------------------------------
# 記憶定義
# ---------------------------------------------------------------------------

# 種類 $1 的記憶定義狀態寫入 REPLY : ready、missing 或 no-list
definition_state() {
  local path="$TARGET_DIR/definition/$1.md"
  if [ ! -f "$path" ]; then
    REPLY=missing
  elif awk '/^# / { exit } /^\+ 預存(憲章|指南|規約|知識) :/ { found = 1; exit } END { exit !found }' "$path"; then
    REPLY=ready
  else
    REPLY=no-list
  fi
}

# 於種類 $1 的記憶定義勾選項目；$2 每行以 Tab 分隔 : 代號、領域、名稱
# 清單缺少的項目加入所屬領域之後，沒有該領域時於清單最後新增領域行；其餘內容不變
mark_definition() {
  local path="$TARGET_DIR/definition/$1.md"
  definition_state "$1"
  if [ "$REPLY" != ready ]; then
    printf 'definition-%s: %s\n' "$REPLY" "$path"
    return 0
  fi
  want="$2" awk '
    BEGIN {
      n = split(ENVIRON["want"], w, "\n")
      for (i = 1; i <= n; i++) if (split(w[i], f, "\t") == 3) { order[++wn] = f[1]; domain[f[1]] = f[2]; name[f[1]] = f[3] }
    }
    { line[NR] = $0; text = $0; sub(/\r$/, "", text) }
    /^# / { closed = 1 }
    !start && !closed && text ~ /^\+ 預存(憲章|指南|規約|知識) :/ { start = last = NR; cr = ($0 ~ /\r$/) ? "\r" : ""; next }
    start && last == NR - 1 && text ~ /^[ \t]+- / {
      last = NR
      if (text ~ /^[ \t]+- \[[ xX]\] .*\( [a-z0-9-]+ \)[ \t]*$/) {
        code = text; sub(/ \)[ \t]*$/, "", code); sub(/.*\( /, "", code)
        if (code in name) { done[code] = 1; sub(/- \[ \]/, "- [x]", line[NR]) }
        if (group != "") tail[group] = NR
      } else { group = text; sub(/^[ \t]+- /, "", group); sub(/[ \t]+$/, "", group); tail[group] = NR }
    }
    END {
      for (i = 1; i <= wn; i++) {
        code = order[i]; if (code in done) continue
        item = "    - [x] " name[code] " ( " code " )" cr "\n"; d = domain[code]
        if (d in tail) after[tail[d]] = after[tail[d]] item
        else { if (!(d in extra)) { added[++an] = d }; extra[d] = extra[d] item }
      }
      for (i = 1; i <= NR; i++) {
        print line[i]
        printf "%s", after[i]
        if (i == last) for (j = 1; j <= an; j++) printf "  - %s%s\n%s", added[j], cr, extra[added[j]]
      }
    }
  ' BINMODE=3 "$path" > "$path.tmp" || { rm -f "$path.tmp"; fail "無法更新記憶定義：$path"; }
  if cmp -s "$path" "$path.tmp"; then
    rm -f "$path.tmp"
    printf 'definition-skipped: %s\n' "$path"
  else
    mv -f "$path.tmp" "$path" || fail "無法寫入記憶定義：$path"
    printf 'definition-updated: %s\n' "$path"
  fi
}

# ---------------------------------------------------------------------------
# 收錄分析
# ---------------------------------------------------------------------------

p_actions=()
p_hashes=()
p_versions=()
p_current=()
retired=()
# 指定的識別與其依賴的數量，位於 p_refs 的前段；其後為僅由收錄紀錄帶入者
explicit=0
# 1 : 只新增專案缺少的檔案，不納入收錄紀錄中的其他識別
missing_only=0

build_plan() {
  local ref i files=() presets currents action preset_hash preset_version
  [ "$missing_only" -eq 0 ] || [ $# -gt 0 ] || usage_error "--missing-only 須指定識別。"
  for ref in "$@"; do
    require_index "$ref"
    visit "$ref"
  done
  explicit=${#p_refs[@]}
  if [ "$missing_only" -eq 0 ]; then
    for ref in "${rec_refs[@]+"${rec_refs[@]}"}"; do
      if index_of "$ref"; then visit "$ref"; else retired+=("$ref"); fi
    done
  fi
  [ ${#p_refs[@]} -gt 0 ] || { [ ${#retired[@]} -gt 0 ] && return 0; usage_error "未指定識別，且專案尚無收錄紀錄。"; }

  for ref in "${p_refs[@]}"; do
    [ -e "$TARGET_DIR/$ref.md" ] && [ ! -f "$TARGET_DIR/$ref.md" ] && fail "目標不是檔案：$TARGET_DIR/$ref.md"
    files+=("$ref.md")
  done
  presets="$(describe_files "$MEMORY_DIR" "${files[@]}")" || fail "無法讀取預存文獻。"
  currents="$(describe_files "$TARGET_DIR" "${files[@]}")" || fail "無法讀取專案記憶。"

  for i in "${!p_refs[@]}"; do
    ref="${p_refs[$i]}"
    lookup "$presets" "$ref.md"
    [ -n "$found_hash" ] || fail "無法讀取預存文獻：$ref"
    preset_hash="$found_hash"
    preset_version="$found_version"
    lookup "$currents" "$ref.md"
    if [ -z "$found_hash" ]; then
      action=create
    elif [ "$found_hash" = "$preset_hash" ]; then
      action=skip
    elif [ "$missing_only" -eq 1 ]; then
      action=exists
    elif ! record_index "$ref"; then
      action=conflict
    elif [ "${rec_hashes[$REPLY]}" = "$preset_hash" ]; then
      action=modified
    elif version_lt "$preset_version" "${rec_versions[$REPLY]}"; then
      action=ahead
    elif [ "${rec_hashes[$REPLY]}" = "$found_hash" ]; then
      action=update
    else
      action=conflict
    fi
    p_actions+=("$action")
    p_hashes+=("$preset_hash")
    p_versions+=("$preset_version")
    p_current+=("${found_version:-—}")
  done
}

# 索引 $1 的識別是否須勾選 : --missing-only 時僅限本次新增者
to_mark() {
  [ "$missing_only" -eq 0 ] || [ "${p_actions[$1]}" = create ]
}

# 須勾選的識別所屬的種類，依勾選的先後
explicit_kinds() {
  local kind i
  for kind in constitution knowledge guideline convention; do
    for ((i = 0; i < explicit; i++)); do
      [ "${p_refs[$i]%%/*}" = "$kind" ] && to_mark "$i" && { printf '%s\n' "$kind"; break; }
    done
  done
}

# ---------------------------------------------------------------------------
# 動作
# ---------------------------------------------------------------------------

do_list() {
  local filter="${1:-}" i info
  info="$(describe_presets "${files[@]}")" || exit 1
  for i in "${!refs[@]}"; do
    [ -n "$filter" ] && [ "${kinds[$i]}" != "$filter" ] && continue
    lookup "$info" "${files[$i]}"
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${refs[$i]}" "${kinds[$i]}" "${domains[$i]}" "${names[$i]}" "${files[$i]}" \
      "${deps[$i]:-—}" "$found_version" "${notes[$i]}"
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
  local ref i index info list=()
  for ref in "$@"; do
    visit "$ref"
  done
  for ref in "${p_refs[@]}"; do list+=("$ref.md"); done
  info="$(describe_presets "${list[@]}")" || exit 1
  for i in "${!p_refs[@]}"; do
    index="${p_index[$i]}"
    lookup "$info" "${files[$index]}"
    printf '%s\t%s\t%s\t%s\t%s\n' "${p_refs[$i]}" "${kinds[$index]}" "${names[$index]}" "$TARGET_DIR/${files[$index]}" "$found_version"
  done
}

do_info() {
  local index info
  require_index "$1"
  index="$REPLY"
  info="$(describe_presets "${files[$index]}")" || exit 1
  lookup "$info" "${files[$index]}"
  printf '識別: %s\n代號: %s\n種類: %s\n領域: %s\n名稱: %s\n版本: %s\n檔案: %s\n來源: %s\n目標: %s\n依賴: %s\n' \
    "${refs[$index]}" "${codes[$index]}" "${kinds[$index]}" "${domains[$index]}" "${names[$index]}" "$found_version" \
    "${files[$index]}" "$MEMORY_DIR/${files[$index]}" "$TARGET_DIR/${files[$index]}" "${deps[$index]:-—}"
}

do_copy() {
  local force=0 ref target verb info changed=0 list=() sources=()
  for ref in "$@"; do
    case "$ref" in
      --force) force=1 ;;
      *) list+=("$ref") ;;
    esac
  done
  [ ${#list[@]} -gt 0 ] || usage_error "未指定預存識別。"

  # 先確認所有識別與來源存在，避免只複製部分預存
  for ref in "${list[@]}"; do
    require_index "$ref"
    sources+=("$ref.md")
  done
  info="$(describe_presets "${sources[@]}")" || exit 1

  for ref in "${list[@]}"; do
    target="$TARGET_DIR/$ref.md"
    verb="created"
    if [ -e "$target" ]; then
      if [ "$force" -ne 1 ]; then
        printf 'skipped: %s\n' "$target"
        continue
      fi
      verb="overwritten"
    fi
    mkdir -p "$(dirname "$target")" || fail "無法建立目錄：$(dirname "$target")"
    cp "$MEMORY_DIR/$ref.md" "$target" || fail "無法複製預存：$ref"
    lookup "$info" "$ref.md"
    set_record "$ref" "$found_version" "$found_hash"
    changed=1
    printf '%s: %s ( 預存 %s v%s )\n' "$verb" "$target" "$ref" "$found_version"
  done
  [ "$changed" -eq 0 ] || save_record
}

do_seed() {
  local ref="$1" target="${2//\\//}" info
  require_index "$ref"
  info="$(describe_presets "$ref.md")" || exit 1
  target="${target#./}"
  if [ -e "$target" ]; then
    printf 'skipped: %s\n' "$target"
    return 0
  fi
  mkdir -p "$(dirname "$target")" || fail "無法建立目錄：$(dirname "$target")"
  cp "$MEMORY_DIR/$ref.md" "$target" || fail "無法複製預存：$ref"
  lookup "$info" "$ref.md"
  printf 'seeded: %s ( 預存 %s v%s )\n' "$target" "$ref" "$found_version"
}

do_recorded() {
  local i
  for i in "${!rec_refs[@]}"; do
    printf '%s\t%s\n' "${rec_refs[$i]}" "${rec_versions[$i]}"
  done
}

do_plan() {
  local i list=()
  for i in "$@"; do
    case "$i" in
      --missing-only) missing_only=1 ;;
      --*) usage_error "不支援的選項：$i" ;;
      *) list+=("$i") ;;
    esac
  done
  build_plan "${list[@]+"${list[@]}"}"
  for i in "${!p_refs[@]}"; do
    printf '%s\t%s\t%s\t%s\t%s\n' "${p_actions[$i]}" "${p_refs[$i]}" "${names[${p_index[$i]}]}" "${p_versions[$i]}" "${p_current[$i]}"
  done
  for i in "${retired[@]+"${retired[@]}"}"; do
    printf 'retired\t%s\t—\t—\t—\n' "$i"
  done
  for i in $(explicit_kinds); do
    definition_state "$i"
    printf 'definition\t%s\t%s\t—\t—\n' "$i" "$REPLY"
  done
}

do_apply() {
  local list=() overwrite=" " keep=" " ref i action target verb kind items index domain changed=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --overwrite|--keep)
        [ $# -ge 2 ] || usage_error "$1 未提供識別。"
        require_index "$2"
        if [ "$1" = "--keep" ]; then keep="$keep$2 "; else overwrite="$overwrite$2 "; fi
        shift 2
        ;;
      --missing-only) missing_only=1; shift ;;
      --*) usage_error "不支援的選項：$1" ;;
      *) list+=("$1"); shift ;;
    esac
  done
  [ "$missing_only" -eq 0 ] || [ "$overwrite$keep" = "  " ] || usage_error "--missing-only 不可與 --overwrite、--keep 並用。"
  build_plan "${list[@]+"${list[@]}"}"
  for ref in $overwrite $keep; do
    case "$visited" in *" $ref "*) ;; *) usage_error "識別不在執行計畫中：$ref" ;; esac
    case "$overwrite" in *" $ref "*) case "$keep" in *" $ref "*) usage_error "同時指定覆寫與保留：$ref" ;; esac ;; esac
  done

  for i in "${!p_refs[@]}"; do
    ref="${p_refs[$i]}"
    action="${p_actions[$i]}"
    target="$TARGET_DIR/$ref.md"
    if [ "$missing_only" -eq 1 ] && [ "$action" != create ]; then
      printf '%s: %s\n' "$([ "$action" = skip ] && echo skipped || echo exists)" "$target"
      continue
    fi
    case "$action" in
      skip|create) ;;
      *)
        case "$overwrite" in *" $ref "*) action=overwrite ;; esac
        case "$keep" in *" $ref "*) action=keep ;; esac
        ;;
    esac
    case "$action" in
      create) verb="created" ;;
      update) verb="updated" ;;
      overwrite) verb="overwritten" ;;
      skip) verb="skipped" ;;
      conflict) printf 'pending: %s ( 預存 v%s，專案 v%s )\n' "$target" "${p_versions[$i]}" "${p_current[$i]}"; continue ;;
      modified|ahead) printf 'kept: %s ( %s )\n' "$target" "$action"; continue ;;
      keep) verb="kept" ;;
    esac
    case "$action" in
      create|update|overwrite)
        mkdir -p "$(dirname "$target")" || fail "無法建立目錄：$(dirname "$target")"
        cp "$MEMORY_DIR/$ref.md" "$target" || fail "無法複製預存：$ref"
        ;;
    esac
    set_record "$ref" "${p_versions[$i]}" "${p_hashes[$i]}"
    changed=1
    printf '%s: %s ( 預存 v%s )\n' "$verb" "$target" "${p_versions[$i]}"
  done
  for ref in "${retired[@]+"${retired[@]}"}"; do
    printf 'retired: %s/%s.md\n' "$TARGET_DIR" "$ref"
  done
  if [ "$missing_only" -eq 1 ]; then
    [ "$changed" -eq 0 ] || save_record
  else
    [ ${#rec_refs[@]} -eq 0 ] || save_record
  fi

  # 勾選指定的識別與其依賴；--missing-only 時僅限本次新增者
  for kind in $(explicit_kinds); do
    items=""
    for ((i = 0; i < explicit; i++)); do
      index="${p_index[$i]}"
      [ "${kinds[$index]}" = "$kind" ] && to_mark "$i" || continue
      domain="${domains[$index]}"
      [ "$domain" = "$NO_DOMAIN" ] && domain="$UNCLASSIFIED"
      items="$items${codes[$index]}$TAB$domain$TAB${names[$index]}"$'\n'
    done
    mark_definition "$kind" "$items"
  done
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
  recorded) [ $# -eq 1 ] || usage_error "參數數量錯誤。" ;;
  plan|apply) [ $# -ge 1 ] || usage_error "未指定專案目錄。" ;;
  *) usage_error "不支援的動作：$action ( 可用：list、checkboxes、resolve、info、copy、seed、recorded、plan、apply )" ;;
esac

[ "$action" = recorded ] || load_catalog

# 寫入或讀取專案的動作 : 第一個參數為專案目錄
case "$action" in
  copy|seed|recorded|plan|apply)
    project_dir="${1//\\//}"
    shift
    [ -d "$project_dir" ] || fail "專案目錄不存在：$project_dir"
    cd "$project_dir" || fail "無法進入專案目錄：$project_dir"
    [ "$action" = seed ] || load_record
    ;;
esac

"do_${action}" "$@"
