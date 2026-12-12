{ config, pkgs, ... }:

{
  imports = [
    ./auth
    ./archive.nix
    ./automation.nix
    ./backup.nix
    ./books.nix
    ./esphome.nix
    ./filesync.nix
    ./hardware-configuration.nix
    ./frontend.nix
    ./grafana.nix
    ./history.nix
    ./jellyfin.nix
    ./monitoring.nix
    ./music.nix
    ./photos.nix
    ./recipes.nix
    ./rss.nix
    ./search.nix
    ./storage.nix
    ./victorialogs.nix
    ./victoriametrics.nix
    ../modules/common.nix
    ../modules/monitoring.nix
    ../modules/network.nix
    ./vars.nix
    ../nixos
    ../home-manager/init.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Allow partition unlock via ssh
  boot.kernelParams = [ "ip=dhcp" ];
  boot.initrd = {
    systemd.users.root.shell = "/bin/systemd-tty-ask-password-agent";
    network = {
      enable = true;
      ssh = {
        enable = true;
        port = 2222; # Use a separate port to prevent conflict in your known hosts
        hostKeys = [ "/etc/secrets/initrd/ssh_host_ed25519_key" ];
        authorizedKeys = config.users.users.root.openssh.authorizedKeys.keys;
      };
    };
    availableKernelModules = [
      "r8152"
      "usbnet"
      "cdc_ether"
      "xhci_pci"
      "ehci_pci"
      "uhci_hcd"
    ];
    kernelModules = [
      "r8152"
      "usbnet"
      "cdc_ether"
      "xhci_pci"
      "ehci_pci"
      "uhci_hcd"
    ];
  };

  age.secrets.nix_ci_token.file = ../secrets/nix_ci_token.age;

  # nix-ci cache
  nix.settings = {
    trusted-users = [ "root" config.vars.username ]; # so non-root can use netrc-file setting
    netrc-file = config.age.secrets.nix_ci_token.path;
    substituters = [
      "https://cache.nix-ci.com"
    ];
    trusted-public-keys = [
      "nix-ci:g3xV5BDTLtIBZr/A00IU1x0EtKKlb7YLgBN2SgYgM6A="
    ];
  };

  networking = {
    firewall = {
      allowedTCPPorts = [
        config.services.qbittorrent.torrentingPort
      ];
    };
  };

  services = {
    thelounge.enable = true;
    lubelogger.enable = true;
    dawarich = {
      enable = true;
      configureNginx = false;
      localDomain = "track.${config.vars.fqdn}";
      webPort = 7000;
    };
    qbittorrent = {
      enable = true;
      package = pkgs.qbittorrent-nox;
      webuiPort = 8080;
      torrentingPort = 60413;
    };
    radarr.enable = true;
    jackett.enable = true;
    lidarr = {
      enable = true;
      # same user as radarr so bazarr can write subtitles to media dir
      user = config.services.radarr.user;
      group = config.services.radarr.group;
    };
    bazarr = {
      enable = true;
      # same user as radarr so bazarr can write subtitles to media dir
      user = config.services.radarr.user;
      group = config.services.radarr.group;
    };
    intel-gpu-exporter.enable = true;
    watcharr.enable = true;
  };

  services.samba = {
    enable = true;
    settings = {
      global = {
        "workgroup" = "WORKGROUP";
        "server string" = "lab.2m.lt";
        "netbios name" = "lab.2m.lt";
        "security" = "user";
        "hosts allow" = "100.64.0.0/10 127.0.0.1 localhost";
        "hosts deny" = "0.0.0.0/0";
        "guest account" = "nobody";
        "map to guest" = "bad user";

        # store macOS metadata in XFS xattrs instead of ._* files
        "vfs objects" = "fruit streams_xattr";
        "fruit:metadata" = "stream";
        "fruit:nfs_aces" = "no";
        "fruit:wipe_intentionally_left_blank_rfork" = "yes";
        "fruit:delete_empty_adfiles" = "yes";
      };
    };
  };

  virtualisation.docker = {
    enable = true;
    storageDriver = "btrfs";
    autoPrune = {
      enable = true;
      flags = [ "--all" ];
    };
  };

  virtualisation.oci-containers = {
    backend = "docker";
  };

  system.stateVersion = "25.11";
}
