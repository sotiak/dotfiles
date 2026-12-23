{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  agent-browser = llmAgents.agent-browser;
  # Read the skills from the same source tarball the package uses. Reading them
  # from the built output would require building the package during evaluation.
  agent-browser-source = builtins.fetchTarball {
    url = agent-browser.src.url;
    sha256 = agent-browser.src.hash;
  };
in
{
  home.packages = [ agent-browser ];

  programs.mcp.servers.agent-browser = {
    command = lib.getExe agent-browser;
    args = [ "mcp" ];
  };

  programs.agent-skills = {
    sources.agent-browser = {
      path = agent-browser-source;
      subdir = "skills";
    };

    skills.enable = [ "agent-browser" ];
  };
}
