{
  config,
  lib,
  pkgs,
  ...
}:
let
  arrHostConfig = {
    authenticationMethod = "forms";
    authenticationRequired = "disabledForLocalAddresses";
    trustCgnatIpAddresses = true;
    password._secret = config.age.secrets.arr_password.path;
  };
in
{
  lab.virtualHosts = {
    jellyfin = {
      subdomain = "jelly";
      name = "Jellyfin";
      group = "Media";
      port = config.nixflix.jellyfin.network.internalHttpPort;
    };
    radarr = {
      subdomain = "radarr";
      name = "Radarr";
      group = "Media";
      port = config.nixflix.radarr.config.hostConfig.port;
    };
    lidarr = {
      subdomain = "lidarr";
      name = "Lidarr";
      group = "Media";
      port = config.nixflix.lidarr.config.hostConfig.port;
    };
    prowlarr = {
      subdomain = "prowlarr";
      name = "Prowlarr";
      group = "Media";
      port = config.nixflix.prowlarr.config.hostConfig.port;
    };
    qbittorrent = {
      subdomain = "torrents";
      name = "qBittorrent";
      group = "Media";
      port = config.services.qbittorrent.webuiPort;
    };
  };

  age.secrets = {
    jellyfin_api_key.file = ../secrets/jellyfin_api_key.age;
    jellyfin_admin_password.file = ../secrets/jellyfin_admin_password.age;
    radarr_api_key.file = ../secrets/radarr_api_key.age;
    lidarr_api_key.file = ../secrets/lidarr_api_key.age;
    prowlarr_api_key.file = ../secrets/prowlarr_api_key.age;
    arr_password.file = ../secrets/arr_password.age;
    qbittorrent_password.file = ../secrets/qbittorrent_password.age;
    linkomanija_username.file = ../secrets/linkomanija_username.age;
    linkomanija_password.file = ../secrets/linkomanija_password.age;
    opensubtitles_username.file = ../secrets/opensubtitles_username.age;
    opensubtitles_password.file = ../secrets/opensubtitles_password.age;
  };

  hardware.graphics = {
    enable = true;

    extraPackages = with pkgs; [
      # For Broadwell and newer (ca. 2014+), use with LIBVA_DRIVER_NAME=iHD:
      intel-media-driver
    ];
  };

  systemd.services.nixflix-storage-setup = {
    description = "Verify /mnt/storage is mounted before starting Nixflix services";
    unitConfig.RequiresMountsFor = [ "/mnt/storage" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = "${pkgs.util-linux}/bin/mountpoint -q /mnt/storage";
  };

  systemd.services.nixflix-setup-dirs = {
    after = [ "nixflix-storage-setup.service" ];
    requires = [ "nixflix-storage-setup.service" ];
    unitConfig.RequiresMountsFor = [ "/mnt/storage" ];
  };

  # nixflix sets PrivateUsers = true on jellyfin.service, which breaks
  # SupplementaryGroups = [ "video" "render" ] access to /dev/dri/renderD128.
  systemd.services.jellyfin = {
    environment.LIBVA_DRIVER_NAME = "iHD";
    serviceConfig.PrivateUsers = lib.mkForce false;
  };

  nixflix = {
    enable = true;
    mediaDir = "/mnt/storage";
    downloadsDir = "/mnt/storage/downloads";
    stateDir = "/var/lib";
    serviceDependencies = [ "nixflix-storage-setup.service" ];

    caddy.enable = false;
    postgres.enable = false;

    jellyfin = {
      enable = true;
      apiKey._secret = config.age.secrets.jellyfin_api_key.path;

      network = {
        knownProxies = [ "127.0.0.1" ];
        localNetworkSubnets = [
          "10.0.0.0/8"
          "172.16.0.0/12"
          "192.168.0.0/16"
          "100.64.0.0/10"
        ];
      };

      encoding = {
        allowAv1Encoding = false;
        allowHevcEncoding = false;
        enableDecodingColorDepth10Hevc = true;
        enableDecodingColorDepth10HevcRext = true;
        enableDecodingColorDepth12HevcRext = true;
        enableDecodingColorDepth10Vp9 = true;
        enableHardwareEncoding = true;
        hardwareAccelerationType = "vaapi";
        hardwareDecodingCodecs = [
          "h264"
          "hevc"
          "mpeg2video"
          "vc1"
          "vp8"
          "vp9"
          "av1"
        ];
        vaapiDevice = "/dev/dri/renderD128";
      };

      system = {
        enableMetrics = true;
        trickplayOptions = {
          enableHwAcceleration = true;
          enableHwEncoding = true;
        };
      };

      plugins = {
        "Open Subtitles" = {
          enable = true;
          config = {
            Username._secret = config.age.secrets.opensubtitles_username.path;
            Password._secret = config.age.secrets.opensubtitles_password.path;
          };
        };
        "LrcLib Lyrics".enable = true;
      };

      libraries.Movies = {
        subtitleDownloadLanguages = [
          "eng"
          "ita"
          "swe"
          "lit"
        ];
      };

      users.jellyfin = {
        mutable = false;
        password._secret = config.age.secrets.jellyfin_admin_password.path;
        policy = {
          isAdministrator = true;
          loginAttemptsBeforeLockout = 5;
        };
      };
    };

    radarr = {
      enable = true;
      settings.server.allowedHosts = "${config.lab.virtualHosts.radarr.fqdn},localhost,127.0.0.1";
      config = {
        apiKey._secret = config.age.secrets.radarr_api_key.path;
        hostConfig = arrHostConfig;
      };
    };

    lidarr = {
      enable = true;
      settings.server.allowedHosts = "${config.lab.virtualHosts.lidarr.fqdn},localhost,127.0.0.1";
      config = {
        apiKey._secret = config.age.secrets.lidarr_api_key.path;
        hostConfig = arrHostConfig;
        # Avoid unexpectedly scrubbing/rewriting existing music tags
        metadataProvider = {
          writeAudioTags = "newFiles";
          scrubAudioTags = false;
        };
        naming.multiDiscTrackFormat = "{Album Title} ({Release Year})/Disc {medium:00}/{Artist Name} - {Album Title} - {track:00} - {Track Title}";
      };
    };

    prowlarr = {
      enable = true;
      settings.server.allowedHosts = "${config.lab.virtualHosts.prowlarr.fqdn},localhost,127.0.0.1";
      config = {
        apiKey._secret = config.age.secrets.prowlarr_api_key.path;
        hostConfig = arrHostConfig;
        indexers = [
          {
            name = "LinkoManija";
            username._secret = config.age.secrets.linkomanija_username.path;
            password._secret = config.age.secrets.linkomanija_password.path;
          }
          {
            name = "Knaben";
          }
        ];
      };
    };

    torrentClients.qbittorrent = {
      enable = true;
      torrentingPort = 60413;
      password._secret = config.age.secrets.qbittorrent_password.path;
      serverConfig = {
        LegalNotice.Accepted = true;
        BitTorrent.Session = {
          DefaultSavePath = "/mnt/storage/downloads";
        };
        # Keep WebUI settings under Preferences.WebUI (without Meta.MigrationVersion)
        # so qBittorrent 5.3+ migrates both nixflix's Address/Username defaults and
        # these overrides together into [WebUI] on startup.
        Preferences.WebUI = {
          Password_PBKDF2 = "@ByteArray(f/PRpbHdGy/uOFFy3uBkmA==:R2ma0xnXsOEDfuFMQe+ITsPJDYDNKDvf4zEO4FFTddtJB4zRMaODCmRMsliWBrflFuUz5D5yS7aVvprhqPhLNQ==)";
          LocalHostAuth = false;
          AuthSubnetWhitelistEnabled = true;
          AuthSubnetWhitelist = "100.64.0.0/10, 192.168.0.0/16, 10.0.0.0/8, 172.16.0.0/12";
          ReverseProxySupportEnabled = true;
          TrustedReverseProxiesList = "127.0.0.1;::1";
        };
      };
    };
  };
}
