{
  config,
  inputs,
  lib,
  link,
  pkgs,
  ...
}:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  mcpServers = lib.mapAttrs (
    _: server:
    lib.hm.mcp.transformMcpServer {
      inherit server;
      extraTransforms = [ lib.hm.mcp.addType ];
      exclude = [ "serverUrl" ];
    }
  ) config.programs.mcp.servers;

  pi = pkgs.writeShellApplication {
    name = "pi";

    runtimeInputs = [
      pkgs.wl-clipboard
    ];

    text = ''
      export PATH="${config.home.homeDirectory}/.local/share/mise/shims:$PATH"
      exec ${llmAgents.pi}/bin/pi "$@"
    '';
  };
in
{
  home.packages = [
    pi
    llmAgents.sandbox-runtime
  ];

  home.file = {
    ".pi/agent/AGENTS.md".source = link "agents/AGENTS.md";
    ".pi/agent/extensions/fold.ts".source = link "pi/extensions/fold.ts";
    ".pi/agent/mcp.json".text = builtins.toJSON { inherit mcpServers; };
    ".pi/agent/web-search.json".source = link "pi/web-search.json";
  };
}
