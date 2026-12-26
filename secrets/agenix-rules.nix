let
  readKey = path: builtins.replaceStrings [ "\n" "\r" ] [ "" "" ] (builtins.readFile path);

  carla_martynas = readKey ./keys/carla_martynas.pub;
  lab-hb_martynas = readKey ./keys/lab-hb_martynas.pub;
  lab-rpi_martynas = readKey ./keys/lab-rpi_martynas.pub;

  users = [ carla_martynas ];

  lab-hb = readKey ./keys/lab-hb.pub;
  lab-rpi = readKey ./keys/lab-rpi.pub;
  gnss-base = readKey ./keys/gnss-base.pub;
in
{
  "restic_password.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "restic_repository.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "restic_gdrive_password.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "rclone_gdrive.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "cloudflare_token.age" = {
    publicKeys = users ++ [
      lab-hb
      lab-rpi
    ];
    armor = true;
  };
  "jellyfin_api_key.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "jellyfin_admin_password.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "radarr_api_key.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "lidarr_api_key.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "prowlarr_api_key.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "arr_password.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "qbittorrent_password.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "linkomanija_username.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "linkomanija_password.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "opensubtitles_username.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "opensubtitles_password.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "grafana_secret_key.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "atuin_key.age" = {
    publicKeys = users ++ [
      lab-hb_martynas
      lab-rpi_martynas
    ];
    armor = true;
  };
  "router_mktxp.age" = {
    publicKeys = users ++ [ lab-rpi ];
    armor = true;
  };
  "wifi_studio_mktxp.age" = {
    publicKeys = users ++ [ lab-rpi ];
    armor = true;
  };
  "wifi_rafters_mktxp.age" = {
    publicKeys = users ++ [ lab-rpi ];
    armor = true;
  };
  "miniflux.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "dex.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "searx.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "karakeep.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "oauth2_proxy.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "oauth2_proxy_cookie_secret.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "nix_ci_token.age" = {
    publicKeys = users ++ [
      lab-hb
      lab-rpi
      gnss-base
    ];
    armor = true;
  };
  "rtkbase_position.age" = {
    publicKeys = users ++ [ gnss-base ];
    armor = true;
  };
  "watcharr_jwt_secret.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
}
