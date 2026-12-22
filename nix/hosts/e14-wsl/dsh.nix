{ pkgs, self, ... }:
let
  dsh = self.packages.${pkgs.stdenv.hostPlatform.system}.dsh;

  # Tailscale Serve terminates HTTPS on the tailnet name; DSH stays on loopback
  # so Serve can keep the tailnet address on port 3080 (docs/WSL.md).
  publicHost = "e14-wsl.tail852c00.ts.net";
  publicUrl = "https://${publicHost}:3080/";
in
{
  home.packages = [ dsh ];

  # Paseo starts DSH as an ACP server over stdio. The profile patch adds the
  # Ollama Cloud route and makes ACP sessions use its DeepSeek model. The
  # profile's manifest and root config are created by DSH on first launch.
  home.file.".dsh/profiles/acp/cordis.patch.yml".text = builtins.toJSON [
    {
      insert = [
        {
          id = "llm-pi-ai-ollama-cloud";
          name = "@deepseek-ai/dsh-llm-pi-ai/provider";
          config = {
            provider = "ollama-cloud";
            apiKeyEnv = "OLLAMA_CLOUD_API_KEY";
            modelOverrides = {
              "deepseek-v4.1-flash:1017" = {
                name = "DeepSeek-V4.1-Flash 1017";
              };
              "deepseek-v4.1-flash:1214" = {
                name = "DeepSeek-V4.1-Flash 1214";
              };
            };
          };
        }
      ];
    }
    {
      id = "acp";
      name = "@deepseek-ai/dsh-acp";
      config = {
        provider = "ollama-cloud";
        model = "deepseek-v4.1-flash:1214";
      };
    }
  ];

  systemd.user.services.dsh-web = {
    Unit = {
      Description = "DeepSeek Harness Web server";
    };

    Service = {
      ExecStart = "${dsh}/bin/dsh web --host 127.0.0.1 --port 3080 --public-url ${publicUrl} --trusted-host ${publicHost} --no-open";
      Restart = "on-failure";
      RestartSec = 2;
    };

    Install = {
      WantedBy = [ "default.target" ];
    };
  };
}
