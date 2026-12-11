{ inputs, pkgs, ... }:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};

  # Tailscale Serve terminates HTTPS on the tailnet name; DSH stays on loopback
  # so Serve can keep the tailnet address on port 3080 (docs/WSL.md).
  publicHost = "e14-wsl.tail852c00.ts.net";
  publicUrl = "https://${publicHost}:3080/";
in
{
  home.packages = [ llmAgents.dsh ];

  systemd.user.services.dsh-web = {
    Unit = {
      Description = "DeepSeek Harness Web server";
    };

    Service = {
      ExecStart = "${llmAgents.dsh}/bin/dsh web --host 127.0.0.1 --port 3080 --public-url ${publicUrl} --trusted-host ${publicHost} --no-open";
      Restart = "on-failure";
      RestartSec = 2;
    };

    Install = {
      WantedBy = [ "default.target" ];
    };
  };
}
