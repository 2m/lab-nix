{
  config,
  lib,
  pkgs,
  vars,
  ...
}:
let
  dexWeb = pkgs.applyPatches {
    name = "dex-web-${config.services.dex.package.version}";
    src = "${config.services.dex.package}/share/web";
    patches = [ ./dex-web.patch ];
    postPatch = ''
      cp -r --no-preserve=mode ${./dex-web}/. .
    '';
  };
in
{
  options = {
    services.oauth2-proxy.port = lib.mkOption {
      type = lib.types.int;
      description = "Port of the oauth2-proxy service";
      default = 9999;
    };

  };

  config = {

    age.secrets.dex.file = ../../secrets/dex.age;
    age.secrets.oauth2_proxy.file = ../../secrets/oauth2_proxy.age;
    age.secrets.oauth2_proxy_cookie_secret.file = ../../secrets/oauth2_proxy_cookie_secret.age;

    lab.virtualHosts = {
      dex = {
        subdomain = "dex";
        name = "Dex";
        group = "Auth";
        port = 5556;
      };
      oauth2-proxy = {
        subdomain = "oauth";
        name = "OAuth2 Proxy";
        group = "Auth";
        port = config.services.oauth2-proxy.port;
        extraLinks = [
          {
            title = "OAuth2 Login";
            path = "/oauth2/sign_in";
          }
          {
            title = "OAuth2 Headers";
            path = "/oauth2/auth";
          }
          {
            title = "OAuth2 Logout";
            path = "/oauth2/sign_out";
          }
        ];
      };
    };

    services = {
      dex = {
        enable = true;
        settings = {
          issuer = config.lab.virtualHosts.dex.url;
          storage = {
            type = "sqlite3";
            config.file = "/var/lib/dex/dex.db";
          };
          web.http = "127.0.0.1:5556";
          frontend.dir = "${dexWeb}";
          oauth2.skipApprovalScreen = true;

          staticClients = [
            {
              id = "miniflux";
              name = "Miniflux";
              secretEnv = "OIDC_SECRET_MINIFLUX";
              redirectURIs = [ "${config.lab.virtualHosts.miniflux.url}/oauth2/oidc/callback" ];
            }
            {
              id = "oauth2-proxy";
              name = "OAuth2 Proxy";
              secretEnv = "OIDC_SECRET_OAUTH2_PROXY";
              redirectURIs = [ "${config.lab.virtualHosts.oauth2-proxy.url}/oauth2/callback" ];
            }
          ];

          # passwords are hashed with
          # echo <password> | htpasswd -BinC 10 <username> | cut -d: -f2
          enablePasswordDB = true;
          staticPasswords = [
            {
              email = "tynas@2m.lt";
              username = "tynas";
              userID = "b8a1f2b0-0000-0000-0000-000000000001";
              hash = "$2y$10$WOojcdaZItfqKo8F2JMRieoQMsE/MXQBbPyhDICO2QYoRVRz6n7sm";
            }
            {
              email = "myda@2m.lt";
              username = "myda";
              userID = "b8a1f2b0-0000-0000-0000-000000000002";
              hash = "$2y$10$UWwPve1hKalloRnCyubCUetjax4gHzAKIayXcD8OiXr87Bz5p4FOm";
            }
            {
              email = "gabrius@2m.lt";
              username = "gabrius";
              userID = "b8a1f2b0-0000-0000-0000-000000000003";
              hash = "$2y$10$A7eWw4Vj5fY.OKQNE17YoeoQrd1clM5igBg99fH6/dxPpdkgPJcta";
            }
          ];
        };
        environmentFile = config.age.secrets.dex.path;
      };

      oauth2-proxy = {
        enable = true;

        provider = "oidc";
        oidcIssuerUrl = config.lab.virtualHosts.dex.url;

        clientID = "oauth2-proxy";
        keyFile = config.age.secrets.oauth2_proxy.path;

        httpAddress = "http://127.0.0.1:${toString config.services.oauth2-proxy.port}";
        redirectURL = "${config.lab.virtualHosts.oauth2-proxy.url}/oauth2/callback";

        scope = "openid email profile";
        email.domains = [ "*" ];
        reverseProxy = true;
        trustedProxyIP = [
          "127.0.0.1/32"
          "::1/128"
        ];

        cookie = {
          name = "_oauth2_proxy_v2";
          domain = vars.fqdn;
          secretFile = config.age.secrets.oauth2_proxy_cookie_secret.path;
        };
        extraConfig = {
          skip-provider-button = true;
          approval-prompt = "auto"; # do not show the screen of what oauth2-proxy requests from dex
          code-challenge-method = "S256";
          cookie-csrf-per-request = true; # prevent parallel requests (e.g. favicon/API) from overwriting the PKCE code_verifier cookie

          oidc-email-claim = "name"; # place dex username to X-Auth-Request-Email header
          set-xauthrequest = true; # set X-Auth-Request-Email header after auth
          whitelist-domain = ".${vars.fqdn}"; # so url from ?rd is accepted
        };
      };
    };

    systemd.services.dex.serviceConfig.StateDirectory = "dex";
  };
}
