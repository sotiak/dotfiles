{ inputs, pkgs, ... }:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};

  # Pi starts MCP servers by bare command name. Put both servers on Pi's PATH
  # instead of relying on the caller's shell.
  pi = pkgs.writeShellApplication {
    name = "pi";

    runtimeInputs = [
      llmAgents.agent-browser
      pkgs.mcp-nixos
    ];

    text = ''
      exec ${llmAgents.pi}/bin/pi "$@"
    '';
  };
in
{
  home.packages = [ pi ];

  home.file = {
    ".pi/agent/AGENTS.md".source = ../../../config/pi/AGENTS.md;
    ".pi/agent/mcp.json".source = ../../../config/pi/mcp.json;
  };
}
