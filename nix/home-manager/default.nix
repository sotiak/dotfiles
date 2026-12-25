{ lib, ... }:
let
  inherit (import ../lib.nix { inherit lib; }) importModules;
in
{
  imports = [
    ./agents.nix
    ./dotfiles.nix
  ]
  ++ importModules ./tools;

  xdg.enable = true;

  programs.home-manager.enable = true;
}
