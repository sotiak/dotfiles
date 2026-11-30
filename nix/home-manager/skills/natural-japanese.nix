{ ... }:
{
  programs.agent-skills.sources.natural-japanese = {
    input = "natural-japanese";
    subdir = "skills";
  };

  programs.agent-skills.skills.enable = [ "natural-japanese" ];
}
