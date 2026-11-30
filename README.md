# Dotfiles

dotfilesです。

## Setup

### Windows

```powershell
winget install jdx.mise
git clone https://github.com/sotiak/dotfiles
cd dotfiles
mise trust
mise bootstrap --only dotfiles --dry-run
mise bootstrap --only dotfiles
```

### Ubuntu (WSL) with Home Manager

OS の設定は Ubuntu 側で管理する。このリポジトリが入れるのは Home Manager のプロファイルと、そこから動くユーザーサービスだけ。

**Pre-requirements**: [Nix](https://nixos.org/download/) と [Home Manager (Standalone)](https://nix-community.github.io/home-manager/index.xhtml)。WSL の作り直しを含む OS 側の手順は [docs/WSL-REBUILD.md](docs/WSL-REBUILD.md) にある。

dotfiles を適用する。

```plaintext
home-manager switch --experimental-features "nix-command flakes" --flake ~/dotfiles#sotiak@e14-wsl
```

ログインシェルは Ubuntu の zsh に切り替える。

```plaintext
sudo apt install zsh
chsh -s /usr/bin/zsh
```

仕事用の `g11-wsl` は `sotiak@g11-wsl` プロファイルを使う。

Renovate updates `flake.lock` daily and opens a pull request; CI builds the WSL profiles before it is merged.

## Structure / Tech Stack

- `nix/hosts/<host>.nix`: host identity, host-wide settings, and host-only packages that need no settings.
- `nix/hosts/<host>/`: host-only tool lifecycles with settings, imported automatically.
- `nix/home-manager/`: shared Home Manager modules. `tools/<tool>.nix` is one lifecycle; `tools/packages.nix` holds tools that need no settings.
- `nix/`: formatter and development shell definitions.

- `config/`: Source files linked into platform config locations by Home Manager and mise.
- `docs/`: Operational notes for manual procedures.
- `keys/`: Public key material that is safe to keep in the repository.
