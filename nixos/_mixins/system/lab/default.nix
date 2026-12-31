{
  config,
  lib,
  vars,
  ...
}:
let
  serviceList = lib.attrValues config.lab.services;
  fqdns = map (s: s.fqdn) serviceList;
in
{
  options.lab.services = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule (
        { config, ... }:
        {
          options = {
            subdomain = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Subdomain under vars.fqdn, or null for the root domain.";
            };

            name = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Human-readable service name shown on the dashboard. Omit to hide from dashboard.";
            };

            group = lib.mkOption {
              type = lib.types.str;
              default = "Services";
              description = "Dashboard category group for this service.";
            };

            port = lib.mkOption {
              type = lib.types.nullOr lib.types.port;
              default = null;
              description = "Local port to reverse proxy to.";
            };

            oauth2Proxy = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "Protect this service behind oauth2-proxy.";
            };

            stripAuthHeader = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "Strip the X-User header when reverse proxying.";
            };

            extraConfig = lib.mkOption {
              type = lib.types.nullOr lib.types.lines;
              default = null;
              description = "Custom Caddy directives replacing the default reverse_proxy.";
            };

            extraLinks = lib.mkOption {
              type = lib.types.listOf (
                lib.types.submodule {
                  options = {
                    title = lib.mkOption {
                      type = lib.types.str;
                      description = "Link title on the dashboard.";
                    };
                    path = lib.mkOption {
                      type = lib.types.str;
                      description = "Path appended to the service URL.";
                    };
                  };
                }
              );
              default = [ ];
              description = "Additional dashboard links under this service.";
            };

            fqdn = lib.mkOption {
              type = lib.types.str;
              readOnly = true;
              description = "Computed fully-qualified domain name for this service.";
            };

            url = lib.mkOption {
              type = lib.types.str;
              readOnly = true;
              description = "Computed HTTPS URL for this service.";
            };
          };

          config = {
            fqdn = if config.subdomain == null then vars.fqdn else "${config.subdomain}.${vars.fqdn}";
            url = "https://${config.fqdn}";
          };
        }
      )
    );
    default = { };
    description = "Services exposed through Caddy and optionally listed on the Glance dashboard.";
  };

  config = lib.mkIf (config.lab.services != { }) {
    assertions = [
      {
        assertion = builtins.length fqdns == builtins.length (lib.unique fqdns);
        message = "Duplicate FQDN detected in lab.services.";
      }
    ]
    ++ lib.mapAttrsToList (key: service: {
      assertion = service.port != null || service.extraConfig != null;
      message = "lab.services.${key} must define either `port` or `extraConfig`.";
    }) config.lab.services;
  };
}
