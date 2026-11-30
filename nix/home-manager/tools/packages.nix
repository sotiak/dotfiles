{
  config,
  pkgs,
  ...
}:
{
  home = {
    packages = with pkgs; [
      # Shell tools
      bat
      curl
      fzf
      jq
      ripgrep
      tree
      unzip
      wget
      helix

      # Development
      ghalint
      gh
      ghq
      actionlint
      betterleaks
      devenv
      pinact

      # Languages
      clang
      go
      nodejs_24
      pnpm
      rustup
      uv
      zig

      # Misc
      ast-grep
      ffmpeg
    ];

    sessionVariables = {
      LC_MESSAGES = "en_US.UTF-8";

      LESSHISTFILE = "${config.xdg.stateHome}/less/history";
    };

    sessionPath = [
      "${config.home.homeDirectory}/.local/bin"
    ];
  };
}
