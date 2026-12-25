{
  inputs,
  lib,
  link,
  ...
}:
let
  inherit (import ../lib.nix { inherit lib; }) importModules;
in
{
  imports = [ inputs.agent-skills.homeManagerModules.default ] ++ importModules ./skills;

  # Shared by DSH, Pi, and other agents that read the user-level chain.
  home.file.".agents/AGENTS.md".source = link "agents/AGENTS.md";

  programs.agent-skills = {
    enable = true;

    targets.agents = {
      enable = true;
      structure = "link";
      dest = ".agents/skills";
    };
  };
}
