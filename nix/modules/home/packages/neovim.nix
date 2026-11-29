{ pkgs, ... }:
{
  xdg.configFile."nvim" = {
    source = ../../../../config/nvim;
    recursive = true;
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
