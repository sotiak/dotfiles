{ inputs, ... }:
let
  importDir =
    dir:
    map (f: dir + "/${f}") (
      builtins.filter (f: builtins.match ".*\\.nix" f != null) (builtins.attrNames (builtins.readDir dir))
    );
in
{
  imports = [
    inputs.sops-nix.homeManagerModules.sops
    ./packages.nix
    ./agent-skills.nix
    ./home-private.nix
  ]
  ++ importDir ./packages;

  xdg.enable = true;

  programs.home-manager.enable = true;
}
