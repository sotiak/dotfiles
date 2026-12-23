{ inputs, pkgs, ... }:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  chrome-devtools-mcp =
    inputs.mcp-servers-nix.packages.${pkgs.stdenv.hostPlatform.system}.chrome-devtools-mcp;

  # Pi starts MCP servers by bare command name. Put the servers on Pi's PATH
  # instead of relying on the caller's shell.
  pi = pkgs.writeShellApplication {
    name = "pi";

    runtimeInputs = [
      llmAgents.agent-browser
      chrome-devtools-mcp
      pkgs.mcp-nixos
      pkgs.wl-clipboard
    ];

    text = ''
      exec ${llmAgents.pi}/bin/pi "$@"
    '';
  };
in
{
  home.packages = [ pi ];

  home.file = {
    ".pi/agent/AGENTS.md".source = ../../../config/agents/AGENTS.md;
    ".pi/agent/extensions/progressive-fold.ts".source =
      ../../../config/pi/extensions/progressive-fold.ts;
    ".pi/agent/mcp.json".source = ../../../config/pi/mcp.json;
    ".pi/agent/web-search.json".source = ../../../config/pi/web-search.json;
  };
}
