{
  config,
  lib,
  self,
  vars,
  ...
}:
let
  oauth2Url =
    (config.lab.services.oauth2-proxy
      or self.nixosConfigurations.lab-hb.config.lab.services.oauth2-proxy
    ).url;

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
    service:
    let
      upstream = "http://localhost:${toString service.port}";
      body =
        if service.extraConfig != null then
          service.extraConfig
        else if service.oauth2Proxy then
          oauth2Proxy upstream
        else if service.stripAuthHeader then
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

  serviceList = lib.attrValues config.lab.services;
in
{
  config = lib.optionalAttrs (vars.is.server && vars.is.linux) (
    lib.mkIf (config.lab.services != { }) {
      services.caddy = {
        enable = true;
        virtualHosts = lib.listToAttrs (
          map (service: {
            name = service.url;
            value.extraConfig = mkExtraConfig service;
          }) serviceList
        );
      };

      age.secrets.cloudflare_token.file = ../../../../secrets/cloudflare_token.age;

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
    }
  );
}
