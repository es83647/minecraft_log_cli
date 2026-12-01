# 변경 이력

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
