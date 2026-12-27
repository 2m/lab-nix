{
  pkgs ? import <nixpkgs> { },
}:
{
  intel-gpu-exporter = pkgs.callPackage ./package.nix { };

  nixosModules = {
    intel-gpu-exporter = ./module.nix;
  };
}
