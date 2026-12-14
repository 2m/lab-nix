{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.galmon;

  constellationFlags = map (c: "--${c}") cfg.constellations;

  effectiveBaudrate =
    if cfg.baudrate != null then
      cfg.baudrate
    else if cfg.tcpSource != null then
      115200
    else
      null;

  ubxtoolArgs =
    constellationFlags
    ++ [
      "--port"
      (if cfg.tcpSource != null then "/dev/stdin" else cfg.port)
      "--station"
      (toString cfg.station)
    ]
    ++ lib.optionals (effectiveBaudrate != null) [
      "--baud"
      (toString effectiveBaudrate)
    ]
    ++ lib.optionals (cfg.ubxport != null) [
      "--ubxport"
      (toString cfg.ubxport)
    ]
    ++ lib.optionals (cfg.rtscts != null) [
      "--rtscts"
      (if cfg.rtscts then "1" else "0")
    ]
    ++ lib.optionals (cfg.owner != null) [
      "--owner"
      cfg.owner
    ]
    ++ lib.optionals (cfg.remark != null) [
      "--remark"
      cfg.remark
    ]
    ++ lib.concatMap (dest: [
      "--destination"
      dest
    ]) cfg.destinations
    ++ lib.optional cfg.wait "--wait"
    ++ lib.optional cfg.keepNmea "--keep-nmea"
    ++ lib.optionals (cfg.fuzzPosition != null) [
      "--fuzz-position"
      (toString cfg.fuzzPosition)
    ]
    ++ lib.optional cfg.logfile "--logfile"
    ++ lib.optional cfg.debug "--debug"
    ++ cfg.extraArgs;

  ubxtoolRunner = pkgs.writeShellScript "galmon-ubxtool-run" (
    if cfg.tcpSource != null then
      ''
        set -euo pipefail
        exec ${pkgs.socat}/bin/socat -u ${lib.escapeShellArg "TCP:${cfg.tcpSource},forever,interval=2"} STDOUT \
          | exec ${cfg.package}/bin/ubxtool ${lib.escapeShellArgs ubxtoolArgs}
      ''
    else
      ''
        set -euo pipefail
        exec ${cfg.package}/bin/ubxtool ${lib.escapeShellArgs ubxtoolArgs}
      ''
  );
in
{
  options.services.galmon = {
    enable = lib.mkEnableOption "Galmon GNSS monitoring station (ubxtool)";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../../pkgs/galmon { };
      description = "Galmon package to run.";
    };

    user = lib.mkOption {
      type = lib.types.str;
      default = "galmon";
      description = "User running Galmon services.";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "galmon";
      description = "Group running Galmon services.";
    };

    stateDir = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/galmon";
      description = "Mutable Galmon state directory.";
    };

    port = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "/dev/ttyACM0";
      description = "Serial device path for the u-blox GNSS receiver. Mutually exclusive with tcpSource.";
    };

    tcpSource = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "127.0.0.1:5015";
      description = ''
        Optional TCP host:port streaming raw UBX data (e.g. RTKBase's str2str_tcp).
        When set, socat pipes the TCP stream into ubxtool via /dev/stdin in read-only mode.
        Mutually exclusive with port.
      '';
    };

    baudrate = lib.mkOption {
      type = lib.types.nullOr lib.types.int;
      default = null;
      example = 115200;
      description = "Serial baudrate (9600, 19200, 38400, 57600, or 115200). Defaults to 115200 when using tcpSource.";
    };

    ubxport = lib.mkOption {
      type = lib.types.nullOr (lib.types.ints.between 0 4);
      default = null;
      description = "u-blox interface port ID (0=I2C, 1=UART1, 2=UART2, 3=USB, 4=SPI).";
    };

    rtscts = lib.mkOption {
      type = lib.types.nullOr lib.types.bool;
      default = null;
      description = "Enable or disable hardware RTS/CTS flow control.";
    };

    station = lib.mkOption {
      type = lib.types.int;
      default = 0;
      description = "Numeric Galmon station ID.";
    };

    owner = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Station owner handle/name reported to Galmon.";
    };

    remark = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Station remark reported to Galmon.";
    };

    destinations = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "127.0.0.1:29603" ];
      description = "List of Galmon navrecv destination host[:port] endpoints.";
    };

    constellations = lib.mkOption {
      type = lib.types.listOf (
        lib.types.enum [
          "gps"
          "galileo"
          "glonass"
          "beidou"
          "sbas"
        ]
      );
      default = [
        "gps"
        "galileo"
        "glonass"
      ];
      description = "GNSS constellations to enable in ubxtool.";
    };

    wait = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Pass --wait to ubxtool on startup.";
    };

    keepNmea = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Pass --keep-nmea so NMEA output is not disabled on the receiver.";
    };

    fuzzPosition = lib.mkOption {
      type = lib.types.nullOr lib.types.int;
      default = null;
      description = "Fuzz reported station position by this many meters.";
    };

    logfile = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable raw UBX logging to stateDir/logfile.";
    };

    debug = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Enable ubxtool debug output.";
    };

    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Extra command-line arguments passed to ubxtool.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = (cfg.port != null) != (cfg.tcpSource != null);
        message = "services.galmon: set exactly one of `port` or `tcpSource`.";
      }
      {
        assertion = cfg.constellations != [ ];
        message = "services.galmon: `constellations` must contain at least one constellation.";
      }
    ];

    users.groups.${cfg.group} = { };

    users.users.${cfg.user} = {
      isSystemUser = true;
      group = cfg.group;
      extraGroups = [ "dialout" ];
      home = cfg.stateDir;
      createHome = true;
    };

    environment.systemPackages = [
      cfg.package
    ];

    systemd.tmpfiles.rules = [
      "d ${cfg.stateDir} 0750 ${cfg.user} ${cfg.group} - -"
    ];

    systemd.services.galmon-ubxtool = {
      description = "Galmon GNSS receiver daemon (ubxtool)";
      aliases = [ "ubxtool.service" ];
      wantedBy = [ "multi-user.target" ];
      after = [
        "network-online.target"
        "nss-lookup.target"
      ]
      ++ lib.optional (
        cfg.tcpSource != null && (config.services.rtkbase.enable or false)
      ) "str2str_tcp.service";
      wants = [ "network-online.target" ];

      serviceConfig = {
        Type = "simple";
        User = cfg.user;
        Group = cfg.group;
        WorkingDirectory = cfg.stateDir;
        RuntimeDirectory = "galmon";
        ExecStart = ubxtoolRunner;
        Restart = "always";
        RestartSec = 5;

        # Hardening
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectHome = true;
        ProtectSystem = "strict";
        ProtectHostname = true;
        ProtectClock = true;
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectKernelLogs = true;
        ProtectControlGroups = true;
        RestrictRealtime = true;
        RestrictSUIDSGID = true;
        ReadWritePaths = [ cfg.stateDir ];
      };
    };
  };
}
