{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../nixos
    ../home-manager/init.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  system.stateVersion = "26.05";
}
