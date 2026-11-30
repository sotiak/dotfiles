{ ... }:
{
  programs.agent-skills.sources.modern-web-guidance = {
    input = "modern-web-guidance";
    subdir = "skills/modern-web-guidance";
  };

  programs.agent-skills.skills.enable = [ "modern-web-guidance" ];
}
