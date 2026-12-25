{
  config,
  inputs,
  pkgs,
  ...
}:
let
  paseo = inputs.paseo.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
    npmDepsHash = "sha256-SZV3WTKLb+JhxWNo/jWyx+2sipzfL93YbbqQSihd3Wo=";
  };
in
{
  home.packages = [ paseo ];

  systemd.user.services.paseo = {
    Unit = {
      Description = "Paseo - self-hosted daemon for AI coding agents";
    };

    Service = {
      ExecStart = "${paseo}/bin/paseo-server";

      # Agents spawned by the daemon need git and the CLIs from the Home Manager
      # profile; the systemd user manager only provides the system PATH.
      Environment = [
        "PASEO_HOME=${config.home.homeDirectory}/.paseo"
        "PASEO_LISTEN=127.0.0.1:6767"
        "PATH=${config.home.profileDirectory}/bin:/nix/var/nix/profiles/default/bin:/usr/local/bin:/usr/bin:/bin:${config.home.homeDirectory}/.local/share/mise/shims"
      ];

      Restart = "on-failure";
      RestartSec = 5;

      # The server handles SIGTERM with a 10s timeout.
      KillSignal = "SIGTERM";
      TimeoutStopSec = 15;
    };

    Install = {
      WantedBy = [ "default.target" ];
    };
  };
}
