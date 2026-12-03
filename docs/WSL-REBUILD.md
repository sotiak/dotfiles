# WSL の再構築

Ubuntu 26.04 の WSL を `e14-wsl` として作り直し、Nix + Home Manager で dotfiles を適用する手順。

- WSL のディストリビューション: `Ubuntu-26.04`
- ホスト名: `e14-wsl`
- ユーザー: `sotiak`（`/home/sotiak`）
- Home Manager プロファイル: `sotiak@e14-wsl`
- Windows のユーザー: `sk736` のまま（変更しない）

OS の設定は Nix で管理しない。Tailscale、Docker、zsh などは Ubuntu に手動で入れる。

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

`<DISTRO>` を実際の名前に置き換えて、エクスポートしてから削除する。

```powershell
wsl.exe --shutdown
wsl.exe --export <DISTRO> D:\wsl-backup\ubuntu-26.04-old.tar
wsl.exe --unregister <DISTRO>
```

`--unregister` は WSL のファイルシステムを削除する。エクスポートが成功したことを確認してから実行する。

## 3. Ubuntu のインストール

```powershell
wsl.exe --list --online
wsl.exe --install --distribution Ubuntu-26.04 --location D:\WSL\Ubuntu-26.04
```

初回起動のプロンプトでユーザー名に `sotiak`、任意のパスワードを設定する。ディストリビューション名は `Ubuntu-26.04` のまま。

WSL 内で `/etc/wsl.conf` を設定する。

```bash
sudo tee /etc/wsl.conf >/dev/null <<'EOF'
[boot]
systemd=true

[interop]
appendWindowsPath=false

[user]
default=sotiak

[network]
hostname=e14-wsl
EOF
```

PowerShell で WSL を再起動し、ユーザーとホスト名を確認する。

```powershell
wsl.exe --shutdown
wsl.exe --distribution Ubuntu-26.04
```

```bash
whoami    # sotiak
hostname  # e14-wsl
```

## 4. OS パッケージ

```bash
sudo apt update
sudo apt install -y zsh openssh-server curl
chsh -s /usr/bin/zsh
```

Tailscale を入れる。認証は「秘密情報と認証の復元」の節で行う。

```bash
curl -fsSL https://tailscale.com/install.sh | sh
```

WSL の eth0 の MTU は 1280 まで下がることがある。tailscale0 の MTU を下げないと、大きなパケットが破棄されて通信が止まる。

```bash
sudo ip link set tailscale0 mtu 1200
```

再起動後も反映するなら systemd の unit にする。

```ini
# /etc/systemd/system/tailscale-mtu.service
[Unit]
Description=Lower tailscale0 MTU for WSL
After=tailscaled.service
Requires=tailscaled.service

[Service]
Type=oneshot
ExecStart=/usr/sbin/ip link set tailscale0 mtu 1200

[Install]
WantedBy=multi-user.target
```

```bash
sudo systemctl enable --now tailscale-mtu.service
```

Docker を入れる。

```bash
sudo apt install -y docker.io
sudo usermod -aG docker sotiak
```

タイムゾーンを合わせる。

```bash
sudo timedatectl set-timezone Asia/Tokyo
```

## 5. Nix

Determinate Nix を入れる。

```bash
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
```

シェルを開き直して `nix --version` を確認する。

Cachix を使うため、trusted users と flake の `nixConfig` の自動受け入れを設定する。Determinate Nix の `/etc/nix/nix.conf` は `/etc/nix/nix.custom.conf` を読み込む。

```bash
sudo tee /etc/nix/nix.custom.conf >/dev/null <<'EOF'
trusted-users = root sotiak
accept-flake-config = true
EOF
sudo systemctl restart nix-daemon
```

`accept-flake-config = true` により、substituters は flake の `nixConfig` が設定し、Nix のコマンドに `--accept-flake-config` を付ける必要はない。

## 6. dotfiles と Home Manager

```bash
nix shell nixpkgs#git -c git clone https://github.com/sotiak/dotfiles ~/dotfiles
cd ~/dotfiles
nix run github:nix-community/home-manager -- switch --flake .#sotiak@e14-wsl
```

`home-manager` コマンドは HM のプロファイルに入る（`programs.home-manager.enable`）。2 回目以降は `home-manager` コマンドを使う。

```bash
home-manager switch --flake ~/dotfiles#sotiak@e14-wsl
```

### ユーザーサービス

HM は次の主な systemd ユーザーサービスを入れる。

- `dsh-web`: DeepSeek Harness の Web サーバー
- `paseo`: AI コーディングエージェントのデーモン。状態は `~/.paseo` に置く
- `opencode-telemetry`: OpenCode の利用統計を送るタイマー

```bash
systemctl --user status dsh-web paseo opencode-telemetry.timer
```

`~/.paseo` を退避した場合は、`systemctl --user stop paseo` で止めてから戻し、`systemctl --user start paseo` で再開する。

### Agent Skills

グローバルの skill は HM がまとめて入れる。

- mattpocock / natural-japanese / security-audit
- modern-web-guidance
- agent-browser（CLI パッケージ同梱の stub）

WSL では `.agents/skills` に加えて OpenCode の skill ディレクトリにも同期する。手動の `skills add -g` は不要。`skills` CLI はプロジェクト単位の skill にだけ使う（`-g` を付けない）。

更新は `nix flake update`（または update-flake-lock の PR）で行う。

## 7. 秘密情報と認証の復元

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

Tailscale を認証する。

```bash
sudo tailscale up
tailscale status
```

ここで DSH Web GUI が待ち受ける IP を確認する。`dsh-web` はこの IP に bind するので、変わったら `nix/hosts/e14-wsl/dsh.nix` の `webAddress` を更新する。

```bash
tailscale ip -4
```

詳細は [WSL.md](WSL.md) の「DSH Web GUI を Tailscale IP で見る」。

Git 署名は Windows 側 GnuPG を使う。HM が `config/git` をリンクした後で確認する。

```bash
git config --show-origin --get gpg.program
git config --show-origin --get user.signingkey
```

## 8. 確認

```bash
whoami                  # sotiak
hostname                # e14-wsl
echo "$HOME"            # /home/sotiak
home-manager generations
systemctl --user status dsh-web paseo
git -C ~/dotfiles status
```

PowerShell 側:

```powershell
wsl.exe --list --verbose
```

`Ubuntu-26.04` が Version 2 で動いていればよい。

## 9. Windows 側

Windows のユーザは `sk736` のまま。`config/zsh/wsl.zsh` は `%USERPROFILE%` を実行時に解決するので、パスを書き換える必要はない。

必要なら既定のディストリビューションにする。

```powershell
wsl.exe --set-default Ubuntu-26.04
```

Windows 側の dotfiles は従来どおり mise で適用する。

```powershell
cd <Windows 側の dotfiles>
mise bootstrap --only dotfiles
```

## 10. 失敗したとき

エクスポートした tar から元のディストリビューションに戻せる。

```powershell
wsl.exe --unregister Ubuntu-26.04
wsl.exe --import <OLD_DISTRO> D:\WSL\<OLD_DISTRO> D:\wsl-backup\ubuntu-26.04-old.tar --version 2
wsl.exe --set-default <OLD_DISTRO>
```

新しい環境を確認できるまで、エクスポートした tar は消さない。

## 注意

- OS の設定は Nix 管理外。変えた手順はこの文書を直す。
- このリポジトリの WSL 側は `sotiak` 前提。`sk` に戻す場合は `home.username`, `homeConfigurations`, CI を戻す。
- Windows のユーザ名 `sk736` は変更しない。変更する場合は `%USERPROFILE%` に依存しない設定を確認する。
- Nix store は引き継がれない。初回の switch はダウンロードに時間がかかる。
- 古い WSL のホームは自動では移行されない。必要なものはバックアップから戻す。
