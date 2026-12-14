# 마인크래프트 로그 보기 (`mc`)

서버 호스트에서 도는 마인크래프트(Paper, `/home/harry/minecraft_server`, 최대 힙 8 GB)의 로그를 짧은 명령으로 보는 셸
스크립트. 코드: `mc.sh`(이 폴더), `~/.local/bin/mc` → `/home/harry/minecraft_log_cli/mc.sh` 심볼릭 링크(PATH).
이 폴더와 마인크래프트 서버 자체는 revachol 저장소 밖에 있다. 서버 운영 기록은 revachol `docs/operations/server-cluster.md`.

| 명령 | 하는 일 |
|---|---|
| `mc [날짜] [단어] [-n N]` | 모든 플레이어의 접속 기록 (기본: 오늘)과 지금 접속 중인 플레이어 |
| `mc log [날짜] [단어] [-n N] [-all]` | 그날 서버 로그 (기본: 오늘). 부팅·종료·플러그인 기록은 줄여서 |
| `mc log -b [날짜] [단어] [-n N]` | BlueMap 웹서버 로그 (기본: 오늘, 마지막 100줄). 플레이어가 게임에 접속했던 IP면 `(이름)`을 붙인다. `mc -b …`도 된다 |
| `mc live [단어] [-all]` | 지금 쌓이는 로그를 실시간으로 (Ctrl+C) |
| `mc player` | 접속했던 모든 플레이어 (최근에 들어온 순, 마지막 입장 시각·입장 횟수). 지금 접속 중인 플레이어는 `mc` 끝에 나온다 |
| `mc player <이름> [날짜] [단어]` | 그 플레이어의 접속 기록: 입장·퇴장 시각, 머문 시간, 합계 (기본: 전체 기간) |
| `mc error [날짜] [단어]` | ERROR·WARN·Exception 줄 (기본: 전체 기간) |
| `mc grep <단어> [날짜]` | 모든 줄에서 단어 찾기 (기본: 전체 기간, `mc log all <단어> -all`과 같음) |
| `mc mem` | 서버 메모리, 마인크래프트 사용량·최대 힙·실행 시간 |
| `mc dates` | 로그가 있는 날짜 |
| `mc help` | 도움말 (명령·인자·옵션) |

- 날짜: `today`·`0`(오늘, 기본) · `yesterday`·`-1`(어제) · `-2`(그제) … · `1`(어제~오늘) · `2`(그제~오늘) … ·
  `2026-11-30` · `11-30` · `all`(전체). 시간은 한국 시간.
- 단어: 날짜가 아닌 말은 찾을 단어(정규식, 대소문자 무시)로 읽어 모든 명령에 붙일 수 있다. 인자 순서는 상관없다.
  예) `mc 2 Ste`(접속 기록), `mc log yesterday Steve`, `mc log -1 Alex`. 숫자만 있는 단어는 날짜로 읽히므로
  `mc grep 100`. 명령 이름이 아닌 말은 모두 단어가 되므로 `mc lgo`처럼 잘못 친 명령은 오늘 접속 기록에서 `lgo`를 찾는다.
- 플레이어 변수: `%a` 로그에 나온 모든 플레이어, `%p` 가장 최근에 들어온 플레이어. 이름 자리에도 단어 자리에도 쓴다
  (`mc player %p`, `mc player %a 1`, `mc log -1 %a`). 리눅스 셸에서 `$`는 셸 변수로 바뀌어 버리고, `%`는 `fg %1`처럼
  "이름 붙은 대상"을 가리킬 때 쓰며 셸·PowerShell 모두 그대로 넘긴다.
  (`@`는 PowerShell에서 splatting 기호라 쓰지 않는다.)
- 옵션: `-n N` 마지막 N줄만(`mc`·`mc player`는 마지막 N번 접속) · `-all` 줄이지 않은 전체 로그 · `-b` BlueMap 웹서버 로그 ·
  `-ip` IP 주소 전부 보기 · `-nc` 색 없이.
- 색: 화면(터미널)으로 볼 때만 칠한다. 스레드 표시(`[Server thread/INFO]`)는 흐리게, ERROR 빨강, WARN 노랑, 입장 연파랑, 퇴장 연빨강, 채팅 청록, 명령 자주, 찾은
  단어는 반전. 파일이나 다른 명령으로 넘기면(`mc log > a.txt`, `mc log | less`) 색이 빠진다. `NO_COLOR=1`도 따른다.
- 날짜가 바뀌면 한 줄을 띄운다.
- `mc log`와 `mc live`는 기본으로 서버 부팅(`Running Java` ~ `Done`)·종료(`Stopping server` ~ 파일 끝)를 한 줄 표시로
  줄이고, 플러그인 로딩·목록·자동 업데이트(AutoUpdatePlugins)·백업(PotatoSack)·BlueMap 로딩·Paper 버전 확인 줄을
  숨긴다. 찾는 단어가 숨긴 줄에만 있으면 그 줄 수를 알려 준다. `mc error`, `mc grep`은 숨기지 않는다.
- BlueMap 로그의 `(이름)`: 서버 로그의 `이름[/IP:포트] logged in` 줄에서 플레이어별 IP를 모아(볼 때마다 새로 계산, 따로 저장하지
  않음) 같은 IP의 요청에 붙인다. 한 IP를 여러 명이 썼으면 `(A,B)`. 이름으로도 찾을 수 있다(`mc -b Alex`). 지도 요청은
  Cloudflare 터널(cloudflared → `127.0.0.1:8100`)로 들어오므로, BlueMap `plugins/BlueMap/webserver.conf`의 `log.format`을
  `%2$s …`(X-Forwarded-For의 맨 왼쪽 주소, 없으면 연결 주소)로, `log.append`를 `true`(재시작해도 이어 쓰기)로 둔다
  (2026-12-14 변경, 원본 `webserver.conf.bak-20261214`). X-Forwarded-For는 8100 포트로 직접 접속하면 꾸밀 수 있어
  참고용이다. 같은 IP(같은 집 Wi-Fi 등)로 게임과 지도를 볼 때만 이름이 붙는다.
- IP 주소는 뒤 두 자리를 가린다(예: `203.0.x.x`). 전부 보려면 `-ip` 옵션 (예전 방식 `MC_SHOW_IP=1 mc …`도 된다: 그 명령에만
  환경 변수를 주는 셸 문법).
- 다른 서버 폴더: `MC_DIR=/경로 mc …`.

설치·연결 정보(서버 바로가기 링크, PATH, Windows PowerShell의 `mc`, GitHub 저장소)는 [setup.md](setup.md).
변경 이력은 [changelog.md](changelog.md).
