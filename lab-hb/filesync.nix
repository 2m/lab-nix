{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.syncthing;
  retrodeckDir = "/mnt/storage/retrodeck";

  # do not propagate finder folders through syncthing
  finderFolders = [
    "(?d).DS_Store"
    "(?d)._*"
  ];
in
{
  options = {
    services.syncthing.port = lib.mkOption {
      type = lib.types.port;
      description = "GUI port of the syncthing service";
      default = 8384;
    };
  };

  config = {
    lab.virtualHosts.syncthing = {
      subdomain = "st";
      name = "Syncthing";
      group = "Tools";
      port = cfg.port;
    };

    services = {
      syncthing = {
        enable = true;

        # when default 127.0.0.1 is used, syncthing gui shows "Host check error"
        guiAddress = "0.0.0.0:${toString cfg.port}";

        settings = {
          devices = {
            "carla" = {
              id = "N66XTE4-DOVHGQQ-5T67FG3-X3N7S3Q-VOBNHUV-AK3PWHL-6G4HMKM-N2LJRAK";
            };
            "nico" = {
              id = "IHAT2KE-ABG7MLC-KV7YVQS-H4UTEWP-XPW4VOG-J3LYYYB-5SJOVOH-ZIPLTQG";
            };
            "telepunkinas" = {
              id = "BLTSTMT-3AJORNM-ZHNWBTA-WTJZQID-TS2Z7ZZ-TKOFPKW-ZCGNZDT-VOC4BAW";
            };
            "sal" = {
              id = "KYU74HC-WSGBWCL-O32GTQB-RFNTAKB-HWZPDZS-TGKHKS7-D4223RV-DAF2XQZ";
            };
          };
          folders = {
            "cook" = {
              path = "/var/lib/syncthing/cook-cli";
              devices = [ "carla" ];
              ignorePatterns = finderFolders;
            };
            "obsidian-notes" = {
              path = "/var/lib/syncthing/obsidian-notes";
              devices = [
                "carla"
                "nico"
              ];
            };
            "tv" = {
              path = "/var/lib/syncthing/tv";
              devices = [
                "nico"
                "telepunkinas"
              ];
            };
            "retrodeck" = {
              path = retrodeckDir;
              devices = [ "sal" ];
              ignorePatterns = finderFolders;
            };
          };
        };
      };

      samba.settings.retrodeck = {
        "path" = retrodeckDir;
        "browseable" = "yes";
        "read only" = "no";
        "guest ok" = "yes";
        "create mask" = "0664";
        "directory mask" = "0775";
        "force user" = cfg.user;
        "force group" = cfg.group;
        # protect syncthing folders from accidental deletion
        "veto files" = "/.stfolder/.stignore/.stversions/";
      };
    };

    systemd.services.syncthing-storage-setup = {
      description = "Ensure Syncthing retrodeck directory exists on /mnt/storage";
      unitConfig.RequiresMountsFor = [ "/mnt/storage" ];
      serviceConfig.Type = "oneshot";
      script = ''
        ${pkgs.util-linux}/bin/mountpoint -q /mnt/storage
        ${pkgs.coreutils}/bin/install -d -m 0755 -o ${cfg.user} -g ${cfg.group} ${retrodeckDir}
      '';
    };

    systemd.services.syncthing = {
      after = [ "syncthing-storage-setup.service" ];
      requires = [ "syncthing-storage-setup.service" ];
      unitConfig.RequiresMountsFor = [ "/mnt/storage" ];
    };

    # synced folders under /var/lib/syncthing/ are owned buy "syncthing"
    # here bindfs is used to mount these synced folders under different
    # usernames
    fileSystems = {
      "/var/lib/syncthing/cook-cli" = {
        device = "/var/lib/cook-cli";
        fsType = "fuse.bindfs";
        options = [
          "force-user=${config.services.syncthing.user}"
          "force-group=${config.services.syncthing.group}"
          "perms=755"
          "create-for-user=cook-cli"
          "create-for-group=cook-cli"
          "create-with-perms=755"
          "chmod-ignore"
          "allow_other"
        ];
      };
    };
  };
}
