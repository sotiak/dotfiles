{ inputs, pkgs, ... }:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};

  # The listener sits on the tailnet address itself, so the Host check accepts
  # the browser that reached it and no proxy or --trusted-host is involved.
  # Trade-off: 127.0.0.1 stops working; docs/WSL.md covers the setup.
  webAddress = "100.77.140.93";
in
{
  home.packages = [ llmAgents.dsh ];

  systemd.user.services.dsh-web = {
    Unit = {
      Description = "DeepSeek Harness Web server";

      # The tailnet address may not exist yet when the user manager starts, so
      # keep retrying the bind instead of hitting the default start limit.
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
