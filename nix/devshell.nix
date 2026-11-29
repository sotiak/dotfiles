{
  formatter,
  inputs,
  pkgs,
  system,
  ...
}:

let
  # git-hooks currently omits x86_64-darwin from its flake outputs.
  git-hooks =
    inputs.git-hooks.lib.${system} or (import (inputs.git-hooks.outPath + "/nix") {
      nixpkgs = pkgs.path;
      inherit system;
      isFlakes = true;
    });
  preCommitCheck = git-hooks.run {
    src = ../.;
    package = pkgs.prek;
    hooks = {
      actionlint.enable = true;
      pinact = {
        enable = true;
        package = pkgs.pinact;
        entry = "${pkgs.pinact}/bin/pinact run --fix=false --no-api";
        files = "^\\.github/workflows/.*\\.ya?ml$";
      };
      treefmt = {
        enable = true;
        package = formatter;
      };
    };
  };
in
pkgs.mkShellNoCC {
  inherit (preCommitCheck) shellHook;

  packages =
    (with pkgs; [
      nixd
      nil
      statix
      deadnix
      opentofu
    ])
    ++ pkgs.lib.optional (!pkgs.stdenv.hostPlatform.isDarwin) pkgs.mcp-nixos
    ++ preCommitCheck.enabledPackages;

}
