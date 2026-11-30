{ ... }:
{
  programs.agent-skills.sources = {
    mattEngineering = {
      input = "mattpocock-skills";
      subdir = "skills/engineering";
    };
    mattInProgress = {
      input = "mattpocock-skills";
      subdir = "skills/in-progress";
    };
    mattMisc = {
      input = "mattpocock-skills";
      subdir = "skills/misc";
    };
    mattProductivity = {
      input = "mattpocock-skills";
      subdir = "skills/productivity";
    };
  };

  programs.agent-skills.skills.enableAll = [
    "mattEngineering"
    "mattInProgress"
    "mattMisc"
    "mattProductivity"
  ];
}
