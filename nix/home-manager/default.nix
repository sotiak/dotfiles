{ ... }:
let
  importDir =
    dir:
    map (f: dir + "/${f}") (
      builtins.filter (f: builtins.match ".*\\.nix" f != null) (builtins.attrNames (builtins.readDir dir))
    );
in
{
  imports = [
    ./agent-instructions.nix
    ./agent-skills.nix
    ./dotfiles.nix
  ]
  ++ importDir ./tools;

  xdg.enable = true;

  programs.home-manager.enable = true;
}
