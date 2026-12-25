# Dotfiles

dotfilesです。

## Setup

### Ubuntu

Use Home Manager on Ubuntu. Install Nix with [DeterminateSystems/nix-installer](https://github.com/DeterminateSystems/nix-installer); the installer enables flakes by default.

Available hosts:

- `g11-wsl`: work profile
- `e14-wsl`: private profile

Clone the repository and apply a host configuration:

```sh
nix run nixpkgs#git clone https://github.com/sotiak/dotfiles
home-manager switch --flake ~/dotfiles#sotiak@e14-wsl
```

Use the system zsh:

```sh
sudo apt install zsh
chsh -s /usr/bin/zsh
```

### Windows

Install mise and link the dotfiles:

```powershell
winget install jdx.mise
git clone https://github.com/sotiak/dotfiles
cd dotfiles
mise trust
mise bootstrap --only dotfiles --dry-run
mise bootstrap --only dotfiles
```

## Repository Structure

```text
flake.nix                        # Home Manager configurations for each host
nix/
  hosts/
    <host>.nix                   # host identity, host-wide settings, and host-only packages that need no settings
    <host>/                      # host-only tool lifecycles with settings, imported automatically
  home-manager/                  # shared Home Manager modules
    tools/<package-name>.nix     # a tool lifecycle; removing this file removes the package completely
    tools/packages.nix           # tools that need no settings
    skills/<name>.nix            # agent skill sources, imported automatically
  packages/                      # local derivations shared by hosts
  lib.nix                        # helpers shared by modules
  devshell.nix                   # development shell for this repository
  treefmt.nix                    # formatter configuration
config/                          # source files linked by Home Manager and mise (see docs/DOTFILES.md)
keys/                            # public key material that is safe to keep in the repository
docs/                            # operational notes for manual procedures
```
