{
  pkgs,
  lib,
  vars,
  ...
}:
lib.mkIf vars.is.workstation {
  home = {
    packages = [
      (pkgs.callPackage ../../../../flakes/lazyhelm/package.nix { })
    ];
  };
}
