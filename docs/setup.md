# 설치·연결 정보

`mc`가 어디에 있고 무엇으로 연결되는지. 폴더를 옮기거나, 다른 기기에서 쓰거나, GitHub에 올릴 때 이 문서를 본다.

## 위치

| 무엇 | 경로 |
|---|---|
| 스크립트 | `/home/harry/minecraft_log_cli/mc.sh` (실행 권한 `rwxrwxr-x`) |
| 문서 | `/home/harry/minecraft_log_cli/docs/` |
| 마인크래프트 서버 폴더 (읽기만 함) | `/home/harry/minecraft_server` (`MC_DIR`로 바꿀 수 있음) |
| 서버 로그 | `/home/harry/minecraft_server/logs/` (`latest.log`, `<날짜>-N.log.gz`) |
| BlueMap 로그 | `/home/harry/minecraft_server/bluemap/logs/webserver.log` |

서버 호스트 이름은 `revachol`(Tailscale로 접속, 사용자 `harry`).

## 서버 바로가기 링크

```sh
~/.local/bin/mc -> /home/harry/minecraft_log_cli/mc.sh   # 심볼릭 링크
```

- `~/.local/bin`은 `~/.bashrc`(`export PATH="$HOME/.local/bin:$PATH"`)와 `~/.profile`에서 PATH에 들어간다. 그래서 서버에
  로그인한 셸에서는 그냥 `mc`라고 치면 된다.
- 폴더를 옮기면 링크만 다시 건다:

  ```sh
  ln -sfn /새/경로/mc.sh ~/.local/bin/mc
  ls -la ~/.local/bin/mc   # 확인
  ```

- 원격 실행(`ssh revachol "명령"`)은 로그인 셸이 아니라 `~/.local/bin`이 PATH에 없다. 원격에서 부를 때는 링크의 전체 경로
  `/home/harry/.local/bin/mc`를 쓴다. 스크립트 경로 대신 링크를 부르면, 폴더를 옮겨도 링크만 고치면 된다.

## Windows PowerShell에서 (`mc`를 바로 치기)

Windows PC의 PowerShell 프로필(`$PROFILE`, 보통 `문서\WindowsPowerShell\Microsoft.PowerShell_profile.ps1`)에 `mc`
함수가 있다. 인자를 그대로 서버의 `mc`에 넘긴다.

```powershell
function mc {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8          # 한글 출력
    $quoted = ($args | ForEach-Object { "'" + ($_ -replace "'", "'\''") + "'" }) -join ' '
    $tty = if ([Console]::IsInputRedirected) { '-T' } else { '-t' }   # mc live를 Ctrl+C로 끝낼 수 있게
    ssh $tty revachol "/home/harry/.local/bin/mc $quoted"
}
```

- 필요한 것: `ssh revachol`이 키로 접속되어야 한다. Windows의 `~/.ssh/config`에 `Host revachol`(User `harry`, 그 키의
  IdentityFile)이 있다.
- 프로필을 바꾼 뒤 열려 있는 창에서는 `. $PROFILE`. 실행 정책이 RemoteSigned 이상이어야 프로필이 실행된다
  (`Get-ExecutionPolicy -List`로 확인).
- 사용 예: `mc`, `mc player`, `mc live`, `mc log -1 <이름>`, `mc 어제`, `mc help`.

## 저장소 (GitHub)

- 원격: `git@github.com:es83647/minecraft_log_cli.git` (공개, https://github.com/es83647/minecraft_log_cli), 기본 브랜치
  `main`. 서버의 저장소에 `origin`으로 걸려 있다.
- 객체 형식이 **SHA-256**이다(GitHub에서 저장소를 만들 때 고른 형식). 기본 형식(SHA-1)의 저장소와는 서로 push·pull이 안
  되므로, 새로 만들 때는 `git init --object-format=sha256`으로 만들거나 GitHub에서 clone한다(git 2.29 이상).
  2026-12-02에 SHA-1로 만들었던 서버의 처음 `.git`은 `~/backups/minecraft_log_cli-git-sha1-20261202/`에 두었다.
- 공개 저장소이므로 서버 주소·플레이어 이름·IP 같은 운영 정보는 문서에 적지 않는다. 로그 자체는 저장소에 넣지 않는다.

### 서버에서 push하는 키

서버는 GitHub **계정 키**로 push한다(es83647 계정의 Settings → SSH and GPG keys에 `revachol`로 등록, 2026-12-02).

| 무엇 | 값 |
|---|---|
| 비밀키 | `~/.ssh/id_ed25519_github` (권한 600, 패스프레이즈 없음) |
| 공개키 | `~/.ssh/id_ed25519_github.pub` (주석 `harry@revachol github es83647 2026-12-02`) |
| 설정 | `~/.ssh/config`의 `Host github.com` → `IdentityFile ~/.ssh/id_ed25519_github`, `IdentitiesOnly yes` |

```sh
Host github.com
    HostName github.com
    User git
    IdentityFile ~/.ssh/id_ed25519_github
    IdentitiesOnly yes
```

- 계정 키라서 이 키 하나로 es83647의 모든 저장소에 쓸 수 있다(서버의 `~/revachol`도 이 키로 push한다).
- 확인: `ssh -T git@github.com` → `Hi es83647! You've successfully authenticated, but GitHub does not provide shell access.`
- 패스프레이즈가 없으므로 이 파일이 새면 계정의 저장소가 위험하다. 걸고 싶으면 `ssh-keygen -p -f ~/.ssh/id_ed25519_github`
  (그 뒤에는 push할 때마다 묻는다. 한 번만 입력하려면 `keychain`이나 `ssh-agent`를 쓴다).
- 예전 키 `~/.ssh/id_ed25519_revachol`(패스프레이즈 있음)은 **`es83647/revachol` 저장소의 Deploy key**다. Deploy key는 등록된
  저장소 하나에만 쓸 수 있어서, 이 키로 minecraft_log_cli에 push하면
  `ERROR: Permission to es83647/minecraft_log_cli.git denied to deploy key`로 거절된다(`ssh -T`가 `Hi es83647/revachol!`라고
  나오면 이 키가 쓰이고 있는 것). 지금은 쓰지 않는다. 바꾸기 전의 `~/.ssh/config`는 `~/backups/ssh-config-20261202.bak`.

### 키를 새로 만들 때

```sh
ssh-keygen -t ed25519 -C "harry@revachol github es83647" -f ~/.ssh/id_ed25519_github
cat ~/.ssh/id_ed25519_github.pub      # 이 한 줄을 https://github.com/settings/ssh/new 에 붙여 넣는다 (비밀키는 절대 붙여 넣지 않는다)
ssh -T git@github.com                 # Hi es83647! … 확인
```

### 서버 밖(Windows PC)에서 push할 때

Git for Windows의 ssh 대신 Windows OpenSSH와 그 PC의 GitHub 키를 쓰게 한다:

```powershell
$env:GIT_SSH_COMMAND = "C:/Windows/System32/OpenSSH/ssh.exe -i C:/Users/<사용자>/.ssh/<GitHub 키> -o IdentitiesOnly=yes"
git clone git@github.com:es83647/minecraft_log_cli.git
```

### 이후의 일상 작업 (서버에서)

```sh
cd ~/minecraft_log_cli
git add -A && git commit -m "변경 내용"
git push
```
