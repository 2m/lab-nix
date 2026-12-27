{
  pkgs ? import <nixpkgs> { },
}:
{
  lazyhelm = pkgs.callPackage ./package.nix { };
}
