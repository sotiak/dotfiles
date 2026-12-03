{ inputs, pkgs, ... }:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};

  # Tailnet address; 127.0.0.1 is no longer served (docs/WSL.md).
  webAddress = "100.77.140.93";
in
{
  home.packages = [ llmAgents.dsh ];

  systemd.user.services.dsh-web = {
    Unit = {
      Description = "DeepSeek Harness Web server";

      # tailscale0 may not exist yet when the user manager starts.
      StartLimitIntervalSec = 0;
    };

    Service = {
      ExecStart = "${llmAgents.dsh}/bin/dsh web --host ${webAddress} --trusted-host ${webAddress} --port 3080 --no-open";
      Restart = "on-failure";
      RestartSec = 2;
    };

    Install = {
      WantedBy = [ "default.target" ];
    };
  };
}
