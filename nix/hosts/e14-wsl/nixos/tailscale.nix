{ pkgs, ... }:
{
  services.tailscale.enable = true;

  # WSL's eth0 MTU can drop to 1280; lower tailscale0 so WireGuard
  # encapsulation does not blackhole large packets.
  systemd.services.tailscaled.serviceConfig.ExecStartPost = [
    "${pkgs.iproute2}/bin/ip link set tailscale0 mtu 1200"
  ];
}
