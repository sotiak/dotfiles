{ ... }:
{
  programs.agent-skills.sources.security-audit = {
    input = "security-audit-skill";
    subdir = "skills";
  };

  programs.agent-skills.skills.enable = [ "security-audit" ];
}
