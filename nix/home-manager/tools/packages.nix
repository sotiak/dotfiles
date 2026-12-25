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

      # Development
      clang # linker for Rust and native modules
      ghalint
      gh
      ghq
      actionlint
      betterleaks
      devenv
      pinact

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
