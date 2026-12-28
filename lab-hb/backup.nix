{
  config,
  pkgs,
  vars,
  ...
}:
let
  rcloneRuntimeConf = "/run/restic-gdrive/rclone.conf";
in
{
  age.secrets.restic_password.file = ../secrets/restic_password.age;
  age.secrets.restic_repository.file = ../secrets/restic_repository.age;
  age.secrets.restic_gdrive_password.file = ../secrets/restic_gdrive_password.age;
  age.secrets.rclone_gdrive.file = ../secrets/rclone_gdrive.age;

  services.postgresqlBackup = {
    enable = true;
    backupAll = true;
    compression = "none"; # uncompressed SQL deduplicates much better in restic
    startAt = "*-*-* 23:30:00"; # run before borgbase restic backup starts at 00:05
  };

  services.restic.backups = {
    borgbase = {
      initialize = true;
      paths = [
        "/var/lib"
        config.services.postgresqlBackup.location
      ];
      exclude = [
        "/var/lib/docker"
        "/var/lib/postgresql"
        "/var/lib/redis-*"
        "/var/lib/systemd"
      ];
      passwordFile = config.age.secrets.restic_password.path; # encryption
      repositoryFile = config.age.secrets.restic_repository.path;

      timerConfig = {
        # when to backup
        OnCalendar = "00:05";
        RandomizedDelaySec = "5h";
      };

      pruneOpts = [
        "--keep-daily 7"
        "--keep-weekly 4"
        "--keep-monthly 3"
        "--keep-yearly 1"
      ];
    };

    gdrive = {
      initialize = true;
      repository = "rclone:gdrive:restic-storage";
      passwordFile = config.age.secrets.restic_gdrive_password.path;
      rcloneConfigFile = rcloneRuntimeConf;

      paths = [
        "/mnt/storage"
      ];

      exclude = [
        "/mnt/storage/.snapraid.content"
        "/mnt/storage/lost+found"
        "/mnt/storage/downloads"
      ];

      backupPrepareCommand = "${pkgs.util-linux}/bin/mountpoint -q /mnt/storage";

      extraOptions = [
        "rclone.connections=4" # smooths API burstiness to prevent 403/429 throttling
      ];

      rcloneOptions = {
        drive-use-trash = false;
        drive-chunk-size = "64M"; # matches pack size for fewer API requests
        tpslimit = "8"; # smooths API burstiness to prevent 403/429 throttling
        tpslimit-burst = "10"; # smooths API burstiness to prevent 403/429 throttling
      };

      extraBackupArgs = [
        "--pack-size=64" # cuts the number of objects stored on Google Drive
        "--compression=auto"
      ];

      pruneOpts = [
        "--keep-daily 7"
        "--keep-weekly 4"
        "--keep-monthly 6"
        "--keep-yearly 1"
        "--max-unused 5%" # skip download/repack/re-upload cycles until unused data exceeds 5%
      ];

      checkOpts = [
        "--with-cache"
        "--read-data-subset=1%"
      ];

      timerConfig = {
        OnCalendar = "08:00";
        RandomizedDelaySec = "1h";
        Persistent = true;
      };
    };
  };

  systemd.services.restic-gdrive-rclone-config = {
    description = "Seed writable rclone config for restic Google Drive backup";
    wantedBy = [ "multi-user.target" ];
    before = [ "restic-backups-gdrive.service" ];
    restartTriggers = [ config.age.secrets.rclone_gdrive.file ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${pkgs.coreutils}/bin/install -Dm600 ${config.age.secrets.rclone_gdrive.path} ${rcloneRuntimeConf}
    '';
  };

  systemd.services.postgresqlBackup = {
    onFailure = [ "notify-ha-failure@%n.service" ];
  };

  systemd.services.restic-backups-borgbase = {
    onFailure = [ "notify-ha-failure@%n.service" ];
  };

  systemd.services.restic-backups-gdrive = {
    after = [ "restic-gdrive-rclone-config.service" ];
    requires = [ "restic-gdrive-rclone-config.service" ];
    onFailure = [ "notify-ha-failure@%n.service" ];
    unitConfig.WantsMountsFor = [ "/mnt/storage" ]; # ask systemd to try mounting again, if unmounted
    serviceConfig.IOSchedulingClass = "idle";
  };

  systemd.services."notify-ha-failure@" = {
    description = "Send failure notification for %i to Home Assistant";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    serviceConfig = {
      Type = "oneshot";
    };
    scriptArgs = "%i";
    script = ''
      unit="$1"
      payload=$(${pkgs.jq}/bin/jq -n \
        --arg host "${vars.hostname}" \
        --arg unit "$unit" \
        '{text: "[\($host)] backup failed: \($unit)"}')
      ${pkgs.curl}/bin/curl -fsS --retry 3 --retry-delay 5 --max-time 15 \
        -X POST \
        -H "Content-Type: application/json" \
        -d "$payload" \
        "https://hassio.kambarys.2m.lt/api/webhook/notification"
    '';
  };
}
