# 변경 이력

## 2026-12-14 (2)

### 변경 — `mc`는 접속 기록, 서버 로그는 `mc log`

- `mc [날짜] [단어]`가 예전 `mc join`처럼 모든 플레이어의 접속 기록을 보여 주고, 끝에 지금 접속 중인 플레이어를 붙인다.
  `mc join`은 없앰.
- `mc player list`를 `mc player`로 옮김(접속했던 모든 플레이어). 지금 접속 중인 플레이어는 `mc` 끝에서 본다.
- 서버 로그는 다시 `mc log [날짜] [단어] [옵션]`으로. BlueMap 로그는 `mc log -b …`(`mc -b …`도 된다).

### 추가 — BlueMap 로그에 플레이어 이름

- `mc -b`: 요청 IP가 플레이어가 게임에 접속했던 IP면 IP 뒤에 `(이름)`을 붙인다. IP 목록은 서버 로그의 `logged in` 줄에서
  볼 때마다 모은다.
- BlueMap 설정(`plugins/BlueMap/webserver.conf`, 이 저장소 밖): 터널을 거친 요청이 `127.0.0.1`로만 찍혀서 `log.format`을
  `%1$s`(연결 주소) → `%2$s`(X-Forwarded-For 주소)로, 재시작 때마다 로그를 덮어쓰던 `log.append`를 `true`로 바꿈.
  `bluemap reload`(또는 서버 재시작) 뒤부터 적용.

## 2026-12-14

### 변경 — 명령 정리, 숫자 날짜, 모든 명령에 찾을 단어

- `mc log`를 없애고 `mc [날짜] [단어]`로 합침. `mc online`을 없애고 이름 없는 `mc player`가 접속 중인 플레이어를 보여
  준다. `mc bluemap`을 없애고 `mc -b [날짜]`로 바꿈.
- 숫자 날짜: `0` 오늘, `-1` 어제, `-2` 그제 …, `1` 어제~오늘, `2` 그제~오늘 ….
- 날짜가 아닌 인자는 찾을 단어(정규식, 대소문자 무시)로 모든 명령에 붙일 수 있다 (`mc -1 Alex`, `mc join 2 Ste`).
  인자 순서는 상관없다. `mc grep`은 남겨 둠(첫 인자를 늘 단어로 읽으므로 숫자 찾기용).
- `mc`·`mc live`는 서버 부팅·종료를 한 줄 표시로 줄이고 플러그인 관리 줄(로딩·목록·자동 업데이트·백업·BlueMap 로딩·Paper
  버전 확인)을 숨긴다. 전부 보려면 `-all`.
- `-n N`을 player·join·error·grep에도 쓸 수 있게 함. `mc help`에 인자·옵션 설명을 붙임.

### 변경 — 접속 기록 개편, 플레이어 변수, 색, 날짜 사이 빈 줄

- `mc player <이름>`·`mc join`: 한 번 접속을 한 줄로(입장 시각 → 퇴장 시각, 머문 시간). 날짜(요일)별로 묶고 끝에 플레이어별
  합계. 자정을 넘긴 접속도 퇴장 시각을 찾아 붙이고, `Disconnected`가 아닌 끊김 이유와 서버 종료로 나간 경우를 표시.
  `mc player`(이름 없이)는 접속 중인 플레이어와 들어온 시각·접속 시간을 보여 준다.
- `mc player list`: 접속했던 모든 플레이어 이름, 최근에 들어온 순으로 마지막 입장 시각과 입장 횟수.
- 플레이어 변수 `%a`(로그에 나온 모든 플레이어), `%p`(가장 최근에 들어온 플레이어).
- 터미널에서 색: 스레드 표시 흐리게, ERROR·WARN, 입장·퇴장, 채팅, 명령, 찾은 단어. `-nc`로 끈다.
- 모든 로그에서 날짜가 바뀌면 빈 줄 하나.
- `-ip` 옵션: IP 주소 전부 보기 (`MC_SHOW_IP=1`과 같음).

### 수정 — `mc player <이름> <날짜>` exit 1

- 그날 기록이 없으면 `grep` + `pipefail`로 아무 말 없이 exit 1로 끝나던 문제를 고침.

## 2026-12-02

### 변경 — 서버에서 GitHub 계정 키로 push

- 서버의 예전 키(`id_ed25519_revachol`)는 `es83647/revachol`의 Deploy key라 이 저장소 push가
  `denied to deploy key`로 거절됐다. 새 계정 키 `~/.ssh/id_ed25519_github`를 만들어 es83647 계정에 등록하고
  `~/.ssh/config`의 `Host github.com`이 이 키를 쓰게 함. [setup.md](setup.md)의 GitHub 절을 이 구성으로 다시 씀.

### 추가 — git 저장소, 설치·연결 문서

- 이 폴더를 git 저장소로 만들어 GitHub `es83647/minecraft_log_cli`(공개, SHA-256 형식)에 올림. GitHub에서 만든
  첫 커밋(`README.md`) 위에 이어 붙였고, 루트 `README.md`는 docs로 안내하는 짧은 소개로 바꿈.
- [setup.md](setup.md): 서버 바로가기 링크(`~/.local/bin/mc`), PATH 설정 위치, 원격 실행 시 전체 경로, Windows
  PowerShell의 `mc` 함수, GitHub CLI 설치와 서버에서 직접 push하는 방법.
- 공개 저장소에 맞게 문서·주석에서 서버 주소, 플레이어 이름, 서버 공인 IP 앞자리 예시를 뺌.
- Windows PowerShell의 `mc` 함수가 스크립트 대신 링크(`/home/harry/.local/bin/mc`)를 부르도록 바꿈. 폴더를 옮겨도
  링크만 고치면 된다.

## 2026-12-01

### 수정 — `mc online` exit 1

- 접속 기록이 없을 때 출력은 맞지만 `grep` + `pipefail`로 exit 1로 끝나던 문제를 고침.

### 이동 — revachol 저장소에서 이 폴더로

- `apps/minecraft/mc.sh`(revachol)와 `docs/minecraft/`를 이 폴더로 옮김. `~/.local/bin/mc`는 이 폴더의 `mc.sh`를 가리킨다.
- 이전 이력은 revachol git 로그 `3718b93`, `f3ec4a5`, `e8b2a8a` 참조.

### 정리 — 로컬 모델 해석 중단

- 2026-11-30에는 로컬 모델(Qwen3-4B, llama.cpp)이 한국어 요청을 해석했으나, 이 서버 CPU에서 첫 응답이 2~3분 걸려
  모델을 지우고 이 스크립트 방식으로 바꿨다.
