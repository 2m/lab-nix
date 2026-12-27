{
  pkgs,
  lib,
  vars,
  ...
}:
lib.mkIf vars.is.workstation {
  home = {
    packages = [
      (pkgs.callPackage ../../../../flakes/nothing-less/package.nix { })
      pkgs.jnv
    ];
  };
}
