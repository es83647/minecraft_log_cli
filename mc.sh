#!/usr/bin/env bash
# mc — 마인크래프트 서버 로그 보기 (docs/README.md). ~/.local/bin/mc 로 연결해 쓴다.
#
#   mc                         오늘 서버 로그
#   mc log [날짜] [-n N]        그날 서버 로그 (마지막 N줄만)
#   mc live                    지금 쌓이는 로그를 실시간으로 (Ctrl+C로 끝)
#   mc player <이름> [날짜]     그 플레이어의 입장·퇴장 (날짜를 안 주면 전체 기간)
#   mc join [날짜]              모든 플레이어의 입장·퇴장 (기본: 오늘)
#   mc online                  지금 접속 중인 플레이어
#   mc error [날짜]             ERROR·WARN·Exception 줄 (기본: 전체 기간)
#   mc grep <단어> [날짜]       단어(정규식) 찾기 (기본: 전체 기간)
#   mc bluemap [날짜] [-n N]    BlueMap 웹서버 로그 (기본: 오늘, 마지막 100줄)
#   mc mem                     서버 메모리와 마인크래프트 사용량
#   mc dates                   로그가 있는 날짜
#
# 날짜: today(오늘, 기본) · yesterday(어제) · 2026-11-30 · 11-30 · all(전체)
# IP 주소는 뒤 두 자리를 가린다(예: 203.0.x.x). 전부 보려면 MC_SHOW_IP=1 mc …
# 그날의 로그 = logs/<날짜>-N.log.gz(그날 끝난 로그, 번호 순) + 그날 마지막으로 쓰인 latest.log. 시간은 한국 시간.
set -euo pipefail
export TZ=Asia/Seoul
MC_DIR="${MC_DIR:-/home/harry/minecraft_server}"
LOGS="$MC_DIR/logs"
BLUEMAP="$MC_DIR/bluemap/logs/webserver.log"

die() { echo "mc: $*" >&2; exit 1; }
mask() { if [ "${MC_SHOW_IP:-0}" = 1 ]; then cat; else sed -E 's/\b([0-9]{1,3})\.([0-9]{1,3})\.[0-9]{1,3}\.[0-9]{1,3}\b/\1.\2.x.x/g'; fi; }

day() {  # day <word>: YYYY-MM-DD, or "all"
  case "${1:-today}" in
    today|오늘) date +%F ;;
    yesterday|어제) date -d yesterday +%F ;;
    all|전체) echo all ;;
    [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) echo "$1" ;;
    [0-9]*-[0-9]*) date -d "$(date +%Y)-$1" +%F 2>/dev/null || die "날짜를 모르겠습니다: $1" ;;
    *) die "날짜를 모르겠습니다: $1 (today, yesterday, 2026-11-30, 11-30, all)" ;;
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

days_for() { local d; d="$(day "$1")"; if [ "$d" = all ]; then all_days; else echo "$d"; fi; }

cat_day() {  # cat_day <day>: "<day> <line>" for every line of that day
  local d f
  for d in $(days_for "$1"); do
    for f in $(files "$d"); do zcat -f "$f" | sed "s/^/$d /"; done
  done
}

sessions() {  # sessions <day> [player]
  cat_day "$1" | grep -E ": (System chat: )?[A-Za-z0-9_]{2,16} (joined the game|left the game|lost connection: )" |
    { if [ -n "${2:-}" ]; then grep -iE " (System chat: )?$2 (joined|left|lost)"; else cat; fi; } |
    sed -E 's/^([0-9-]+) \[([0-9:]+)\].*: (System chat: )?([A-Za-z0-9_]+) (joined the game|left the game|lost connection: (.*))$/\1 \2  \4\t\5/' |
    sed -E 's/\tjoined the game$/\t입장/; s/\tleft the game$/\t퇴장/; s/\tlost connection: (.*)$/\t연결 끊김 (\1)/' |
    awk -F'\t' '{ printf "%-38s %s\n", $1, $2 }'
}

opt_n() {  # parse "[날짜] [-n N]" into DAY and N
  DAY="${DAY_DEFAULT:-today}" N="${N_DEFAULT:-0}"
  while [ $# -gt 0 ]; do
    case "$1" in -n) N="$2"; shift 2 ;; *) DAY="$1"; shift ;; esac
  done
}

cmd="${1:-log}"; shift || true
case "$cmd" in
  log|로그)
    opt_n "$@"
    out="$(for d in $(days_for "$DAY"); do for f in $(files "$d"); do echo "── $d ${f##*/}"; zcat -f "$f"; done; done)"
    [ -n "$out" ] || die "$(day "$DAY") 서버 로그가 없습니다 (mc dates)"
    if [ "$N" -gt 0 ]; then echo "$out" | tail -n "$N"; else echo "$out"; fi | mask ;;
  live|tail)
    tail -n 30 -F "$LOGS/latest.log" | mask ;;
  player|플레이어)
    [ -n "${1:-}" ] || die "이름을 주세요: mc player <이름> [날짜]"
    out="$(sessions "${2:-all}" "$1")"
    [ -n "$out" ] && echo "$out" || echo "$1: 입장·퇴장 기록이 없습니다 ($(day "${2:-all}"))" ;;
  join|접속)
    out="$(sessions "${1:-today}")"
    [ -n "$out" ] && echo "$out" || echo "입장·퇴장 기록이 없습니다 ($(day "${1:-today}"))" ;;
  online|온라인)
    zcat -f "$LOGS/latest.log" | { grep -E ": (System chat: )?[A-Za-z0-9_]{2,16} (joined the game|left the game)$" || true; } |
      sed -E 's/.*: (System chat: )?([A-Za-z0-9_]+) (joined|left) the game$/\2 \3/' |
      awk '{ s[$1] = $2 } END { n = 0; for (p in s) if (s[p] == "joined") { print p; n++ } if (!n) print "(접속 중인 플레이어 없음)" }' ;;
  error|에러)
    cat_day "${1:-all}" | grep -E "ERROR|WARN|Exception" | mask || echo "에러·경고가 없습니다 ($(day "${1:-all}"))" ;;
  grep|찾기)
    [ -n "${1:-}" ] || die "찾을 단어를 주세요: mc grep <단어> [날짜]"
    cat_day "${2:-all}" | grep -iE -- "$1" | mask || echo "'$1'가 없습니다 ($(day "${2:-all}"))" ;;
  bluemap|블루맵)
    N_DEFAULT=100 opt_n "$@"
    [ -f "$BLUEMAP" ] || die "BlueMap 로그가 없습니다: $BLUEMAP"
    d="$(day "$DAY")"
    { if [ "$d" = all ]; then cat "$BLUEMAP"; else grep -F "[$d " "$BLUEMAP" || true; fi; } |
      { if [ "$N" -gt 0 ]; then tail -n "$N"; else cat; fi; } | mask ;;
  mem|ram|메모리|램)
    free -h
    ps -C java -o pid=,rss=,etimes=,args= | awk '/\.jar/ {
      xmx = ""; if (match($0, /-Xmx[^ ]+/)) xmx = substr($0, RSTART + 4, RLENGTH - 4)
      printf "\n마인크래프트(java, pid %s): 사용 %.1f GiB%s, 실행 %d시간 %d분\n", $1, $2 / 1048576, (xmx ? " / 최대 힙 " xmx : ""), $3 / 3600, ($3 % 3600) / 60 }' ;;
  dates|날짜)
    all_days ;;
  help|-h|--help)
    sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//' ;;
  *)
    die "모르는 명령: $cmd (mc help)" ;;
esac
