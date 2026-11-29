{ lib, ... }:
{
  services.gpg-agent.enableSshSupport = lib.mkForce false;
}
