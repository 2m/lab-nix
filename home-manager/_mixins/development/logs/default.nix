{
  pkgs,
  lib,
  vars,
  ...
}:
lib.mkIf vars.is.workstation {
  home = {
    packages = [
      (pkgs.callPackage ../../../../pkgs/nothing-less { })
      pkgs.jnv
    ];
  };
}
