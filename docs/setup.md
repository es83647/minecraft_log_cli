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
- 사용 예: `mc online`, `mc live`, `mc player <이름>`, `mc join 어제`, `mc help`.

## 저장소 (GitHub)

- 원격: `git@github.com:es83647/minecraft_log_cli.git` (공개, https://github.com/es83647/minecraft_log_cli), 기본 브랜치
  `main`. 서버의 저장소에 `origin`으로 걸려 있다.
- 객체 형식이 **SHA-256**이다(GitHub에서 저장소를 만들 때 고른 형식). 기본 형식(SHA-1)의 저장소와는 서로 push·pull이 안
  되므로, 새로 만들 때는 `git init --object-format=sha256`으로 만들거나 GitHub에서 clone한다(git 2.29 이상).
  2026-12-02에 SHA-1로 만들었던 서버의 처음 `.git`은 `~/backups/minecraft_log_cli-git-sha1-20261202/`에 두었다.
- 공개 저장소이므로 서버 주소·플레이어 이름·IP 같은 운영 정보는 문서에 적지 않는다. 로그 자체는 저장소에 넣지 않는다.
- 서버의 키가 등록되기 전에는 Windows PC에서 push한다. Git for Windows의 ssh 대신 Windows OpenSSH와 GitHub 키를 쓰게 한다:

  ```powershell
  $env:GIT_SSH_COMMAND = "C:/Windows/System32/OpenSSH/ssh.exe -i C:/Users/<사용자>/.ssh/<GitHub 키> -o IdentitiesOnly=yes"
  git clone revachol:minecraft_log_cli
  cd minecraft_log_cli
  git push git@github.com:es83647/minecraft_log_cli.git main
  ```

### 서버에서 직접 push하기

서버의 GitHub 키는 `~/.ssh/id_ed25519_revachol`이고 `~/.ssh/config`의 `Host github.com`이 이 키를 쓴다. 2026-12-02
현재 이 키는 GitHub 계정에 등록되어 있지 않아 `git@github.com: Permission denied (publickey).`로 거절된다.
아래 둘 중 한 가지로 키를 등록하면 서버에서 바로 push할 수 있다(같은 키를 쓰는 `~/revachol`의 push도 함께 된다).

**A. GitHub CLI(`gh`)로 (권장)**

1. 설치 (sudo 비밀번호 필요, 한 번만). GitHub 공식 패키지 저장소에서 최신판을 받는다:

   ```sh
   (type -p wget >/dev/null || (sudo apt update && sudo apt install wget -y)) \
     && sudo mkdir -p -m 755 /etc/apt/keyrings \
     && out=$(mktemp) && wget -nv -O"$out" https://cli.github.com/packages/githubcli-archive-keyring.gpg \
     && cat "$out" | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null \
     && sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
     && sudo mkdir -p -m 755 /etc/apt/sources.list.d \
     && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
        | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null \
     && sudo apt update && sudo apt install gh -y
   gh --version
   ```

   간단히 Ubuntu 기본 패키지로 설치해도 된다(버전이 조금 오래됨, Ubuntu 26.04는 2.46.0): `sudo apt install gh`.

2. 로그인하면서 서버 키를 계정에 등록:

   ```sh
   gh auth login
   ```

   - `Where do you use GitHub?` → `GitHub.com`
   - `What is your preferred protocol for Git operations on this host?` → `SSH`
   - `Upload your SSH public key to your GitHub account?` → `/home/harry/.ssh/id_ed25519_revachol.pub` (키 제목은 예: `revachol`)
   - `How would you like to authenticate GitHub CLI?` → `Login with a web browser`
   - 화면의 8자리 코드를 PC 브라우저의 https://github.com/login/device 에 넣고 es83647로 승인한다.

3. 확인:

   ```sh
   ssh -T git@github.com    # Hi es83647! You've successfully authenticated, ... 가 나오면 성공
   gh auth status
   ```

4. push (저장소는 GitHub에 이미 있다):

   ```sh
   cd ~/minecraft_log_cli
   git push -u origin main
   ```

**B. 웹에서 키를 직접 등록**

1. 서버에서 공개키를 출력: `cat ~/.ssh/id_ed25519_revachol.pub` (`ssh-ed25519 …` 한 줄. 비밀키 `id_ed25519_revachol`은 절대
   붙여 넣지 않는다).
2. GitHub → Settings → SSH and GPG keys → New SSH key에 붙여 넣고 저장(Key type: Authentication Key).
3. 서버에서 `ssh -T git@github.com`으로 확인한 뒤 `cd ~/minecraft_log_cli && git push -u origin main`.

이 저장소에만 쓰게 하려면 2번 대신 저장소의 Settings → Deploy keys → Add deploy key에 넣고 `Allow write access`를 켠다
(이때 `~/revachol`의 push는 따로 등록해야 한다).

### 이후의 일상 작업

```sh
cd ~/minecraft_log_cli
git add -A && git commit -m "변경 내용"
git push
```
