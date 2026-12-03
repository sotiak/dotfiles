{ pkgs, ... }:
{
  home.packages = [ pkgs.gomi ];

  # gomi is rm-compatible, so deletions go to the trash instead of being permanent.
  programs.zsh.shellAliases = {
    rm = "gomi";
  };
}
