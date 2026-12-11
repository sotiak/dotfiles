{ inputs, pkgs, ... }:
let
  importDir =
    dir:
    if builtins.pathExists dir then
      map (f: dir + "/${f}") (
        builtins.filter (f: builtins.match ".*\\.nix" f != null) (builtins.attrNames (builtins.readDir dir))
      )
    else
      [ ];
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  imports = [ ../home-manager/default.nix ] ++ importDir ./e14-wsl;

  # Ubuntu (WSL) is not NixOS, so Home Manager has to add the Nix profile to the
  # XDG data dirs, pick up the distribution's zsh fpath, and source the Nix
  # session variables that NixOS would otherwise provide.
  targets.genericLinux.enable = true;

  home = {
    username = "sotiak";
    homeDirectory = "/home/sotiak";
    stateVersion = "26.05";

    packages =
      (with pkgs; [
        cf
        cloudflared
        opentofu
      ])
      ++ [ llmAgents.skills ];
  };
}
