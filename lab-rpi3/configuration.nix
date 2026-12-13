{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./remote-build.nix
    ../modules/common.nix
    ../modules/monitoring.nix
    ../modules/network.nix
  ];

  # Use the extlinux boot loader. (NixOS wants to enable GRUB by default)
  boot.loader.grub.enable = false;

  # Enables the generation of /boot/extlinux/extlinux.conf
  boot.loader.generic-extlinux-compatible.enable = true;

  system.stateVersion = "25.11";
}
