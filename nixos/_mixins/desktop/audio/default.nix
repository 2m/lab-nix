{
  config,
  lib,
  ...
}:
{
  security = lib.optionalAttrs (config.vars.is.workstation && config.vars.is.linux) {
    rtkit.enable = true;
  };

  services = lib.optionalAttrs (config.vars.is.workstation && config.vars.is.linux) {
    pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };
  };
}
