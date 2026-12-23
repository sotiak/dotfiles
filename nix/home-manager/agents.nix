{ link, ... }:
{
  # Shared by DSH, Pi, and other agents that read the user-level chain.
  home.file.".agents/AGENTS.md".source = link "agents/AGENTS.md";
}
