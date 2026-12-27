{
  pkgs ? import <nixpkgs> { },
}:
let
  watcharr = import ./flakes/watcharr { inherit pkgs; };
  rtkbase = import ./flakes/rtkbase { inherit pkgs; };
  galmon = import ./flakes/galmon { inherit pkgs; };
  lazyhelm = import ./flakes/lazyhelm { inherit pkgs; };
  nothing-less = import ./flakes/nothing-less { inherit pkgs; };
  intel-gpu-exporter = import ./flakes/intel-gpu-exporter { inherit pkgs; };
  mikrotik-exporter = import ./flakes/mikrotik-exporter { inherit pkgs; };
in
{
  inherit (watcharr) watcharr;
  inherit (rtkbase) rtkbase rtklib;
  inherit (galmon) galmon;
  inherit (lazyhelm) lazyhelm;
  inherit (nothing-less) nothing-less;
  inherit (intel-gpu-exporter) intel-gpu-exporter;

  nixosModules =
    watcharr.nixosModules
    // rtkbase.nixosModules
    // galmon.nixosModules
    // intel-gpu-exporter.nixosModules
    // mikrotik-exporter.nixosModules;
}
