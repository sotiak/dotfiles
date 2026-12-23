{ lib, pkgs, ... }:
{
  programs.mcp = {
    enable = true;
    servers = {
      mdn.url = "https://mcp.mdn.mozilla.net/";
      nixos.command = lib.getExe pkgs.mcp-nixos;
    };
  };
}
