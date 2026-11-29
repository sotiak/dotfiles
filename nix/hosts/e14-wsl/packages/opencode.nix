{ inputs, pkgs, ... }:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  home.packages = [
    pkgs.opencode
    pkgs.mcp-nixos
    llmAgents.agent-browser
  ];

  xdg.configFile = {
    "opencode/opencode.jsonc".source = ../../../../config/opencode/opencode.jsonc;
    "opencode/AGENTS.md".source = ../../../../config/opencode/AGENTS.md;
  };

  home.sessionVariables.OPENCODE_DISABLE_FREE_MODELS = "1";

  programs.agent-skills.sources.agent-browser = {
    path = "${llmAgents.agent-browser}/share/agent-browser";
    subdir = "skills";
  };

  programs.agent-skills.skills.enable = [ "agent-browser" ];
}
