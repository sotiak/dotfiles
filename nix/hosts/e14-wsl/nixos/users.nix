{ pkgs, ... }:
{
  users.users.sotiak = {
    isNormalUser = true;
    home = "/home/sotiak";
    extraGroups = [
      "wheel"
      "docker"
    ];
    shell = pkgs.zsh;
  };
}
