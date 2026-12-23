# Hand-written config files under config/ are linked with mkOutOfStoreSymlink.
# The links point at this checkout instead of the Nix store, so edits apply
# without a switch.
{ config, lib, ... }:
{
  options.dotfiles.location = lib.mkOption {
    type = lib.types.str;
    default = "${config.home.homeDirectory}/dotfiles";
    description = "Path of this repository's main checkout.";
  };

  # Shared by modules: `link "git/config"` points at this checkout's file
  # instead of a copy in the Nix store.
  config._module.args.link =
    path: config.lib.file.mkOutOfStoreSymlink "${config.dotfiles.location}/config/${path}";
}
