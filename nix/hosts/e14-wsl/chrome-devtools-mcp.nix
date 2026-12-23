{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  chrome-devtools-mcp =
    inputs.mcp-servers-nix.packages.${pkgs.stdenv.hostPlatform.system}.chrome-devtools-mcp;
  # The skills live in the package source tarball. Reading them from the built
  # output would force that build during flake evaluation.
  chrome-devtools-mcp-source = builtins.fetchTarball {
    url = chrome-devtools-mcp.src.url;
    sha256 = chrome-devtools-mcp.src.hash;
  };
  chromeDevtools = {
    command = lib.getExe chrome-devtools-mcp;
    args = [
      "--executablePath"
      (lib.getExe pkgs.chromium)
      "--no-usage-statistics"
      "--headless"
    ];
  };
in
{
  # `chromium` is exposed for the one-off visible sign-in with the same profile.
  home.packages = [ pkgs.chromium ];

  programs.mcp.servers.chrome-devtools = chromeDevtools;

  # The home-level patch layer is read after every profile bundle layer, so DSH
  # gets the MCP server there without an installed config-only bundle.
  home.file.".dsh/cordis.patch.yml".text = builtins.toJSON [
    {
      insert = [
        {
          id = "chrome-devtools-mcp";
          name = "@deepseek-ai/dsh-mcp-client";
          config = {
            serverName = "chrome-devtools";
            transport = "stdio";
            command = chromeDevtools.command;
            args = chromeDevtools.args;
            failOnStartupError = true;
          };
        }
      ];
    }
  ];

  programs.agent-skills = {
    sources.chrome-devtools = {
      path = chrome-devtools-mcp-source;
      subdir = "skills";
    };

    skills.enable = [ "chrome-devtools" ];
  };
}
