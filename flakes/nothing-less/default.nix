{
  pkgs ? import <nixpkgs> { },
}:
{
  nothing-less = pkgs.callPackage ./package.nix { };
}
