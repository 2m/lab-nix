{
  pkgs,
  lib,
  vars,
  ...
}:
{
  config = lib.mkMerge [
    {
      programs.fish = {
        enable = true; # puts fish in /etc/shells
        useBabelfish = true; # translate bash to fish natively (perf improvement)
      };

      # fish enables man caches, disable it
      documentation.man.enable = false;
    }
    (lib.optionalAttrs vars.is.linux {
      users.defaultUserShell = pkgs.fish;
      security.sudo.wheelNeedsPassword = false;
    })
  ];
}
