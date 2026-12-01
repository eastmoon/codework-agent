#!/usr/bin/env bash
# workkit-generate-checks 檢查執行器
#
# 用法 : checks.sh run "<檢查目錄>" <檔案>...
#        checks.sh verify "<檢查目錄>" "<驗證目錄>"
#
#   檢查目錄須包含 manifest.txt 與 checks/<項目編號>.sh
#   manifest.txt :
#     [scope]   每行一個路徑樣式，支援 *、**、?，以目前目錄 ( 專案根目錄 ) 為基準
#     [checks]  每行一個項目編號，格式為 P<數字>-C<數字>
#
#   run    : 篩選符合 [scope] 的檔案，依序執行 [checks] 的檢查腳本，轉出違反輸出
#   verify : 對 [checks] 的每個項目執行驗證樣本，逐項列印 pass 或 fail
#     + 通過樣本 <項目編號>.pass.* : 須無輸出且結束代碼為 0
#     + 違反樣本 <項目編號>.fail.* : 須輸出含 [<項目編號>] 的違反且結束代碼為 1
#
# 結束代碼 : 0 無違反 ( 或全部 pass )；1 有違反 ( 或有 fail )；2 執行錯誤或參數錯誤
# 本腳本不讀取標準輸入、不互動詢問；除系統暫存檔外不寫入任何檔案；檢查腳本以空的標準輸入與 LC_ALL=C 執行，逾時上限 10 秒。

set -u

readonly USAGE='用法 : checks.sh run "<檢查目錄>" <檔案>...
       checks.sh verify "<檢查目錄>" "<驗證目錄>"'
readonly CHECK_TIMEOUT=10

error() {
  printf 'checks: %s\n' "$1" >&2
  exit 2
}

usage_error() {
  printf 'checks: %s\n%s\n' "$1" "$USAGE" >&2
  exit 2
}

normalize_path() {
  local path="${1//\\//}"
  path="${path#./}"
  printf '%s' "${path%/}"
}

# ---------------------------------------------------------------------------
# 參數
# ---------------------------------------------------------------------------

[ $# -ge 2 ] || usage_error "參數數量錯誤。"
action="$1"
check_dir="$(normalize_path "$2")"
shift 2

case "$action" in
  run) ;;
  verify)
    [ $# -eq 1 ] || usage_error "參數數量錯誤。"
    verify_dir="$(normalize_path "$1")"
    [ -d "$verify_dir" ] || error "驗證目錄不存在：$verify_dir"
    ;;
  *) usage_error "不支援的動作：$action ( 可用：run、verify )" ;;
esac

[ -d "$check_dir" ] || error "檢查目錄不存在：$check_dir"
manifest="$check_dir/manifest.txt"
[ -f "$manifest" ] || error "執行清單不存在：$manifest"

# ---------------------------------------------------------------------------
# 執行清單
# ---------------------------------------------------------------------------

scopes=()
checks=()
section=""
line_no=0
while IFS= read -r line || [ -n "$line" ]; do
  line_no=$((line_no + 1))
  line="${line%$'\r'}"
  # 僅去除前後的空白與 Tab；[:space:] 在部分環境會將 UTF-8 字元的位元組 0xA0 視為空白
  while :; do case "$line" in ' '*|$'\t'*) line="${line#?}" ;; *) break ;; esac; done
  while :; do case "$line" in *' '|*$'\t') line="${line%?}" ;; *) break ;; esac; done
  case "$line" in
    ''|'#'*) continue ;;
    '[scope]') section=scope; continue ;;
    '[checks]') section=checks; continue ;;
    '['*']') error "執行清單第 $line_no 行為不支援的區段：$line" ;;
  esac
  case "$section" in
    scope) scopes+=("$(normalize_path "$line")") ;;
    checks)
      [[ "$line" =~ ^P[0-9]+-C[0-9]+$ ]] || error "執行清單第 $line_no 行的項目編號格式錯誤：$line"
      checks+=("$line")
      ;;
    *) error "執行清單第 $line_no 行不在任何區段內：$line" ;;
  esac
done < "$manifest"

if [ ${#checks[@]} -eq 0 ]; then
  printf 'checks: 執行清單沒有檢查項目。\n' >&2
  exit 0
fi

# ---------------------------------------------------------------------------
# 共用函式
# ---------------------------------------------------------------------------

# 路徑樣式轉為正規表示式 : ** 跨目錄、* 與 ? 不跨目錄，其餘字元照字面比對
glob_to_regex() {
  local glob="$1" regex="" i=0 c
  while [ $i -lt ${#glob} ]; do
    c="${glob:$i:1}"
    case "$c" in
      '*')
        if [ "${glob:$((i + 1)):1}" = '*' ]; then
          if [ "${glob:$((i + 2)):1}" = '/' ]; then
            regex+='(.*/)?'
            i=$((i + 3))
          else
            regex+='.*'
            i=$((i + 2))
          fi
          continue
        fi
        regex+='[^/]*'
        ;;
      '?') regex+='[^/]' ;;
      '.'|'+'|'('|')'|'|'|'^'|'$'|'{'|'}'|'['|']'|'\') regex+="\\$c" ;;
      *) regex+="$c" ;;
    esac
    i=$((i + 1))
  done
  printf '^%s$' "$regex"
}

# 以逾時上限執行檢查腳本；環境沒有 timeout 時直接執行
# + LC_ALL=C 使主機 ( GNU ) 與驗證容器 ( BusyBox ) 的文字處理一致，例如 awk length() 皆以位元組計算
# + 輸出先寫入暫存檔 : BusyBox 的 timeout 只終止檢查腳本本身，其子程序若仍持有輸出管線，
#   呼叫端會等到子程序結束；改經暫存檔可使逾時確實生效
run_check() {
  local script="$1" out err status
  shift
  out="$(mktemp)" && err="$(mktemp)" || {
    printf 'checks: 無法建立暫存檔。\n' >&2
    return 2
  }
  if command -v timeout >/dev/null 2>&1; then
    LC_ALL=C timeout "$CHECK_TIMEOUT" bash "$script" "$@" </dev/null >"$out" 2>"$err"
  else
    LC_ALL=C bash "$script" "$@" </dev/null >"$out" 2>"$err"
  fi
  status=$?
  cat "$out"
  cat "$err" >&2
  rm -f "$out" "$err"
  return "$status"
}

# 結束代碼的說明 : GNU timeout 逾時為 124，BusyBox timeout 為 143 ( SIGTERM )
describe_status() {
  case "$1" in
    124|143) printf '逾時，超過 %s 秒' "$CHECK_TIMEOUT" ;;
    *) printf '結束代碼 %s' "$1" ;;
  esac
}

# ---------------------------------------------------------------------------
# run
# ---------------------------------------------------------------------------

do_run() {
  local regexes=() files=() file scope regex id script output status result=0
  local cwd win_cwd
  cwd="$(pwd)"
  win_cwd="$(pwd -W 2>/dev/null || true)"

  for scope in "${scopes[@]}"; do
    regexes+=("$(glob_to_regex "$scope")")
  done

  for file in "$@"; do
    file="$(normalize_path "$file")"
    case "$file" in
      "$cwd"/*) file="${file#"$cwd"/}" ;;
    esac
    if [ -n "$win_cwd" ]; then
      case "$file" in
        "$win_cwd"/*) file="${file#"$win_cwd"/}" ;;
      esac
    fi
    for regex in "${regexes[@]}"; do
      if [[ "$file" =~ $regex ]]; then
        files+=("$file")
        break
      fi
    done
  done

  [ ${#files[@]} -gt 0 ] || return 0

  for id in "${checks[@]}"; do
    script="$check_dir/checks/$id.sh"
    if [ ! -f "$script" ]; then
      printf 'checks: 檢查腳本不存在：%s\n' "$script" >&2
      result=2
      continue
    fi
    output="$(run_check "$script" "${files[@]}")"
    status=$?
    [ -n "$output" ] && printf '%s\n' "$output"
    case "$status" in
      0) ;;
      1) [ "$result" -eq 0 ] && result=1 ;;
      *)
        printf 'checks: %s 執行錯誤 ( %s )。\n' "$id" "$(describe_status "$status")" >&2
        result=2
        ;;
    esac
  done
  return "$result"
}

# ---------------------------------------------------------------------------
# verify
# ---------------------------------------------------------------------------

# 列出驗證目錄中符合 <項目編號>.<種類>.* 的第一個樣本
find_sample() {
  local id="$1" kind="$2" sample
  for sample in "$verify_dir/$id.$kind".*; do
    if [ -f "$sample" ]; then
      printf '%s' "$sample"
      return 0
    fi
  done
  return 1
}

do_verify() {
  local id script pass_sample fail_sample output status reason result=0
  for id in "${checks[@]}"; do
    script="$check_dir/checks/$id.sh"
    reason=""
    if [ ! -f "$script" ]; then
      reason="檢查腳本不存在"
    elif ! pass_sample="$(find_sample "$id" pass)"; then
      reason="缺少通過樣本 $id.pass.*"
    elif ! fail_sample="$(find_sample "$id" fail)"; then
      reason="缺少違反樣本 $id.fail.*"
    else
      output="$(run_check "$script" "$pass_sample" 2>&1)"
      status=$?
      if [ "$status" -ne 0 ] || [ -n "$output" ]; then
        reason="通過樣本應無輸出且結束代碼為 0，實際為 $(describe_status "$status")"
      else
        output="$(run_check "$script" "$fail_sample" 2>&1)"
        status=$?
        if [ "$status" -ne 1 ]; then
          reason="違反樣本的結束代碼應為 1，實際為 $(describe_status "$status")"
        elif [[ "$output" != *"[$id]"* ]]; then
          reason="違反樣本的輸出未包含 [$id]"
        fi
      fi
    fi

    if [ -z "$reason" ]; then
      printf '%s: pass\n' "$id"
    else
      printf '%s: fail ( %s )\n' "$id" "$reason"
      if [ -n "${output:-}" ]; then
        printf '%s\n' "$output" | sed 's/^/    /'
      fi
      result=1
    fi
    output=""
  done
  return "$result"
}

"do_${action}" "$@"
