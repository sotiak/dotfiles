# WSL の再構築

NixOS-WSL を `e14-wsl` として作り直し、WSL のユーザを `sotiak` にする手順。

- WSL のユーザ: `sotiak`（`/home/sotiak`）
- ホスト名: `e14-wsl`
- Home Manager プロファイル: `sotiak@e14-wsl`
- Windows のユーザ: `sk736` のまま（変更しない）
- macOS のユーザ: `sk` のまま（`sk@mbp-a2159`）

既存の WSL は削除する。必要なデータは先にバックアップする。

## 1. バックアップ

WSL 側で必要なものを Windows 側へ退避する。`sk736` は現在の Windows ユーザ名に読み替える。

```bash
mkdir -p /mnt/c/Users/sk736/backup/e14-wsl
cp -a ~/.config/sops/age/keys.txt /mnt/c/Users/sk736/backup/e14-wsl/age-keys.txt
cp -a ~/.config/gh/hosts.yml /mnt/c/Users/sk736/backup/e14-wsl/gh-hosts.yml
cp -a ~/.ssh /mnt/c/Users/sk736/backup/e14-wsl/ssh
```

- `~/repositories` や `~/src` の未コミット変更があれば、tar などで退避する。
- `~/.local/share/gnupg` の秘密鍵は WSL には置いていない（Windows 側 GnuPG / YubiKey）。公開鍵はリポジトリから復元できる。
- `~/.paseo` を残したい場合は退避する。
- Docker の volume を残したい場合は別途バックアップする。
- `/mnt/c` 配下のファイルは削除されない。

## 2. 既存ディストリビューションのエクスポートと削除

PowerShell で現在のディストリビューション名を確認する。

```powershell
wsl.exe --list --verbose
```

`<OLD_DISTRO>` を実際の名前に置き換えて、エクスポートしてから削除する。

```powershell
wsl.exe --shutdown
wsl.exe --export <OLD_DISTRO> D:\wsl-backup\e14-wsl-old.tar
wsl.exe --unregister <OLD_DISTRO>
```

`--unregister` は WSL のファイルシステムを削除する。エクスポートが成功したことを確認してから実行する。

## 3. NixOS-WSL のインストール

[最新リリース](https://github.com/nix-community/NixOS-WSL/releases/latest)から `nixos.wsl` をダウンロードする。

WSL 2.4.4 以降なら、PowerShell でそのままインストールできる。

```powershell
wsl.exe --install --from-file .\nixos.wsl --name e14-wsl --location D:\WSL\e14-wsl
```

古い WSL の場合は import する。

```powershell
wsl.exe --import e14-wsl D:\WSL\e14-wsl .\nixos.wsl --version 2
```

インストール後、WSL に入る。

```powershell
wsl.exe -d e14-wsl
```

## 4. 最初の NixOS 設定

初回は `nixos` ユーザで入る。まずパスワードを設定し、チャンネルを更新する。

```bash
passwd
sudo nix-channel --update
```

リポジトリを clone する。`git` が入っていない場合は `nix-shell` で用意する。

```bash
nix-shell -p git --run 'git clone https://github.com/sotiak/dotfiles ~/dotfiles'
cd ~/dotfiles
```

NixOS を構成する。`sotiak` ユーザ、ホスト名、WSL の既定ユーザ、paseo、Tailscale などがこの時点で入る。

```bash
sudo nixos-rebuild switch --flake .#e14-wsl --accept-flake-config
```

flakes が無効だと言われた場合は、一度 `/etc/nixos/configuration.nix` に次を足して `sudo nixos-rebuild switch` してから、上のコマンドをやり直す。

```nix
nix.settings.experimental-features = [ "nix-command" "flakes" ];
```

## 5. ユーザ sotiak と Home Manager

`sotiak` のパスワードを設定し、WSL を再起動して既定ユーザを切り替える。

```bash
sudo passwd sotiak
```

PowerShell:

```powershell
wsl.exe --terminate e14-wsl
wsl.exe -d e14-wsl
```

WSL 側:

```bash
whoami   # sotiak
hostname # e14-wsl
```

リポジトリを `sotiak` のホームへ移す。`nixos` のホームに clone した場合:

```bash
sudo mv /home/nixos/dotfiles /home/sotiak/dotfiles
sudo chown -R sotiak:users /home/sotiak/dotfiles
```

Home Manager を適用する。初回は `home-manager` コマンドを `nix-shell` で用意する。

```bash
cd ~/dotfiles
nix-shell -p home-manager --run \
  'home-manager switch --flake .#sotiak@e14-wsl --accept-flake-config'
```

以降は HM のプロファイルに入った `home-manager` で切り替えられる。

### Agent Skills

`agent-browser` の skill は HM がパッケージ同梱のものをリンクする。手動で `skills add agent-browser` はしない。

`modern-web-guidance` は `skills` CLI でグローバルに入れる。`skills` 自体は llm-agents.nix から HM に入る。

```bash
skills add GoogleChrome/modern-web-guidance \
  -g -a claude-code codex opencode -s modern-web-guidance -y

skills update modern-web-guidance -g
```

グローバルの lock は `~/.local/state/skills/.skill-lock.json`。stable な mattpocock / natural-japanese / security-audit は HM 管理なので、`skills update -g` でまとめて更新せず、対象を指定する。

## 6. 秘密情報と認証の復元

```bash
mkdir -p ~/.config/sops/age
install -m 600 /mnt/c/Users/sk736/backup/e14-wsl/age-keys.txt ~/.config/sops/age/keys.txt

mkdir -p ~/.ssh
chmod 700 ~/.ssh
cp -a /mnt/c/Users/sk736/backup/e14-wsl/ssh/. ~/.ssh/
chmod 600 ~/.ssh/id_* 2>/dev/null || true
```

GitHub はトークンをコピーせず、再ログインするのが安全。

```bash
gh auth login -h github.com -p https -w
gh auth status
```

SOPS の age 鍵は既存のものを戻す。新しく作り直すと `home-infra/.sops.yaml` の登録と再暗号化が必要になる。

`home-infra` は新しいホームにはないので、必要なら clone する。

```bash
mkdir -p ~/repositories/github.com/sotiak
git clone https://github.com/sotiak/home-infra \
  ~/repositories/github.com/sotiak/home-infra

cd ~/repositories/github.com/sotiak/home-infra
sops --decrypt secrets/example.yaml
```

Tailscale は再認証する。

```bash
sudo tailscale up
tailscale status
```

Git 署名は Windows 側 GnuPG を使う。HM が `config/git` をリンクした後で確認する。

```bash
git config --show-origin --get gpg.program
git config --show-origin --get user.signingkey
```

`~/.paseo` を退避した場合は `~/.paseo` に戻す。paseo はシステムサービスとして動く。

```bash
systemctl status paseo
```

## 7. 確認

```bash
whoami                  # sotiak
hostname                # e14-wsl
echo "$HOME"            # /home/sotiak
nixos-version
sudo nixos-rebuild switch --flake ~/dotfiles#e14-wsl --accept-flake-config
home-manager generations
git -C ~/dotfiles status
```

PowerShell 側:

```powershell
wsl.exe --list --verbose
```

`e14-wsl` が Version 2 で動いていればよい。

## 8. Windows 側

Windows のユーザは `sk736` のまま。`config/zsh/wsl.zsh` は `%USERPROFILE%` を実行時に解決するので、パスを書き換える必要はない。

必要なら既定のディストリビューションにする。

```powershell
wsl.exe --set-default e14-wsl
```

Windows 側の dotfiles は従来どおり mise で適用する。

```powershell
cd <Windows 側の dotfiles>
mise bootstrap --only dotfiles
```

## 9. 失敗したとき

エクスポートした tar から元のディストリビューションに戻せる。

```powershell
wsl.exe --unregister e14-wsl
wsl.exe --import <OLD_DISTRO> D:\WSL\<OLD_DISTRO> D:\wsl-backup\e14-wsl-old.tar --version 2
wsl.exe --set-default <OLD_DISTRO>
```

新しい環境を確認できるまで、エクスポートした tar は消さない。

## 注意

- このリポジトリの WSL 側は `sotiak` 前提。`sk` に戻す場合は `users.users`, `home.username`, `homeConfigurations`, CI を戻す。
- macOS は `sk` のまま。macOS のプロファイルは `sk@mbp-a2159`。
- Windows のユーザ名 `sk736` は変更しない。変更する場合は `%USERPROFILE%` に依存しない設定を確認する。
- Nix store は引き継がれない。初回の switch はダウンロードに時間がかかる。
- 古い WSL のホームは自動では移行されない。必要なものはバックアップから戻す。
