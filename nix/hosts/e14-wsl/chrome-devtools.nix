{ lib, pkgs, ... }:
let
  version = "1.17.0";
  chrome-devtools-source = pkgs.fetchFromGitHub {
    owner = "ChromeDevTools";
    repo = "chrome-devtools-mcp";
    rev = "chrome-devtools-mcp-v${version}";
    hash = "sha256-QFwk96JZRFdQscLRp87ukQA4tMIqpcR7spULTe+iWEU=";
  };
in
{
  home.packages = [ pkgs.chromium ];

  programs.mise.globalConfig.tools."npm:chrome-devtools-mcp" = version;

  # The chrome-devtools CLI is installed by mise. Point it at Nix's Chromium
  # and keep the security-sensitive config out of the agent's write path.
  xdg.configFile."cd4a/config.json".text = builtins.toJSON {
    executablePath = lib.getExe pkgs.chromium;
    headless = true;
    isolated = true;
    usageStatistics = false;
  };

  programs.agent-skills = {
    sources.chrome-devtools = {
      path = chrome-devtools-source;
      subdir = "skills";
    };

    skills.enable = [
      "a11y-debugging"
      "chrome-devtools"
      "chrome-devtools-cli"
      "cookie-debugging"
      "debug-optimize-lcp"
      "inspect-in-devtools"
      "memory-leak-debugging"
      "troubleshooting"
    ];
  };
}
