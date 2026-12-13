{
  lib,
  vars,
  ...
}:
{
  config = lib.optionalAttrs (vars.is.workstation && vars.is.linux) {
    security.rtkit.enable = true;

    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };
  };
}
