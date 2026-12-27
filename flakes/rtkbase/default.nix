{
  pkgs ? import <nixpkgs> { },
}:
let
  rtklib = pkgs.callPackage ./rtklib.nix { };
in
{
  inherit rtklib;
  rtkbase = pkgs.callPackage ./package.nix { inherit rtklib; };

  nixosModules = {
    rtkbase = ./module.nix;
  };
}
