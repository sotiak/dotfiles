# WSL

WSL 自体を作り直す場合は [WSL-REBUILD.md](WSL-REBUILD.md) を参照。

WSL では、用途ごとに経路を分ける。

| 用途 | 経路 | YubiKey |
| --- | --- | --- |
| GitHub への push | HTTPS + `gh` の OAuth トークン | 不要 |
| Git の commit/tag 署名 | Windows 側 GnuPG のローカル `[S]` | 不要 |
| SOPS の復号 | age のローカル鍵 | 不要 |
| VM への SSH | Tailscale SSH | 不要 |

YubiKey 5 NFC は、phone の FIDO2 / OATH、GPG 鍵のバックアップとして持ち歩く。
開発マシンの GitHub・署名・SOPS・VM SSH では使わない。5C Nano も使わない。

## GitHub は HTTPS

SSH 鍵ではなく、`gh auth login` の OAuth トークンを使う。

```bash
gh auth login -h github.com -p https -w
gh auth status
```

`credential.https://github.com.helper` は `!gh auth git-credential` にしてある。
`gh` のトークンは `~/.config/gh/hosts.yml`（mode 600）に保存される。

```bash
git remote -v                  # origin は https://github.com/...
git ls-remote origin HEAD      # 認証確認
```

- PAT ではない。不要になったら `gh auth logout` で失効する
- paseo 配下のエージェントも `~/.config/gh/hosts.yml` と `gh` ヘルパーを使う
- GitHub の SSH 鍵はフォールバックとして残してよい。WSL の git は使わない

## Git 署名と SOPS

Git 署名は Windows 側 GnuPG のローカル `[S]` サブキー。

```bash
git config --show-origin --get gpg.program
git config --show-origin --get user.signingkey
```

- `gpg.program` は `/mnt/c/Program Files/GnuPG/bin/gpg.exe`
- PIN は Windows gpg-agent がキャッシュする（`default-cache-ttl 34560000`）
- YubiKey は不要。タッチも不要

SOPS は age のローカル鍵。secret は `home-infra` リポジトリにある。

```bash
cd ~/repositories/github.com/sotiak/home-infra
sops --decrypt secrets/example.yaml
```

- 鍵は `~/.config/sops/age/keys.txt`（mode 600）
- `SOPS_AGE_KEY_FILE` は `~/.config/sops/age/keys.txt`
- `home-infra/.sops.yaml` に WSL の age 公開鍵を登録済み
- 既存の PGP secret は、5 NFC を Windows に挿した状態で一度だけ移行する

```bash
cd ~/repositories/github.com/sotiak/home-infra
SOPS_GPG_EXEC='/mnt/c/Program Files/GnuPG/bin/gpg.exe' \
  sops updatekeys secrets/example.yaml
```

移行後は 5 NFC を挿さなくてよい。
macOS の age 公開鍵を `home-infra/.sops.yaml` に追加したら、`pgp:` の recipient は外す。

## DSH Web GUI を Tailscale Serve で見る

`dsh-web` は `127.0.0.1:3080` で待ち受け、Tailscale Serve が tailnet 名の 3080 番で TLS を終端する。

```text
https://e14-wsl.tail852c00.ts.net:3080/
```

- 証明書は Tailscale が発行・更新する。tailnet で HTTPS 証明書が有効なことが前提
- Serve は tailnet のアドレスだけを待ち受ける。DSH を loopback に置いても 3080 番をそのまま使える
- Serve は `Host` をそのまま転送するので、DSH 側は `--trusted-host` で MagicDNS 名を許可している
- `--public-url` により、起動 URL と `DSH_WEB_URL` も HTTPS の URL になる
- IP 直指定（`https://100.77.140.93:3080/`）は証明書の名前が合わない。MagicDNS 名で開く

初回だけ、root で operator を設定する。

```bash
sudo tailscale set --operator=$USER
```

Serve の対応付けを登録する。`--bg` の設定は tailscaled の状態に残り、再起動後も維持される。

```bash
tailscale serve --bg --https=3080 http://127.0.0.1:3080
tailscale serve status
```

- `Access denied: serve config denied` は operator が未設定
- `tailscale cert` が失敗する場合は、tailnet で HTTPS 証明書を有効にする
- Serve の設定は Nix 管理外。tailscaled の状態を作り直したら `tailscale serve` を再実行する

MagicDNS 名は次のコマンドで確認できる。変わったら `nix/hosts/e14-wsl/dsh.nix` の `publicHost` を変える。

```bash
tailscale status --json | jq -r .Self.DNSName
```

起動ごとにトークン付き URL が出る。サービスなので journal から取る。

```bash
journalctl --user -u dsh-web -n 5 --no-pager | grep 'dsh web:'
```

出た URL をそのまま開くとトークンが署名済みクッキーに替わり、以後はトークンなしで開ける。

`nix/hosts/e14-wsl/dsh.nix` を変えたら `home-manager switch` で `dsh-web` を再起動する。プロセスが入れ替わるので、トークン URL も取り直す。

### DSH のソースを更新する

DSH の source は `flake.nix` の `dsh-src` 入力で固定している。version は source の `package.json` から読むので、更新のたびに Nix 側で version を書き換える必要はない。

```bash
nix flake update dsh-src
nix build .#dsh
```

`pnpm-lock.yaml` が変わった更新では `fetchPnpmDeps` の hash が合わず、ビルドが失敗する。Nix が表示する `got: sha256-...` の値を `nix/packages/dsh/default.nix` の `pnpmDeps` の `hash` に書き換えて、もう一度 `nix build .#dsh` を実行する。手動で直す hash はこの1箇所だけである。

ビルドが通ったら `home-manager switch --flake ~/dotfiles#sotiak@e14-wsl` で `dsh-web` を切り替える。既存の週次 `update-flake-lock` が作る PR にも `dsh-src` の更新が含まれる。

## Paseo から DSH の ACP を使う

Paseo デーモンは WSL 側で動き、ACP プロバイダーとして `dsh --profile acp` を stdio で起動する。プロバイダー設定は `~/.paseo/config.json` の `agents.providers.deepseek` に置く。

```json
{
  "deepseek": {
    "extends": "acp",
    "label": "DeepSeek Harness",
    "command": ["dsh", "--profile", "acp"]
  }
}
```

`~/.paseo/config.json` はデーモンが読み書きするので Nix 管理外。設定後は `paseo reload` で反映する。`paseo provider diagnostic deepseek` で起動と ACP のハンドシェイクを確認できる。

ACP プロファイルのパッチは Home Manager が `~/.dsh/profiles/acp/cordis.patch.yml` に配置する。Ollama Cloud のルートを追加し、ACP セッションの既定モデルを `ollama-cloud` の `deepseek-v4.1-flash:1214` にしている。API キーは `~/.dsh/.credentials.yaml` の `OLLAMA_CLOUD_API_KEY` を参照する。プロファイルの `package.json` と `cordis.yml` は DSH が初回起動時に生成する。

## VM への SSH

VM は Tailscale SSH で入る。SSH 鍵も agent も不要。

```bash
ssh monitoring-01
```

- `tailscale status` で tailnet のホストを確認する
- Tailscale の ACL が許可するユーザーで入る。`sotiak` が拒否される場合は `root` など ACL のユーザーを使う
- `SSH_AUTH_SOCK` は設定しない。`ssh-add -l` は「no agent」で正常

## YubiKey 5 NFC

開発マシンでは使わない。持ち歩き用。

- phone の FIDO2 / passkey（NFC）
- OATH / OTP
- GPG 鍵のバックアップ（`[C]` / `[E]` / `[A]`）

SOPS と GitHub と Git 署名では使わない。
5C Nano は使わない。

## 前提: WSLInterop

Windows の `gpg.exe` を WSL から呼ぶため、interop が必要。

```bash
/mnt/c/Windows/System32/cmd.exe /C "echo ok"
cat /proc/sys/fs/binfmt_misc/WSLInterop
```

WSLInterop は WSL が登録する。消えた場合は `wsl --shutdown` で再起動する。
`/etc/wsl.conf` の `[boot] protectBinfmt` は既定のまま触らない。

## 旧経路

以下は削除済み。

- Windows OpenSSH agent の relay（`socat` + `npiperelay`）
- `usbip` / `pcscd` / `pcsc-tools`
- FIDO2 の SSH 鍵 / `SSH_SK_HELPER`
- WSL の gpg-agent SSH support

`~/.ssh/agent.sock` や古い `~/.ssh/config` の symlink が残っていれば削除する。
WSL の `gpg --card-status` は失敗してよい。カード操作は Windows 側 gpg で行う。
