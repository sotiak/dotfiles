{ link, pkgs, ... }:
{
  xdg.configFile = {
    "nvim/.luarc.json".source = link "nvim/.luarc.json";
    "nvim/filetype.lua".source = link "nvim/filetype.lua";
    "nvim/ftplugin/gitconfig.lua".source = link "nvim/ftplugin/gitconfig.lua";
    "nvim/init.lua".source = link "nvim/init.lua";
  };

  programs.neovim = {
    enable = true;
    defaultEditor = true;

    # Telescope calls rg and lazy.nvim calls git by name. Keep them on nvim's
    # PATH so deleting the package list entry does not break the editor.
    extraPackages = [
      pkgs.ripgrep
      pkgs.git
    ];
  };
}
