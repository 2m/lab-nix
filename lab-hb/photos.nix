{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.immich;
  mlPort = 3004; # avoid conflict with karakeep on 3003
in
{
  lab.virtualHosts.immich = {
    subdomain = "photos";
    name = "Immich";
    group = "Media";
    port = config.services.immich.port;
  };

  services.immich = {
    enable = true;
    mediaLocation = "/mnt/storage/immich";
    accelerationDevices = [ "/dev/dri/renderD128" ];

    environment = {
      IMMICH_MACHINE_LEARNING_URL = lib.mkForce "http://localhost:${toString mlPort}";
    };

    machine-learning.environment = {
      IMMICH_PORT = lib.mkForce (toString mlPort);
    };
  };

  users.users.immich.extraGroups = [
    "video"
    "render"
  ];

  systemd.services.immich-storage-setup = {
    description = "Ensure Immich media directory exists on /mnt/storage";
    unitConfig.RequiresMountsFor = [ "/mnt/storage" ];
    serviceConfig.Type = "oneshot";
    script = ''
      ${pkgs.util-linux}/bin/mountpoint -q /mnt/storage
      ${pkgs.coreutils}/bin/install -d -m 0700 -o ${cfg.user} -g ${cfg.group} ${cfg.mediaLocation}
    '';
  };

  systemd.services.immich-server = {
    after = [ "immich-storage-setup.service" ];
    requires = [ "immich-storage-setup.service" ];
    unitConfig.RequiresMountsFor = [ "/mnt/storage" ];
  };
}
