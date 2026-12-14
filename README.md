# minecraft_log_cli

마인크래프트 서버(Paper) 로그를 짧은 명령 `mc`로 보는 셸 스크립트.

```sh
mc              # 오늘 접속 기록과 지금 접속 중인 플레이어
mc log          # 오늘 서버 로그 (부팅·플러그인 기록은 줄여서)
mc log -1 Steve # 어제 로그에서 Steve 찾기
mc live         # 실시간 로그 (Ctrl+C)
mc player       # 접속했던 모든 플레이어
mc player %p    # 가장 최근 플레이어의 접속 기록
mc help         # 모든 명령·옵션
```

- 사용법: [docs/README.md](docs/README.md)
- 설치·연결(서버 바로가기 링크, Windows PowerShell, GitHub): [docs/setup.md](docs/setup.md)
- 변경 이력: [docs/changelog.md](docs/changelog.md)
