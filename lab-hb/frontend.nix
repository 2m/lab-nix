{
  config,
  lib,
  vars,
  ...
}:
let
  oauth2Url = config.lab.virtualHosts.oauth2-proxy.url;

  oauth2Proxy = upstream: ''
    request_header -X-Auth-Request-Email
    request_header -X-User

    reverse_proxy ${oauth2Url} {
      method GET
      rewrite /oauth2/auth
      header_up X-Forwarded-Method {method}
      header_up X-Forwarded-Uri {uri}

      @authenticated status 2xx
      handle_response @authenticated {
        request_header X-Auth-Request-Email {rp.header.X-Auth-Request-Email}
      }

      @unauthorized status 401
      handle_response @unauthorized {
        redir ${oauth2Url}/oauth2/start?rd={scheme}://{host}{uri}
      }
    }

    reverse_proxy ${upstream} {
      header_up X-User {header.X-Auth-Request-Email}
    }
  '';

  mkExtraConfig =
    vh:
    let
      upstream = "http://localhost:${toString vh.port}";
      body =
        if vh.extraConfig != null then
          vh.extraConfig
        else if vh.oauth2Proxy then
          oauth2Proxy upstream
        else if vh.stripAuthHeader then
          ''
            reverse_proxy ${upstream} {
              header_up -X-User
            }
          ''
        else
          "reverse_proxy ${upstream}";
    in
    ''
      ${body}
      ${vars.tlsConfig}
    '';

  virtualHostList = lib.attrValues config.lab.virtualHosts;
  subdomains = map (vh: vh.fqdn) virtualHostList;
in
{
  options.lab.virtualHosts = lib.mkOption {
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
              description = "Protect this virtual host behind oauth2-proxy.";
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
                      description = "Path appended to the virtual host URL.";
                    };
                  };
                }
              );
              default = [ ];
              description = "Additional dashboard links under this virtual host.";
            };

            fqdn = lib.mkOption {
              type = lib.types.str;
              readOnly = true;
              description = "Computed fully-qualified domain name for this virtual host.";
            };

            url = lib.mkOption {
              type = lib.types.str;
              readOnly = true;
              description = "Computed HTTPS URL for this virtual host.";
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
    description = "Virtual hosts exposed through Caddy and optionally listed on the Glance dashboard.";
  };

  config = {
    assertions = [
      {
        assertion = builtins.length subdomains == builtins.length (lib.unique subdomains);
        message = "Duplicate FQDN detected in lab.virtualHosts.";
      }
    ]
    ++ lib.mapAttrsToList (key: vh: {
      assertion = vh.port != null || vh.extraConfig != null;
      message = "lab.virtualHosts.${key} must define either `port` or `extraConfig`.";
    }) config.lab.virtualHosts;

    services.caddy = {
      enable = true;
      virtualHosts = lib.listToAttrs (
        map (vh: {
          name = vh.url;
          value.extraConfig = mkExtraConfig vh;
        }) virtualHostList
      );
    };

    age.secrets.cloudflare_token.file = ../secrets/cloudflare_token.age;

    security.acme = {
      acceptTerms = true;
      defaults.email = vars.email;

      certs."${vars.fqdn}" = {
        group = config.services.caddy.group;

        domain = "${vars.fqdn}";
        extraDomainNames = [
          "*.${vars.fqdn}"
        ];
        dnsProvider = "cloudflare";
        dnsResolver = "1.1.1.1:53";
        environmentFile = config.age.secrets.cloudflare_token.path;
      };
    };
  };
}
