{
  config,
  lib,
  pkgs,
  ...
}:
let
  minifluxPort = config.services.miniflux.port;
in
{
  options = {
    services.miniflux.port = lib.mkOption {
      type = lib.types.port;
      description = "Port of the miniflux service";
      default = 8280;
    };
  };

  config = {
    lab.virtualHosts = {
      miniflux = {
        subdomain = "rss";
        name = "Miniflux";
        group = "Reading";
        port = minifluxPort;
      };
      rss-bridge = {
        subdomain = "web2rss";
        name = "RSS-Bridge";
        group = "Reading";
        extraConfig = ''
          php_fastcgi unix/${config.services.phpfpm.pools.rss-bridge.socket} {
            env RSSBRIDGE_FILECACHE_PATH "${config.services.rss-bridge.config.FileCache.path}"
            env RSSBRIDGE_SYSTEM_ENABLED_BRIDGES "*"
          }
          root * ${pkgs.rss-bridge}
          file_server
        '';
      };
    };

    age.secrets.miniflux = {
      file = ../secrets/miniflux.age;
      owner = "miniflux";
      group = "miniflux";
    };

    services = {
      miniflux = {
        enable = true;

        # configures admin credentials and oauth2 client secret
        adminCredentialsFile = config.age.secrets.miniflux.path;

        config = {
          LISTEN_ADDR = "localhost:${toString minifluxPort}";

          OAUTH2_PROVIDER = "oidc";
          OAUTH2_CLIENT_ID = "miniflux";
          OAUTH2_REDIRECT_URL = "${config.lab.virtualHosts.miniflux.url}/oauth2/oidc/callback";
          OAUTH2_OIDC_DISCOVERY_ENDPOINT = config.lab.virtualHosts.dex.url;
          OAUTH2_USER_CREATION = 1;

          METRICS_COLLECTOR = 1;

          # allow miniflux to reach rss-bridge
          FETCHER_ALLOW_PRIVATE_NETWORKS = 1;
        };
      };

      rss-bridge = {
        enable = true;
        webserver = "caddy"; # use "caddy" user and group
        virtualHost = null; # this disables auto configuration of caddy
      };
    };
  };
}
