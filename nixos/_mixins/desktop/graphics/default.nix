{
  pkgs,
  lib,
  vars,
  ...
}:
{
  config = lib.optionalAttrs (vars.is.workstation && vars.is.linux) {
    hardware.graphics = {
      enable = true;
    };
    xdg.portal = {
      enable = true;
      xdgOpenUsePortal = true;
      config.common.default = "*";
      extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    };
  };
}
