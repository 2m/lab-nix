{
  pkgs,
  config,
  lib,
  ...
}:
{
  programs.fish.enable = true; # puts fish in /etc/shells
  users = lib.optionalAttrs config.vars.is.linux {
    defaultUserShell = pkgs.fish;
  };

  # fish enables man caches, disable it
  documentation.man.enable = false;

  security.sudo = lib.optionalAttrs config.vars.is.linux {
    wheelNeedsPassword = false;
  };
}
