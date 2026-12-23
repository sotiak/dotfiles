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

### Ubuntu

Use Home Manager on Ubuntu.

Install nix using [DeterminateSystems/nix-installer](https://github.com/DeterminateSystems/nix-installer) (flake enabled by default).

- `g11-wsl`: work profile
- `e14-wsl`: private profile

```plaintext
nix run nixpkgs#git clone https://github.com/sotiak/dotfiles
home-manager switch --flake ~/dotfiles#sotiak@e14-wsl
mise install
```

Use system zsh.

```plaintext
sudo apt install zsh
chsh -s /usr/bin/zsh
```

## Structure / Tech Stack

- `nix/hosts/<host>.nix`: host identity, host-wide settings, and host-only packages that need no settings.
- `nix/hosts/<host>/`: host-only tool lifecycles with settings, imported automatically.
- `nix/home-manager/`: shared Home Manager modules. `tools/<tool>.nix` is one lifecycle; `tools/packages.nix` holds tools that need no settings.
- `nix/`: formatter and development shell definitions.

- `config/`: Source files linked into platform config locations by Home Manager and mise. Home Manager links them to this checkout with `mkOutOfStoreSymlink`, so edits apply without a switch.
- `docs/`: Operational notes for manual procedures.
- `keys/`: Public key material that is safe to keep in the repository.
