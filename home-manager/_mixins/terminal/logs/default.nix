{
  pkgs, lib, config, ...
}:
lib.mkIf config.vars.is.workstation {
  home = {
    packages = [
      (pkgs.callPackage ../../../../pkgs/nothing-less { })
      pkgs.jnv
    ];
  };
}
