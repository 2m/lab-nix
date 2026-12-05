let
  martynas = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFdOC8PgQg6ZZG51pdVRFoihpD9a9D3e4gQKmDB/JVmh";
  users = [ martynas ];

  lab-hb = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAyfDdZO0WBxvQ++KK0KOAZlLFtwzsq96LH0WdKr6+Iy";
  lab-rpi = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKf9pENEsef39webOu8x3/EdU9XW6iQgXSzQEG+ijTHc";
  carla = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDeSL7B5nsq/RTCq9AwuF1hwM35lhMgWi9sP39OaldUY";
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
  "jellarr_api_key.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "jellarr_env.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "jellyfin_admin_password.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "grafana_secret_key.age" = {
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
  "atuin_key.age" = {
    publicKeys = users ++ [
      lab-hb
      lab-rpi
      carla
    ];
    armor = true;
  };
  "router_mktxp.age" = {
    publicKeys = users ++ [
      lab-rpi
      carla
    ];
    armor = true;
  };
  "wifi_studio_mktxp.age" = {
    publicKeys = users ++ [
      lab-rpi
      carla
    ];
    armor = true;
  };
  "wifi_rafters_mktxp.age" = {
    publicKeys = users ++ [
      lab-rpi
      carla
    ];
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
    publicKeys = users ++ [ lab-hb ];
    armor = true;
  };
}
