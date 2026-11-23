{
  pkgs,
  config,
  lib,
  ...
}:
{
  programs = lib.optionalAttrs (config.vars.is.workstation && config.vars.is.linux) {
    niri = {
      enable = true;
      settings = {
        prefer-no-csd = true;
        input.keyboard.xkb = {
          layout = "us";
          variant = "intl";
        };
        layout = {
          gaps = 4;
          focus-ring = {
            enable = true;
            width = 2;
          };
        };
      };
    };
  };
}
