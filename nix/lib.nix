{ lib }:
{
  # List the .nix files directly under `dir` as modules. A missing directory
  # yields an empty list so callers need no branch for a host without its own
  # module directory.
  importModules =
    dir:
    lib.optionals (builtins.pathExists dir) (
      lib.fileset.toList (lib.fileset.fileFilter (file: file.hasExt "nix") dir)
    );
}
