{
  lib,
  vars,
  ...
}:
{
  config = lib.optionalAttrs (vars.is.server && vars.is.linux) {
    services.prometheus.exporters.node.enable = true;
  };
}
