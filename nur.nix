{
  pkgs ? import <nixpkgs> { },
}:
let
  watcharr = import ./flakes/watcharr { inherit pkgs; };
  rtkbase = import ./flakes/rtkbase { inherit pkgs; };
in
{
  inherit (watcharr) watcharr;
  inherit (rtkbase) rtkbase rtklib;

  nixosModules = watcharr.nixosModules // rtkbase.nixosModules;
}
