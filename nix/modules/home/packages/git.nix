{ pkgs, ... }:
{
  home.packages = with pkgs; [
    git
    tig
  ];

  xdg.configFile = {
    "git" = {
      source = ../../../../config/git;
      recursive = true;
    };
    "tig" = {
      source = ../../../../config/tig;
      recursive = true;
    };
  };
}
