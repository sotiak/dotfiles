# AGENTS.md

## Nix

- Express host/OS differences through which modules a host imports, not through conditionals inside a module (`lib.mkIf`, `stdenv.hostPlatform.isDarwin`, ...). Before adding a branch to a shared module, check whether the host's import list can express the difference instead.
- A conditional is acceptable only when imports cannot express it: varying part of a single host, or package overrides.

## Tools

- Management policy: Home Manager manages base CLIs, system integration and agent-specific settings; mise manages language runtimes and npm-based CLIs; AI CLIs come from `llm-agents.nix`; agent skills from `agent-skills-nix`; MCP server packages from `mcp-servers-nix`; MCP connection config from `programs.mcp.servers`.
- Share MCP server config through `programs.mcp.servers` and convert it for each agent. Keep a CLI, its bundled skills and its MCP server config in the same Nix module.
- mise uses `mutableSettings = true`: tools declared in `tools/mise.nix` plus manual `mise use -g` additions. `home.activation` runs `mise install`.
- Do not add bootstrap/install scripts. What Home Manager and Nix cannot manage stays a manual OS step.

## Packages

- One file, one lifecycle: a tool's package, settings, config links and skills live in one file under `nix/home-manager/tools/` (or `nix/hosts/<host>/`). Deleting the file removes all of it.
- Tools with no settings go in `tools/packages.nix`. Host-only packages with no settings and host-wide settings go in `nix/hosts/<host>.nix`; `nix/hosts/<host>/` holds only lifecycles with settings.
- A local derivation used by one tool lives in that tool's file; a shared derivation only goes in `nix/packages/`.
- Adding a file directly under `tools/`, `skills/` or `nix/hosts/<host>/` is enough; the parent module imports it.
- Keep cross-tool calls loose: wrap the caller or add the dependency as a companion. Do not call another lifecycle's tool by bare name.
