# AGENTS.md

## Nix

- Express host/OS differences through which modules a host imports, not through conditionals inside a module (`lib.mkIf`, `stdenv.hostPlatform.isDarwin`, ...). Before adding a branch to a shared module, check whether the host's import list can express the difference instead.
- A conditional is acceptable only when imports cannot express it: varying part of a single host, or package overrides.

## Tools

- Global tools on Nix hosts belong to Home Manager. mise is only for per-project versions and Windows.
- Do not add bootstrap/install scripts. What Home Manager and Nix cannot manage stays a manual OS step.

## Packages

- One file, one lifecycle: a tool's package, settings, config links and skills live in one file under `nix/modules/home/packages/` (or `nix/hosts/<host>/packages/`). Deleting the file removes all of it.
- Tools with no settings go in `packages.nix`. A local derivation used by one tool lives in that tool's file; a shared derivation only goes in `nix/packages/`.
- Adding a file directly under `packages/`, `skills/` or `nixos/` is enough; the parent module imports it.
- Keep cross-tool calls loose: wrap the caller or add the dependency as a companion. Do not call another lifecycle's tool by bare name.
