{ inputs, link, ... }:
let
  importSkills = map (f: ./skills + "/${f}") (
    builtins.filter (f: builtins.match ".*\\.nix" f != null) (
      builtins.attrNames (builtins.readDir ./skills)
    )
  );
in
{
  imports = [ inputs.agent-skills.homeManagerModules.default ] ++ importSkills;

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
