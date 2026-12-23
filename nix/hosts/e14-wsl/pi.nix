{
  config,
  inputs,
  link,
  pkgs,
  ...
}:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};

  pi = pkgs.writeShellApplication {
    name = "pi";

    runtimeInputs = [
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
    ".pi/agent/AGENTS.md".source = link "agents/AGENTS.md";
    ".pi/agent/extensions/fold.ts".source = link "pi/extensions/fold.ts";
    # Pi reads ~/.pi/agent/mcp.json, while Home Manager writes the shared MCP config.
    ".pi/agent/mcp.json".source = config.xdg.configFile."mcp/mcp.json".source;
    ".pi/agent/web-search.json".source = link "pi/web-search.json";
  };
}
