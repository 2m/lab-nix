{
  pkgs,
  config,
  lib,
  options,
  ...
}:
{
  config = lib.mkMerge [
    (lib.optionalAttrs (options ? hardware) {
      hardware.graphics = lib.mkIf (config.vars.is.workstation && config.vars.is.linux) {
        enable = true;
      };
    })
    (lib.optionalAttrs (options ? xdg) {
      xdg.portal = lib.mkIf (config.vars.is.workstation && config.vars.is.linux) {
        enable = true;
        xdgOpenUsePortal = true;
        config.common.default = "*";
        extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
      };
    })
  ];
}
