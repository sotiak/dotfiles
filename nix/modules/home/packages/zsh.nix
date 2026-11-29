{ config, pkgs, ... }:
{
  home.packages = [ pkgs.pure-prompt ];

  xdg.configFile."zsh/rc.zsh".source = ../../../../config/zsh/rc.zsh;

  programs.zsh = {
    enable = true;
    dotDir = "${config.xdg.configHome}/zsh";

    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    defaultKeymap = "emacs";

    history = {
      ignoreDups = true;
      ignoreSpace = true;
      share = true;
    };

    envExtra = ''
      [ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
    '';

    initContent = ''
      autoload -Uz promptinit
      promptinit
      prompt pure

      [ -r "$ZDOTDIR/rc.zsh" ] && source "$ZDOTDIR/rc.zsh"
    '';
  };
}
