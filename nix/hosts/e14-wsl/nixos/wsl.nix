{ ... }:
{
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  wsl = {
    enable = true;
    defaultUser = "sotiak";

    interop = {
      register = true;
    };

    wslConf = {
      user.default = "sotiak";
      boot = {
        systemd = true;
        # WSL's protectBinfmt overrides systemd-binfmt, which wipes
        # WSLInterop when nixos-rebuild remounts binfmt_misc.
        protectBinfmt = false;
      };

      interop = {
        enabled = true;
        appendWindowsPath = false;
      };
    };
  };
}
