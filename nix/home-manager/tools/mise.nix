{
  config,
  lib,
  ...
}:
{
  programs.mise = {
    enable = true;
    enableZshIntegration = true;
    # Keep the user config mutable to support `mise use -g`.
    # https://github.com/nix-community/home-manager/blob/2bceff1495c3d01fd16f646361c7916b4c1a577c/modules/programs/mise.nix#L72-L98
    mutableSettings = true;
    globalConfig.settings.all_compile = false;

    globalConfig.tools = {
      "aqua:k1LoW/mo" = "latest";
      bun = "latest";
      deno = "latest";
      go = "latest";
      node = "26";
      "npm:skills" = "latest";
      pnpm = "latest";
      rust = "stable";
      uv = "latest";
      zig = "latest";
    };
  };

  home.activation.miseInstall = lib.hm.dag.entryAfter [ "miseMutableConfig" "installPackages" ] ''
    PATH=${config.home.profileDirectory}/bin:$PATH run ${lib.getExe config.programs.mise.package} install
  '';
}
