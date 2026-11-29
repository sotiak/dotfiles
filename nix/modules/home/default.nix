{ inputs, ... }:
{
  imports = [
    inputs.sops-nix.homeManagerModules.sops
    ./packages.nix
    ./shell.nix
    ./git.nix
    ./neovim.nix
    ./wezterm.nix
    ./gpg.nix
    ./gc.nix
    ./ghostty.nix
    ./agent-skills.nix
    ./home-private.nix
  ];

  xdg.enable = true;

  programs.home-manager.enable = true;
}
