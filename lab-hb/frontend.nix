{
  config,
  pkgs,
  vars,
  ...
}:
let
  oauth2Proxy = upstream: ''
    request_header -X-Auth-Request-Email
    request_header -X-User

    reverse_proxy https://oauth.${vars.fqdn} {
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
        redir https://oauth.${vars.fqdn}/oauth2/start?rd={scheme}://{host}{uri}
      }
    }

    reverse_proxy ${upstream} {
      header_up X-User {header.X-Auth-Request-Email}
    }
  '';
in
{
  services.caddy = {
    enable = true;
    virtualHosts."https://${vars.fqdn}".extraConfig = ''
      header Content-Type text/html
      respond "
        <style>
        dd {
          margin-bottom: 10px;
        }
        </style>
        <h3>Welcome to the 2m lab</h3>
        <dl>
          <dt><a href='https://irc.${vars.fqdn}'>https://irc.${vars.fqdn}</a></dt>
          <dd>The Lounge IRC Web client</dd>
          <dt><a href='https://books.${vars.fqdn}'>https://books.${vars.fqdn}</a> <a href='https://books-basic.${vars.fqdn}'>https://books-basic.${vars.fqdn}</a></dt>
          <dd>Books library - Calibre</dd>
          <dt><a href='https://mon.${vars.fqdn}'>https://mon.${vars.fqdn}</a></dt>
          <dd>Server monitoring</dd>
          <dt><a href='https://cars.${vars.fqdn}/'>https://cars.${vars.fqdn}/</a></dt>
          <dd>Car maintenance tracking</dd>
          <dt><a href='https://track.${vars.fqdn}/'>https://track.${vars.fqdn}/</a></dt>
          <dd>Location tracking</dd>
          <dt><a href='https://torrents.${vars.fqdn}/'>https://torrents.${vars.fqdn}/</a></dt>
          <dd>Torrents</dd>
          <dt><a href='https://jelly.${vars.fqdn}/'>https://jelly.${vars.fqdn}/</a></dt>
          <dd>Jellyfin</dd>
          <dt><a href='https://radarr.${vars.fqdn}/'>https://radarr.${vars.fqdn}/</a></dt>
          <dd>Movies</dd>
          <dt><a href='https://lidarr.${vars.fqdn}/'>https://lidarr.${vars.fqdn}/</a></dt>
          <dd>Music</dd>
          <dt><a href='https://prowlarr.${vars.fqdn}/'>https://prowlarr.${vars.fqdn}/</a></dt>
          <dd>Trackers</dd>
          <dt><a href='https://cook.${vars.fqdn}/'>https://cook.${vars.fqdn}/</a></dt>
          <dd>Recipes</dd>
          <dt><a href='https://rss.${vars.fqdn}/'>https://rss.${vars.fqdn}/</a></dt>
          <dd>RSS feeds - miniflux</dd>
          <dt><a href='https://web2rss.${vars.fqdn}/'>https://web2rss.${vars.fqdn}/</a></dt>
          <dd>web 2 rss - rss-bridge</dd>
          <dt><a href='https://archive.${vars.fqdn}/'>https://archive.${vars.fqdn}/</a></dt>
          <dd>Web archiver</dd>
          <dt><a href='https://hist.${vars.fqdn}/'>https://hist.${vars.fqdn}/</a></dt>
          <dd>Personal Web history index</dd>
          <dt><a href='https://dex.${vars.fqdn}/'>https://dex.${vars.fqdn}/</a></dt>
          <dd>OpenID Connect identity</dd>
          <dt><a href='https://oauth.${vars.fqdn}/'>https://oauth.${vars.fqdn}/</a></dt>
          <dd>
            oauth2-proxy
            <a href='https://oauth.${vars.fqdn}/oauth2/sign_in'>Login</a>
            <a href='https://oauth.${vars.fqdn}/oauth2/auth'>Headers</a>
            <a href='https://oauth.${vars.fqdn}/oauth2/sign_out'>Logout</a>
          </dd>
          <dt><a href='https://st.${vars.fqdn}/'>https://st.${vars.fqdn}/</a></dt>
          <dd>Syncthing</dd>
          <dt><a href='https://search.${vars.fqdn}/'>https://search.${vars.fqdn}/</a></dt>
          <dd>SearXNG</dd>
          <dt><a href='https://watchlist.${vars.fqdn}/'>https://watchlist.${vars.fqdn}/</a> <a href='https://watchlist-basic.${vars.fqdn}/'>https://watchlist-basic.${vars.fqdn}/</a></dt>
          <dd>TV and Movie watchlist - Watcharr</dd>
          <dt><a href='https://atm.${vars.fqdn}/'>https://atm.${vars.fqdn}/</a></dt>
          <dd>Automation - n8n</dd>
          <dt><a href='https://esphome.${vars.fqdn}/'>https://esphome.${vars.fqdn}/</a></dt>
          <dd>Home automation - esphome</dd>
          <dt><a href='https://music.${vars.fqdn}/'>https://music.${vars.fqdn}/</a></dt>
          <dd>Music player - Music Assistant</dd>
          <dt><a href='https://photos.${vars.fqdn}/'>https://photos.${vars.fqdn}/</a></dt>
          <dd>Photos - Immich</dd>
          <dt><a href='https://status.${vars.fqdn}/'>https://status.${vars.fqdn}/</a></dt>
          <dd>Service status - Gatus</dd>
        </dl>
      "
      ${vars.tlsConfig}
    '';
    virtualHosts."https://irc.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.thelounge.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://books.${vars.fqdn}".extraConfig = ''
      ${oauth2Proxy "http://localhost:${toString config.services.calibre-web.listen.port}"}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://books-basic.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.calibre-web.listen.port} {
        header_up -X-User
      }
      ${vars.tlsConfig}
    '';
    virtualHosts."https://mon.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.grafana.settings.server.http_port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://cars.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.lubelogger.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://track.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.dawarich.webPort}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://torrents.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.qbittorrent.webuiPort}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://jelly.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.nixflix.jellyfin.network.internalHttpPort}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://radarr.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.nixflix.radarr.config.hostConfig.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://prowlarr.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.nixflix.prowlarr.config.hostConfig.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://lidarr.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.nixflix.lidarr.config.hostConfig.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://cook.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.cook-cli.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://rss.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:8280
      ${vars.tlsConfig}
    '';
    virtualHosts."https://web2rss.${vars.fqdn}".extraConfig = ''
      php_fastcgi unix/${config.services.phpfpm.pools.rss-bridge.socket} {
        ${config.services.rss-bridge.envConf}
      }
      root * ${pkgs.rss-bridge}
      file_server
      ${vars.tlsConfig}
    '';
    virtualHosts."https://archive.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.karakeep.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://hist.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.nogon.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://dex.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:5556
      ${vars.tlsConfig}
    '';
    virtualHosts."https://oauth.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.oauth2-proxy.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://st.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:8384
      ${vars.tlsConfig}
    '';
    virtualHosts."https://search.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.searx.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://watchlist.${vars.fqdn}".extraConfig = ''
      ${oauth2Proxy "http://localhost:${toString config.services.watcharr.uiPort}"}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://watchlist-basic.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.watcharr.uiPort} {
        header_up -X-User
      }
      ${vars.tlsConfig}
    '';
    virtualHosts."https://atm.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.n8n.environment.N8N_PORT}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://esphome.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.esphome.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://music.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.music-assistant.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://photos.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.immich.port}
      ${vars.tlsConfig}
    '';
    virtualHosts."https://status.${vars.fqdn}".extraConfig = ''
      reverse_proxy http://localhost:${toString config.services.gatus.settings.web.port}
      ${vars.tlsConfig}
    '';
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
}
