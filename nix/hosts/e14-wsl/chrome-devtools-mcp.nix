{
  config,
  inputs,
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
  bin = "${config.home.homeDirectory}/.nix-profile/bin";
in
{
  # MCP servers do not inherit the Nix profile's PATH. DSH names the server and
  # Chromium by absolute profile path; Pi gets the server from its wrapper's PATH
  # and names Chromium via `~/`.
  # `chromium` is exposed for the one-off visible sign-in with the same profile.
  home.packages = [
    pkgs.chromium
    chrome-devtools-mcp
  ];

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
            command = "${bin}/chrome-devtools-mcp";
            args = [
              "--executablePath"
              "${bin}/chromium"
              "--no-usage-statistics"
              "--headless"
            ];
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
