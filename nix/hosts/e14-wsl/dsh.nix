{
  config,
  lib,
  pkgs,
  self,
  ...
}:
let
  dsh = self.packages.${pkgs.stdenv.hostPlatform.system}.dsh;

  # Tailscale Serve terminates HTTPS on the tailnet name; DSH stays on loopback
  # so Serve can keep the tailnet address on port 3080 (docs/WSL.md).
  publicHost = "e14-wsl.tail852c00.ts.net";
  publicUrl = "https://${publicHost}:3080/";

  # The service runs outside a login shell, so it needs the Home Manager profile,
  # the system Nix profile, and the mise shims explicitly.
  servicePath = lib.concatStringsSep ":" [
    "${config.home.profileDirectory}/bin"
    "/nix/var/nix/profiles/default/bin"
    "/usr/local/bin"
    "/usr/bin"
    "/bin"
    "${config.xdg.dataHome}/mise/shims"
  ];
in
{
  home.packages = [ dsh ];

  systemd.user.services.dsh-web = {
    Unit = {
      Description = "DeepSeek Harness Web server";
    };

    Service = {
      ExecStart = "${dsh}/bin/dsh web --host 127.0.0.1 --port 3080 --public-url ${publicUrl} --trusted-host ${publicHost} --no-open";
      Environment = [ "PATH=${servicePath}" ];
      Restart = "on-failure";
      RestartSec = 2;
    };

    Install = {
      WantedBy = [ "default.target" ];
    };
  };
}
