#!/usr/bin/env bash
# mc — 마인크래프트 서버 로그 보기 (docs/README.md). ~/.local/bin/mc 로 연결해 쓴다.
#
# 명령
#   mc [날짜] [단어] [-n N]          모든 플레이어의 접속 기록 (기본: 오늘)과 지금 접속 중인 플레이어
#   mc log [날짜] [단어] [옵션]      그날 서버 로그 (기본: 오늘). 부팅·종료·플러그인 기록은 줄여서 보여 준다
#   mc log -b [날짜] [단어] [-n N]   BlueMap 웹서버 로그 (기본: 오늘, 마지막 100줄). 플레이어가 접속했던 IP면 (이름)
#   mc live [단어] [-all]            지금 쌓이는 로그를 실시간으로 (Ctrl+C로 끝)
#   mc player                       접속했던 모든 플레이어 (최근에 들어온 순, 마지막 입장 시각·입장 횟수)
#   mc player <이름> [날짜] [단어]    그 플레이어의 접속 기록: 입장·퇴장 시각, 머문 시간 (기본: 전체 기간)
#   mc error [날짜] [단어]           ERROR·WARN·Exception 줄 (기본: 전체 기간)
#   mc grep <단어> [날짜]            모든 줄에서 단어 찾기 (기본: 전체 기간, mc log all <단어> -all 과 같음)
#   mc mem                          서버 메모리, 마인크래프트 사용량·최대 힙·실행 시간
#   mc dates                        로그가 있는 날짜
#   mc help                         이 도움말
#
# 인자 (순서는 상관없다)
#   날짜   today·0 = 오늘          yesterday·-1 = 어제      -2 = 그제, -3 = 사흘 전 …
#          1 = 어제~오늘           2 = 그제~오늘 …          2026-11-30, 11-30 = 그날      all = 전체 기간
#   단어   날짜가 아닌 말은 찾을 단어 (정규식, 대소문자 무시). 띄어쓰기가 있으면 따옴표로: mc '단어 둘'
#          예) mc 2 Steve · mc log yesterday Steve · mc log -1 Alex · mc error all Essentials
#          숫자만 있는 단어(예: 100)는 날짜로 읽힌다 → mc grep 100
#   %a     로그에 나온 모든 플레이어 (이름 자리·단어 자리 어디에나). 예) mc player %a 1 · mc log -1 %a
#   %p     가장 최근에 들어온 플레이어.                              예) mc player %p · mc log 0 %p
#
# 옵션
#   -n N   마지막 N줄만 (mc·mc player는 마지막 N번 접속). 예: mc log -1 -n 50
#   -all   mc log, mc live 에서 줄이지 않은 전체 로그 (부팅·종료 과정, 플러그인 로딩·업데이트·백업 기록 포함)
#   -b     서버 로그 대신 BlueMap 웹서버 로그 (mc log -b …, mc -b … 도 된다)
#   -ip    IP 주소를 가리지 않고 전부 보기 (기본: 뒤 두 자리를 가림, 예: 203.0.x.x)
#   -nc    색 없이 (화면이 아닌 파일·파이프로 보낼 때는 저절로 색이 빠진다)
#
# 색: 스레드 표시는 흐리게, ERROR 빨강, WARN 노랑, 입장 연파랑, 퇴장 연빨강, 채팅 청록, 명령 자주, 찾은 단어는 반전.
# 날짜가 바뀌면 한 줄을 띄운다. 그날의 로그 = logs/<날짜>-N.log.gz(번호 순) + 그날 마지막으로 쓰인 latest.log.
# 시간은 한국 시간. 다른 서버 폴더: MC_DIR=/경로 mc …
set -euo pipefail
export TZ=Asia/Seoul
MC_DIR="${MC_DIR:-/home/harry/minecraft_server}"
LOGS="$MC_DIR/logs"
BLUEMAP="$MC_DIR/bluemap/logs/webserver.log"
COLOR=0; if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then COLOR=1; fi
SHOW_IP="${MC_SHOW_IP:-0}"

die() { echo "mc: $*" >&2; exit 1; }
mask() { if [ "$SHOW_IP" = 1 ]; then cat; else sed -uE 's/\b([0-9]{1,3})\.([0-9]{1,3})\.[0-9]{1,3}\.[0-9]{1,3}\b/\1.\2.x.x/g'; fi; }

is_day() {
  case "$1" in
    today|오늘|yesterday|어제|all|전체|[0-9]|[0-9][0-9]|[0-9][0-9][0-9]|-[0-9]|-[0-9][0-9]|-[0-9][0-9][0-9]) return 0 ;;
    [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]|[0-9]-[0-9]|[0-9][0-9]-[0-9]|[0-9]-[0-9][0-9]|[0-9][0-9]-[0-9][0-9]) return 0 ;;
    *) return 1 ;;
  esac
}

day() {  # day <word>: YYYY-MM-DD, "all", or "<from>~<today>" for N (N days ago through today)
  case "${1:-today}" in
    [1-9]|[1-9][0-9]|[1-9][0-9][0-9]) echo "$(date -d "$1 days ago" +%F)~$(date +%F)" ;;
    today|오늘|0) date +%F ;;
    yesterday|어제) date -d yesterday +%F ;;
    all|전체) echo all ;;
    -[0-9]*) date -d "$((${1#-})) days ago" +%F ;;
    [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) echo "$1" ;;
    [0-9]*-[0-9]*) date -d "$(date +%Y)-$1" +%F 2>/dev/null || die "날짜를 모르겠습니다: $1" ;;
    *) die "날짜를 모르겠습니다: $1 (today·0, yesterday·-1, -2, 1, 2, 2026-11-30, 11-30, all)" ;;
  esac
}

all_days() {
  { ls "$LOGS" | sed -nE 's/^([0-9]{4}-[0-9]{2}-[0-9]{2})-[0-9]+\.log\.gz$/\1/p'
    [ -f "$LOGS/latest.log" ] && date -r "$LOGS/latest.log" +%F; } | sort -u
}

files() {  # files <YYYY-MM-DD>: that day's logs, in order
  ls "$LOGS" | grep -E "^$1-[0-9]+\.log\.gz$" | sort -t- -k4,4n | sed "s#^#$LOGS/#"
  if [ -f "$LOGS/latest.log" ] && [ "$(date -r "$LOGS/latest.log" +%F)" = "$1" ]; then echo "$LOGS/latest.log"; fi
}

days_for() {
  local d i; d="$(day "$1")"
  case "$d" in
    all) all_days ;;
    *~*) for ((i = $1; i >= 0; i--)); do date -d "$i days ago" +%F; done ;;
    *) echo "$d" ;;
  esac
}

dump() {  # dump <YYYY-MM-DD>…: "── <day> <file>" then the file, for each log of those days
  local d f
  for d in "$@"; do for f in $(files "$d"); do echo "── $d ${f##*/}"; zcat -f "$f"; done; done
}
with_headers() { dump $(days_for "$1"); }
cat_day() { with_headers "$1" | tidy 1 1; }  # cat_day <day>: "<day> <line>" for every line of that day

# tidy <keep> <prefix>: keep=0 hides server start/stop and plugin housekeeping lines (a marker line stays);
# prefix=1 turns "── <day> <file>" headers into a "<day> " prefix on every line.
tidy() {
  awk -v keep="$1" -v pre="$2" '
    function out(s) { if (pre) print day " " s; else print s; fflush() }
    /^── / { day = $2; st = 0; hide = 0; if (!pre) { print; fflush() } next }
    !/^\[[0-9:]+\] / { if (keep || !hide) out($0); next }            # continuation of the line above
    keep { out($0); next }
    {
      t = substr($0, 1, 10); hide = 1
      if (/\]: \[bootstrap\] Running Java/) { st = 1; out(t " ── 서버 시작 (부팅 기록 생략, -all로 보기)"); next }
      if (/\]: (System chat: )?Stopping (the )?server$/) { if (st != 2) out(t " ── 서버 종료 (종료 기록 생략, -all로 보기)"); st = 2; next }
      if (st == 1 && /\]: Done \([0-9.,]+s\)!/) { st = 0; hide = 0; out($0); next }
      if (st) next
      if (/\[(AutoUpdatePlugins|PotatoSack)\]|Nag author\(s\)|\[BlueMap-[A-Za-z]+\/|\[Paper Async Task Handler Thread - [0-9]+\/(INFO|WARN)\]: [^[]/) next
      if (/\]: (\[[A-Za-z0-9_]+\] )?(Loading server plugin|Enabling|Disabling) [A-Za-z0-9_]+ v|\]: (ℹ )?(Server|Paper|Bukkit) Plugins \([0-9]+\):$|\]:  - /) next
      if (/\[Essentials\] 버전 정보를 가져오는중/) next
      hide = 0; out($0)
    }'
}

gap() {  # a blank line whenever the date changes
  awk '{ if (match($0, /^(── |\[)?[0-9]{4}-[0-9]{2}-[0-9]{2}/)) { d = substr($0, RSTART, RLENGTH); sub(/^(── |\[)/, "", d)
           if (prev != "" && d != prev) print ""; prev = d }
         print; fflush() }'
}

colorize() {  # colors by kind of line; the search word in reverse video
  if [ "$COLOR" = 0 ]; then cat; return; fi
  awk -v w="$WORD" '
    BEGIN { IGNORECASE = 1; E = "\033["; R = E "0m"; DIM = E "2m"; B = E "1m"
            RED = E "31m"; YEL = E "33m"; BLU = E "34m"; MAG = E "35m"; CYN = E "36m"; LRED = E "91m"; LBLU = E "94m" }
    function hl(s) { if (w != "") gsub(w, "\001&\002", s); return s }
    function fin(s) { gsub(/\001/, E "7m", s); gsub(/\002/, E "27m", s); print s; fflush() }
    /^$/ { print; fflush(); next }
    /^── / { last = ""; fin(B CYN hl($0) R); next }
    {
      s = $0; pre = ""
      if (match(s, /^[0-9]{4}-[0-9]{2}-[0-9]{2} /)) { pre = B substr(s, 1, RLENGTH) R; s = substr(s, RLENGTH + 1) }
      if (match(s, /^\[[0-9:]+\] \[[^]]*\]: /)) {             # [hh:mm:ss] [Thread/LEVEL]: message
        head = substr(s, 1, RLENGTH); msg = substr(s, RLENGTH + 1); c = ""
        if (head ~ /\/ERROR\]/) c = RED
        else if (head ~ /\/WARN\]/) c = YEL
        else if (msg ~ /^(System chat: )?[A-Za-z0-9_]+ joined the game$/) c = LBLU
        else if (msg ~ /^(System chat: )?[A-Za-z0-9_]+ (left the game$|lost connection: )/) c = LRED
        else if (msg ~ /^<[^>]+> /) c = CYN
        else if (msg ~ / issued server command: /) c = MAG
        last = (head ~ /\/(ERROR|WARN)\]/) ? c : ""
        fin(pre substr(head, 1, 11) DIM substr(head, 12) R c hl(msg) (c ? R : "")); next
      }
      if (match(s, /^\[[0-9:]+\] ── /)) { last = ""; fin(pre substr(s, 1, 11) B BLU hl(substr(s, 12)) R); next }
      if (match(s, /^\[[0-9-]+ [0-9:]+\]\[[A-Z]+\] /)) {      # BlueMap: [YYYY-MM-DD hh:mm:ss][LEVEL] message
        head = substr(s, 1, RLENGTH); c = head ~ /ERROR/ ? RED : head ~ /WARN/ ? YEL : ""
        m = gensub(/^([0-9.x]+ )(\([A-Za-z0-9_,]+\))/, "\\1" R CYN "\\2" R c, 1, hl(substr(s, RLENGTH + 1)))
        fin(pre substr(head, 1, 21) DIM substr(head, 22) R c m (c ? R : "")); next
      }
      fin(pre last hl(s) (last ? R : ""))                     # continuation (e.g. stack trace)
    }'
}

show() { mask | gap | colorize; }

# sessions <day> [name]: one TSV row per visit, sorted by join time:
#   in_day  in_time  name  out_day  out_time  seconds  note       (out_day empty = still online)
# Reads from the first asked day through today so a visit that runs past midnight still gets its leave time.
sessions() {
  local want from d days=()
  want="$(days_for "$1" | tr '\n' ' ')"; from="${want%% *}"
  [ -n "$from" ] || return 0
  for d in $(all_days); do [[ "$d" < "$from" ]] || days+=("$d"); done
  [ "${#days[@]}" -gt 0 ] || return 0
  dump "${days[@]}" | tidy 1 1 |
    { grep -E '\]: ((System chat: )?[A-Za-z0-9_]{2,16} (joined the game|left the game|lost connection: )|\[bootstrap\] Running Java|Stopping server$)' || true; } |
    awk -v want="$want" -v who="${2:-}" '
      BEGIN { IGNORECASE = 1; n = split(want, W, " "); for (i = 1; i <= n; i++) ok[W[i]] = 1; now = systime() }
      function sec(d, t) { return mktime(gensub(/[-:]/, " ", "g", d " " t)) }
      function mine(p) { return ok[ind[p]] && (who == "" || p ~ ("^(" who ")$")) }
      function leave(p, d, t, note) {
        if (mine(p)) print ind[p] "\t" intm[p] "\t" p "\t" d "\t" t "\t" sec(d, t) - sec(ind[p], intm[p]) "\t" note
        delete ind[p]; delete intm[p]; delete why[p]
      }
      {
        d = $1; t = substr($2, 2, 8); m = substr($0, index($0, "]: ") + 3); sub(/^System chat: /, "", m); split(m, a, " "); p = a[1]
        if (m ~ /^\[bootstrap\] Running Java/) { for (q in ind) leave(q, ld, lt, "서버 꺼짐"); next }
        if (m ~ /^Stopping server$/) { for (q in ind) leave(q, d, t, "서버 종료"); next }
        ld = d; lt = t
        if (m ~ / joined the game$/) { if (p in ind) leave(p, d, t, ""); ind[p] = d; intm[p] = t }
        else if (m ~ / lost connection: /) { r = substr(m, index(m, ": ") + 2); if (r != "Disconnected") why[p] = r }
        else if (m ~ / left the game$/ && (p in ind)) leave(p, d, t, why[p])
      }
      END { for (p in ind) if (mine(p)) print ind[p] "\t" intm[p] "\t" p "\t\t\t" now - sec(ind[p], intm[p]) "\t" }' |
    sort -t $'\t' -k1,1 -k2,2
}

visits() {  # visits [online]: format sessions rows, grouped by day, with a total per player
  awk -F'\t' -v c="$COLOR" -v mode="${1:-}" '
    BEGIN { if (c) { E = "\033["; R = E "0m"; B = E "1m"; D = E "2m"; Y = E "33m"; C = E "36m"; IN = E "94m"; OUT = E "91m" }
            split("월 화 수 목 금 토 일", K, " ") }
    function dur(s) { if (s < 60) return s "초"; if (s < 3600) return int(s / 60) "분"; return int(s / 3600) "시간 " int(s % 3600 / 60) "분" }
    function wd(d) { return K[strftime("%u", mktime(gensub(/-/, " ", "g", d) " 12 0 0"))] }
    function name(p) { return C sprintf("%-16s", p) R }
    mode == "online" {
      when = ($1 == strftime("%F")) ? $2 : substr($1, 6) " " $2
      printf "  %s  %s입장%s %-14s  %s%s째%s\n", name($3), IN, R, when, D, dur($6), R; n++; next
    }
    {
      if ($1 != prev) { if (NR > 1) print ""; print B $1 " (" wd($1) ")" R; prev = $1 }
      if ($4 == "") out = B IN "접속 중" R "          "
      else out = OUT "퇴장" R " " sprintf("%-14s", ($4 == $1) ? $5 : substr($4, 6) " " $5)
      printf "  %s  %s입장%s %s   %s   %s%s%s%s%s\n", name($3), IN, R, $2, out, D, dur($6), ($4 == "" ? "째" : ""), R, ($7 != "" ? "  " Y "(" $7 ")" R : "")
      cnt[$3]++; tot[$3] += $6
    }
    END {
      if (mode == "online") { if (!n) print "(접속 중인 플레이어 없음)"; else print D "(" n "명)" R; exit }
      if (!NR) exit
      PROCINFO["sorted_in"] = "@val_num_desc"; s = ""
      for (p in tot) s = s (s ? " · " : "") p " " cnt[p] "번 " dur(tot[p])
      print ""; print B "합계" R "  " s
    }'
}

# parse [날짜] [단어] [옵션] → DAY, WORD, N(-1: 안 줌), ALL, BM, and the remaining non-date words in ARGS
parse() {
  DAY="" WORD="" N=-1 ALL=0 BM=0 ARGS=()
  while [ $# -gt 0 ]; do
    case "$1" in
      -n) [[ "${2:-}" =~ ^[0-9]+$ ]] || die "-n 뒤에 줄 수를 주세요 (예: -n 50)"; N="$2"; shift 2; continue ;;
      -all|--all) ALL=1 ;;
      -b) BM=1 ;;
      -ip) SHOW_IP=1 ;;
      -nc) COLOR=0 ;;
      %a|%p) ARGS+=("$(player_var "$1")") ;;
      *) if [ -z "$DAY" ] && is_day "$1"; then DAY="$1"; else ARGS+=("$1"); fi ;;
    esac
    shift
  done
}
take_word() {  # the last remaining word becomes WORD; more than that is an error
  [ "$BM" = 0 ] || [ "$cmd" = log ] || die "-b는 mc log -b [날짜] [단어] [-n N] 로만 씁니다"
  [ "${#ARGS[@]}" -le 1 ] || die "찾을 단어는 하나만 주세요. 띄어쓰기가 있으면 따옴표로: mc '${ARGS[*]}'"
  WORD="${ARGS[0]:-}"
}
known_players() {  # every name that ever joined, ordered by its last join (most recent last)
  dump $(all_days) | { grep -oE ': (System chat: )?[A-Za-z0-9_]{2,16} joined the game$' || true; } |
    sed -E 's/^: (System chat: )?//; s/ joined the game$//' | tac | awk '!seen[tolower($0)]++' | tac
}
player_var() {  # player_var %a|%p: a name regex for those players
  local names; names="$(known_players)"; [ -n "$names" ] || die "로그에 들어온 플레이어가 없습니다"
  case "$1" in
    %a) echo "($(echo "$names" | paste -sd'|'))" ;;
    %p) echo "$names" | tail -n 1 ;;
  esac
}
player_ips() {  # "ip name" for every address a player logged in from
  dump $(all_days) | { grep -oE '[A-Za-z0-9_]{2,16}\[/[0-9.]+:[0-9]+\] logged in' || true; } |
    sed -E 's/^([A-Za-z0-9_]+)\[\/([0-9.]+):.*/\2 \1/' | sort -u
}
name_ips() {  # BlueMap lines: "IP" → "IP (player)" when a player logged in from that IP
  awk 'NR == FNR { k = $1 SUBSEP tolower($2); if (!(k in seen)) { seen[k]; who[$1] = ($1 in who) ? who[$1] "," $2 : $2 } next }
       { if (match($0, /^\[[^]]*\]\[[A-Z]+\] ([0-9.]+) /, m) && (m[1] in who)) {
           e = m[1, "start"] + m[1, "length"]; $0 = substr($0, 1, e - 1) " (" who[m[1]] ")" substr($0, e) }
         print }' <(player_ips) -
}
search() { if [ -n "$WORD" ]; then grep -iE -- "$WORD" || true; else cat; fi; }
last_n() { if [ "$N" -gt 0 ]; then tail -n "$N"; else cat; fi; }
none() { echo "$1 ($(day "$DAY")${WORD:+, 단어 '$WORD'})"; }

cmd="${1:-}"
case "$cmd" in
  log|로그|live|tail|player|플레이어|error|에러|grep|찾기|mem|ram|메모리|램|dates|날짜|help|-h|--help) shift ;;
  *) cmd=join; for a in "$@"; do [ "$a" != -b ] || cmd=log; done ;;   # mc [날짜] [단어] …, mc -b … = mc log -b …
esac

case "$cmd" in
  log|로그)
    parse "$@"; take_word; DAY="${DAY:-today}"
    if [ "$BM" = 1 ]; then  # mc -b: BlueMap 웹서버 로그, 기본 마지막 100줄
      [ "$N" -ge 0 ] || N=100
      [ -f "$BLUEMAP" ] || die "BlueMap 로그가 없습니다: $BLUEMAP"
      out="$(if [ "$(day "$DAY")" = all ]; then cat "$BLUEMAP"; else grep -F "$(days_for "$DAY" | sed 's/^/[/; s/$/ /')" "$BLUEMAP" || true; fi | name_ips | search)"
      [ -n "$out" ] && echo "$out" | last_n | show || none "BlueMap 로그가 없습니다"
      exit
    fi
    [ -n "$(days_for "$DAY" | while read -r d; do files "$d"; done)" ] || die "$(day "$DAY") 서버 로그가 없습니다 (mc dates)"
    if [ -z "$WORD" ]; then
      with_headers "$DAY" | tidy "$ALL" 0 | last_n | show
    else
      out="$(with_headers "$DAY" | tidy "$ALL" 1 | search)"
      if [ -n "$out" ]; then echo "$out" | last_n | show
      else
        none "찾는 줄이 없습니다"
        [ "$ALL" = 1 ] || { h="$(with_headers "$DAY" | tidy 1 1 | search | wc -l)"; [ "$h" = 0 ] || echo "(부팅·종료·플러그인 기록에 ${h}줄 있음: -all로 보기)"; }
      fi
    fi ;;
  live|tail)
    parse "$@"; take_word
    [ -z "$DAY" ] || die "live에는 날짜를 줄 수 없습니다"
    tail -n 30 -F "$LOGS/latest.log" | tidy "$ALL" 0 | { if [ -n "$WORD" ]; then grep --line-buffered -iE -- "$WORD"; else cat; fi; } | mask | colorize ;;
  player|플레이어)
    parse "$@"
    if [ "${#ARGS[@]}" -eq 0 ]; then  # mc player: 접속했던 모든 플레이어
      [ -z "$DAY" ] || die "날짜만 주면 누구인지 모릅니다: mc player <이름> $DAY (그날 모든 플레이어는 mc $DAY)"
      dump $(all_days) | tidy 1 1 | { grep -E '\]: (System chat: )?[A-Za-z0-9_]{2,16} joined the game$' || true; } |
        sed -E 's/^([0-9-]+) \[([0-9:]+)\].*: (System chat: )?([A-Za-z0-9_]+) joined the game$/\4 \1 \2/' |
        awk -v c="$COLOR" '{ k = tolower($1); last[k] = $2 " " $3; nm[k] = $1; n[k]++ }
          END { if (c) { C = "\033[36m"; D = "\033[2m"; R = "\033[0m" }
                for (k in last) printf "%s\t  %s%-16s%s  마지막 입장 %s   %s(%d번)%s\n", last[k], C, nm[k], R, last[k], D, n[k], R }' |
        sort -r | cut -f2-
      exit
    fi
    name="${ARGS[0]}"; ARGS=("${ARGS[@]:1}"); take_word; DAY="${DAY:-all}"
    out="$(sessions "$DAY" "$name" | search)"
    [ -n "$out" ] && echo "$out" | last_n | visits || none "$name: 접속 기록이 없습니다" ;;
  join)  # mc [날짜] [단어]: 접속 기록, 그리고 지금 접속 중인 플레이어
    parse "$@"; take_word; DAY="${DAY:-today}"
    out="$(sessions "$DAY" | search)"
    [ -n "$out" ] && echo "$out" | last_n | visits || none "접속 기록이 없습니다"
    echo; if [ "$COLOR" = 1 ]; then printf '\033[1m지금 접속 중\033[0m\n'; else echo "지금 접속 중"; fi
    sessions 1 | awk -F'\t' '$4 == ""' | visits online ;;
  error|에러)
    parse "$@"; take_word; DAY="${DAY:-all}"
    out="$(cat_day "$DAY" | grep -E "ERROR|WARN|Exception" | search)" || true
    [ -n "$out" ] && echo "$out" | last_n | show || none "에러·경고가 없습니다" ;;
  grep|찾기)
    [ -n "${1:-}" ] || die "찾을 단어를 주세요: mc grep <단어> [날짜]"
    w="$1"; shift; parse "$@"; take_word; [ -z "$WORD" ] || die "찾을 단어는 하나만 주세요"; WORD="$w"; DAY="${DAY:-all}"
    out="$(cat_day "$DAY" | search)"
    [ -n "$out" ] && echo "$out" | last_n | show || none "찾는 줄이 없습니다" ;;
  mem|ram|메모리|램)
    free -h
    ps -C java -o pid=,rss=,etimes=,args= | awk '/\.jar/ {
      xmx = ""; if (match($0, /-Xmx[^ ]+/)) xmx = substr($0, RSTART + 4, RLENGTH - 4)
      printf "\n마인크래프트(java, pid %s): 사용 %.1f GiB%s, 실행 %d시간 %d분\n", $1, $2 / 1048576, (xmx ? " / 최대 힙 " xmx : ""), $3 / 3600, ($3 % 3600) / 60 }' ;;
  dates|날짜)
    all_days ;;
  help|-h|--help)
    sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//' ;;
esac
