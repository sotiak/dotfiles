{ link, ... }:
{
  xdg.configFile = {
    "wezterm/utils.lua".source = link "wezterm/utils.lua";
    "wezterm/wezterm.lua".source = link "wezterm/wezterm.lua";
  };
}
