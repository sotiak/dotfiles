{ link, pkgs, ... }:
{
  home.packages = with pkgs; [
    git
    tig
  ];

  xdg.configFile = {
    "git/config".source = link "git/config";
    "git/ignore".source = link "git/ignore";
    "tig/config".source = link "tig/config";
  };
}
