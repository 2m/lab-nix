{
  pkgs ? import <nixpkgs> { },
}:
let
  watcharr = import ./flakes/watcharr { inherit pkgs; };
  rtkbase = import ./flakes/rtkbase { inherit pkgs; };
  galmon = import ./flakes/galmon { inherit pkgs; };
in
{
  inherit (watcharr) watcharr;
  inherit (rtkbase) rtkbase rtklib;
  inherit (galmon) galmon;

  nixosModules = watcharr.nixosModules // rtkbase.nixosModules // galmon.nixosModules;
}
