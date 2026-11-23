{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../modules/common.nix
    ../modules/network.nix
    ./vars.nix
    ../nixos
    ../home-manager/init.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  system.stateVersion = "26.05";
}
