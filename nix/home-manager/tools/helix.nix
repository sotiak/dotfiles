{ link, ... }:
{
  xdg.configFile."helix/config.toml".source = link "helix/config.toml";

  programs.helix = {
    enable = true;
    defaultEditor = true;
  };
}
