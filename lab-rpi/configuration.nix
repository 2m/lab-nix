{ ... }:

{
  imports = [
    ./chirpstack
    ./frontend.nix
    ./hardware-configuration.nix
    ./monitoring.nix
    ./speedtest.nix
    ../modules/common.nix
    ../modules/monitoring.nix
    ../modules/network.nix
    ./vars.nix
    ../nixos
    ../home-manager/init.nix
  ];

  # Use the extlinux boot loader. (NixOS wants to enable GRUB by default)
  boot.loader.grub.enable = false;

  # Enables the generation of /boot/extlinux/extlinux.conf
  boot.loader.generic-extlinux-compatible.enable = true;

  system.stateVersion = "25.11";
}
