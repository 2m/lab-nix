{
  config,
  pkgs,
  vars,
  ...
}:

{
  imports = [
    ./auth
    ./archive.nix
    ./automation.nix
    ./backup.nix
    ./books.nix
    ./dashboard.nix
    ./esphome.nix
    ./filesync.nix
    ./hardware-configuration.nix
    ./frontend.nix
    ./grafana.nix
    ./history.nix
    ./media.nix
    ./monitoring.nix
    ./music.nix
    ./photos.nix
    ./recipes.nix
    ./rss.nix
    ./search.nix
    ./storage.nix
    ./victorialogs.nix
    ./victoriametrics.nix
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

  networking = {
    firewall = {
      allowedTCPPorts = [
        config.services.qbittorrent.torrentingPort
      ];
    };
  };

  age.secrets.watcharr_jwt_secret.file = ../secrets/watcharr_jwt_secret.age;

  lab.virtualHosts = {
    thelounge = {
      subdomain = "irc";
      name = "The Lounge";
      group = "Tools";
      port = config.services.thelounge.port;
    };
    lubelogger = {
      subdomain = "cars";
      name = "LubeLogger";
      group = "Tools";
      port = config.services.lubelogger.port;
    };
    dawarich = {
      subdomain = "track";
      name = "Dawarich";
      group = "Tools";
      port = config.services.dawarich.webPort;
    };
    watcharr = {
      subdomain = "watchlist";
      name = "Watcharr";
      group = "Media";
      port = config.services.watcharr.uiPort;
      oauth2Proxy = true;
    };
    watcharr-basic = {
      subdomain = "watchlist-basic";
      name = "Watcharr (Basic)";
      group = "Media";
      port = config.services.watcharr.uiPort;
      stripAuthHeader = true;
    };
  };

  services = {
    thelounge.enable = true;
    lubelogger.enable = true;
    dawarich = {
      enable = true;
      configureNginx = false;
      localDomain = config.lab.virtualHosts.dawarich.fqdn;
      webPort = 7000;
    };
    intel-gpu-exporter.enable = true;
    watcharr = {
      enable = true;
      jwtSecretFile = config.age.secrets.watcharr_jwt_secret.path;
      headerAuth = {
        enable = true;
        headerName = "X-User";
        autoLogin = true;
        logoutUrl = "${config.lab.virtualHosts.oauth2-proxy.url}/oauth2/sign_out?rd=https%3A%2F%2F${vars.fqdn}";
      };
    };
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
