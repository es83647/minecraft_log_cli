# 마인크래프트 로그 보기 (`mc`)

서버 호스트에서 도는 마인크래프트(Paper, `/home/harry/minecraft_server`, 최대 힙 8 GB)의 로그를 짧은 명령으로 보는 셸
스크립트. 코드: `mc.sh`(이 폴더), `~/.local/bin/mc` → `/home/harry/minecraft_log_cli/mc.sh` 심볼릭 링크(PATH).
이 폴더와 마인크래프트 서버 자체는 revachol 저장소 밖에 있다. 서버 운영 기록은 revachol `docs/operations/server-cluster.md`.

| 명령 | 하는 일 |
|---|---|
| `mc` / `mc log [날짜] [-n N]` | 그날 서버 로그 (마지막 N줄만) |
| `mc live` | 지금 쌓이는 로그를 실시간으로 (Ctrl+C) |
| `mc player <이름> [날짜]` | 그 플레이어의 입장·퇴장·연결 끊김 (기본: 전체 기간) |
| `mc join [날짜]` | 모든 플레이어의 입장·퇴장 (기본: 오늘) |
| `mc online` | 지금 접속 중인 플레이어 (`latest.log` 기준) |
| `mc error [날짜]` | ERROR·WARN·Exception 줄 (기본: 전체 기간) |
| `mc grep <단어> [날짜]` | 단어(정규식, 대소문자 무시) 찾기 (기본: 전체 기간) |
| `mc bluemap [날짜] [-n N]` | BlueMap 웹서버 로그 (기본: 오늘, 마지막 100줄) |
| `mc mem` | 서버 메모리, 마인크래프트 사용량·최대 힙·실행 시간 |
| `mc dates` | 로그가 있는 날짜 |
| `mc help` | 도움말 |

- 날짜: `today`(기본) · `yesterday` · `2026-11-30` · `11-30` · `all`. 시간은 한국 시간.
- 그날의 로그 = `logs/<날짜>-N.log.gz`(그날 끝난 로그, 번호 순) + 그날 마지막으로 쓰인 `latest.log`. 자정을 넘겨 이어진 로그는 끝난
  날짜 쪽에 들어간다.
- IP 주소는 뒤 두 자리를 가린다(예: `203.0.x.x`). 전부 보려면 `MC_SHOW_IP=1 mc …`.
- 다른 서버 폴더: `MC_DIR=/경로 mc …`.

설치·연결 정보(서버 바로가기 링크, PATH, Windows PowerShell의 `mc`, GitHub 저장소)는 [setup.md](setup.md).
변경 이력은 [changelog.md](changelog.md).
