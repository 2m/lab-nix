{
  pkgs ? import <nixpkgs> { },
}:
{
  galmon = pkgs.callPackage ./package.nix { };

  nixosModules = {
    galmon = ./module.nix;
  };
}
