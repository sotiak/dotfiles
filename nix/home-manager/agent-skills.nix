{ inputs, ... }:
let
  importSkills = map (f: ./skills + "/${f}") (
    builtins.filter (f: builtins.match ".*\\.nix" f != null) (
      builtins.attrNames (builtins.readDir ./skills)
    )
  );
in
{
  imports = [ inputs.agent-skills.homeManagerModules.default ] ++ importSkills;

  programs.agent-skills = {
    enable = true;

    targets.agents = {
      enable = true;
      structure = "link";
      dest = ".agents/skills";
    };
  };
}
