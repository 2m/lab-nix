{
  pkgs ? import <nixpkgs> { },
}:
{
  watcharr = pkgs.callPackage ./package.nix { };

  nixosModules = {
    watcharr = ./module.nix;
  };
}
