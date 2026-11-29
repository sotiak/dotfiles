{
  inputs,
  ...
}:
let
  importDir =
    dir:
    map (f: dir + "/${f}") (
      builtins.filter (f: builtins.match ".*\\.nix" f != null) (builtins.attrNames (builtins.readDir dir))
    );
in
{
  imports = [
    inputs.nixos-wsl.nixosModules.default
    inputs.paseo.nixosModules.default
  ]
  ++ importDir ./nixos;

  system.stateVersion = "26.05";

  nixpkgs.hostPlatform = "x86_64-linux";

  networking.hostName = "e14-wsl";
}
