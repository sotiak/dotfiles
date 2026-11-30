{ inputs, pkgs, ... }:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  home.packages = [ llmAgents.agent-browser ];

  programs.agent-skills = {
    sources.agent-browser = {
      path = "${llmAgents.agent-browser}/share/agent-browser";
      subdir = "skills";
    };

    skills.enable = [ "agent-browser" ];
  };
}
