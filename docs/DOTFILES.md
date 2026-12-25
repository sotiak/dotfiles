# dotfiles

## `config/` file distribution

- Unless there's a reason not to, distribute files with the `link` utility (`mkOutOfStoreSymlink`) to keep them mutable.
  - Keeping files mutable lets external tools control the config.

## Home Manager vs mise

- mise is fine when there's no Nix package, or if you care about keeping the latest version.
