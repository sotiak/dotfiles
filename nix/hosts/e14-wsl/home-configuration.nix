{ ... }:
let
  importDir =
    dir:
    map (f: dir + "/${f}") (
      builtins.filter (f: builtins.match ".*\\.nix" f != null) (builtins.attrNames (builtins.readDir dir))
    );
in
{
  imports = [ ../../modules/home/default.nix ] ++ importDir ./packages;

  home = {
    username = "sotiak";
    homeDirectory = "/home/sotiak";
    stateVersion = "26.05";
  };
}
