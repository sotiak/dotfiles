{ ... }:
{
  imports = [
    ../../../../modules/home/home-shared.nix
    ../../../../modules/home/home-private.nix
  ];

  home.username = "sk";
  home.homeDirectory = "/Users/sk";
  home.stateVersion = "26.05";
}
