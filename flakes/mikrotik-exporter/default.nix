{
  pkgs ? import <nixpkgs> { },
}:
{
  nixosModules = {
    mikrotik-exporter = ./module.nix;
  };
}
