{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.rtkbase;

  # Helper for building str2str stream services managed by RTKBase
  mkStr2StrService =
    {
      description,
      castArgs,
      wantedBy ? [ ],
      extraAfter ? [ ],
      extraRequires ? [ ],
      extraWants ? [ ],
      extraServiceConfig ? { },
    }:
    {
      inherit description wantedBy;
      after = [ "rtkbase-init.service" ] ++ extraAfter;
      requires = [ "rtkbase-init.service" ] ++ extraRequires;
      wants = extraWants;
      environment.rtkbase_path = toString cfg.stateDir;
      path = [
        pkgs.bash
        pkgs.coreutils
        pkgs.gnugrep
        pkgs.systemd
        cfg.rtklibPackage
      ];
      serviceConfig = {
        Type = "simple";
        User = cfg.user;
        Group = cfg.group;
        WorkingDirectory = cfg.stateDir;
        ExecStart = "${pkgs.bash}/bin/bash ${cfg.stateDir}/run_cast.sh ${castArgs}";
        Restart = "on-failure";
        RestartSec = 10;
        ProtectHome = "read-only";
        ProtectSystem = "strict";
        ReadWritePaths = [ cfg.stateDir ];
      }
      // extraServiceConfig;
    };

  hasLocalCasterConfig =
    cfg.localNtripCaster.enable
    || cfg.localNtripCaster.user != null
    || cfg.localNtripCaster.password != null
    || cfg.localNtripCaster.passwordFile != null
    || cfg.localNtripCaster.port != null
    || cfg.localNtripCaster.mountPoint != null;

  # Escape sed replacement strings safely
  escapeSed = lib.escape [
    "\\"
    "&"
    "|"
  ];

  # Build sed commands to seed settings.conf from declarative options
  sedEdits = [
    "-e \"s|^web_port=.*|web_port=${toString cfg.port}|\""
    "-e \"s|^user=.*|user=${escapeSed cfg.user}|\""
    "-e \"s|^cast=.*|cast=str2str|\""
    "-e \"s|^tcp_host_addr=.*|tcp_host_addr='${escapeSed cfg.tcpHostAddr}'|\""
    "-e \"s|^tcp_port=.*|tcp_port='${toString cfg.tcpPort}'|\""
  ]
  ++ lib.optional (
    cfg.comPort != null
  ) "-e \"s|^com_port=.*|com_port='${escapeSed (lib.removePrefix "/dev/" cfg.comPort)}'|\""
  ++ lib.optional (
    cfg.comPortSettings != null
  ) "-e \"s|^com_port_settings=.*|com_port_settings='${escapeSed cfg.comPortSettings}'|\""
  ++ lib.optional (cfg.receiver != null) "-e \"s|^receiver=.*|receiver='${escapeSed cfg.receiver}'|\""
  ++ lib.optional (
    cfg.receiverFormat != null
  ) "-e \"s|^receiver_format=.*|receiver_format='${escapeSed cfg.receiverFormat}'|\""
  ++ lib.optional (cfg.position != null) "-e \"s|^position=.*|position='${escapeSed cfg.position}'|\""
  ++
    lib.optional (cfg.webAuthentication != null)
      "-e \"s|^web_authentification=.*|web_authentification=${
        if cfg.webAuthentication then "true" else "false"
      }|\""
  ++ lib.mapAttrsToList (
    k: v: "-e \"s|^${escapeSed k}=.*|${escapeSed k}=${escapeSed v}|\""
  ) cfg.extraSettings;
in
{
  options.services.rtkbase = {
    enable = lib.mkEnableOption "RTKBase GNSS base station";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../../pkgs/rtkbase {
        rtklib = cfg.rtklibPackage;
      };
      description = "RTKBase package to run.";
    };

    rtklibPackage = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../../pkgs/rtklib { };
      description = "Package providing str2str, rtkrcv and convbin.";
    };

    stateDir = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/rtkbase";
      description = "Mutable RTKBase state directory.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 80;
      description = "RTKBase web UI port.";
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Open the RTKBase web UI port in the firewall.";
    };

    user = lib.mkOption {
      type = lib.types.str;
      default = "rtkbase";
      description = "User running RTKBase services.";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "rtkbase";
      description = "Group running RTKBase services.";
    };

    enableMainService = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to start str2str_tcp.service automatically at boot.";
    };

    enableArchiveTimer = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to enable the daily rtkbase_archive.timer.";
    };

    tcpHostAddr = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Host address to bind the raw GNSS TCP stream (str2str_tcp).";
    };

    tcpPort = lib.mkOption {
      type = lib.types.port;
      default = 5015;
      description = "TCP port for the raw GNSS stream exposed by str2str_tcp.";
    };

    comPort = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "ttyACM0";
      description = "Initial GNSS receiver serial port (without /dev/ prefix, or stripped automatically).";
    };

    comPortSettings = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "115200:8:n:1";
      description = "Initial serial port settings (baud:bits:parity:stopbits).";
    };

    receiver = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "u-blox ZED-F9P";
      description = "Initial GNSS receiver model name.";
    };

    receiverFormat = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "ubx";
      description = "Initial GNSS receiver raw format (e.g. ubx, rtcm3, sbf).";
    };

    position = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "54.6872 25.2797 120.0";
      description = "Initial base station coordinates (lat lon height). Mutually exclusive with positionFile.";
    };

    positionFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      example = "/run/agenix/rtkbase_position";
      description = ''
        Path to a file containing initial base station coordinates (lat lon height),
        read at runtime by rtkbase-init so coordinates stay out of the Nix store.
        Mutually exclusive with position.
      '';
    };

    webAuthentication = lib.mkOption {
      type = lib.types.nullOr lib.types.bool;
      default = null;
      description = "Initial web UI authentication setting (web_authentification).";
    };

    localNtripCaster = {
      enable = lib.mkEnableOption "RTKBase local NTRIP caster (str2str_local_ntrip_caster.service)";

      user = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "rover";
        description = "Local NTRIP caster username (local_ntripc_user).";
      };

      password = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Local NTRIP caster password (local_ntripc_pwd). Mutually exclusive with localNtripCaster.passwordFile.";
      };

      passwordFile = lib.mkOption {
        type = lib.types.nullOr lib.types.path;
        default = null;
        example = "/run/agenix/rtkbase_local_caster_password";
        description = ''
          Path to a file containing the local NTRIP caster password (local_ntripc_pwd),
          read at runtime so the password stays out of the Nix store.
          Mutually exclusive with localNtripCaster.password.
        '';
      };

      port = lib.mkOption {
        type = lib.types.nullOr lib.types.port;
        default = null;
        example = 2101;
        description = "TCP port for the local NTRIP caster (local_ntripc_port). Defaults to RTKBase's built-in 2101 when unset.";
      };

      mountPoint = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "BASE";
        description = ''
          Mountpoint name for the local NTRIP caster (local_ntripc_mnt_name).
          Required by str2str; when unset and localNtripCaster.enable is true,
          defaults to "BASE" if local_ntripc_mnt_name is currently empty in settings.conf.
        '';
      };

      openFirewall = lib.mkOption {
        type = lib.types.bool;
        default = cfg.openFirewall;
        defaultText = lib.literalExpression "config.services.rtkbase.openFirewall";
        description = "Open the local NTRIP caster TCP port in the firewall when enabled.";
      };
    };

    extraSettings = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        antenna_info = "'ADVNULLANTENNA'";
      };
      description = "Additional key=value replacements applied when initializing settings.conf.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.position == null || cfg.positionFile == null;
        message = "services.rtkbase: `position` and `positionFile` are mutually exclusive.";
      }
      {
        assertion = cfg.localNtripCaster.password == null || cfg.localNtripCaster.passwordFile == null;
        message = "services.rtkbase.localNtripCaster: `password` and `passwordFile` are mutually exclusive.";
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
      cfg.rtklibPackage
    ];

    networking.firewall.allowedTCPPorts =
      lib.optional cfg.openFirewall cfg.port
      ++ lib.optional (cfg.localNtripCaster.enable && cfg.localNtripCaster.openFirewall) (
        if cfg.localNtripCaster.port != null then cfg.localNtripCaster.port else 2101
      );

    # Allow RTKBase web UI user to manage RTKBase/str2str systemd units without root
    security.polkit.enable = true;
    security.polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if ((action.id == "org.freedesktop.systemd1.manage-units" ||
             action.id == "org.freedesktop.systemd1.manage-unit-files") &&
            subject.isInGroup("${cfg.group}")) {
          var unit = action.lookup("unit");
          if (!unit || /^(str2str|rtkbase)[_-][A-Za-z0-9_]+\.(service|timer)$/.test(unit)) {
            return polkit.Result.YES;
          }
        }
      });
    '';

    systemd.tmpfiles.rules = [
      "d ${cfg.stateDir} 0750 ${cfg.user} ${cfg.group} - -"
      "d ${cfg.stateDir}/data 0750 ${cfg.user} ${cfg.group} - -"
      "d ${cfg.stateDir}/logs 0750 ${cfg.user} ${cfg.group} - -"
    ];

    # Sync position from positionFile into settings.conf at boot and whenever the
    # file changes (e.g. agenix secret rotated), then restart services using it.
    systemd.services.rtkbase-position-sync = lib.mkIf (cfg.positionFile != null) {
      description = "Sync RTKBase position from ${cfg.positionFile}";
      wantedBy = [ "multi-user.target" ];
      after = [ "rtkbase-init.service" ];
      requires = [ "rtkbase-init.service" ];
      unitConfig.ConditionPathExists = cfg.positionFile;
      serviceConfig = {
        Type = "oneshot";
        ExecStartPost = "-${pkgs.systemd}/bin/systemctl --no-block try-restart rtkbase_web.service str2str_ntrip_A.service str2str_ntrip_B.service str2str_local_ntrip_caster.service str2str_rtcm_svr.service str2str_rtcm_serial.service";
      };
      script = ''
        position="$(tr -d '\r\n' < ${cfg.positionFile})"
        (
          flock 9
          sed -i "s|^position=.*|position='$position'|" ${cfg.stateDir}/settings.conf
        ) 9>${lib.escapeShellArg "${toString cfg.stateDir}/.settings.lock"}
      '';
      path = [
        pkgs.coreutils
        pkgs.gnused
        pkgs.util-linux
      ];
    };

    systemd.paths.rtkbase-position-sync = lib.mkIf (cfg.positionFile != null) {
      wantedBy = [ "multi-user.target" ];
      pathConfig.PathChanged = cfg.positionFile;
    };

    # Sync local NTRIP caster settings into settings.conf at boot, on config
    # change, and whenever passwordFile changes, then restart affected services.
    systemd.services.rtkbase-local-caster-sync = lib.mkIf hasLocalCasterConfig {
      description = "Sync RTKBase local NTRIP caster settings";
      wantedBy = [ "multi-user.target" ];
      after = [ "rtkbase-init.service" ];
      requires = [ "rtkbase-init.service" ];
      before = [
        "rtkbase_web.service"
        "str2str_local_ntrip_caster.service"
      ];
      serviceConfig = {
        Type = "oneshot";
        ExecStartPost = "-${pkgs.systemd}/bin/systemctl --no-block try-restart rtkbase_web.service str2str_local_ntrip_caster.service";
      };
      script = ''
        conf=${lib.escapeShellArg "${toString cfg.stateDir}/settings.conf"}
        (
          flock 9
          ${lib.optionalString (cfg.localNtripCaster.user != null) ''
            sed -i ${lib.escapeShellArg "s|^local_ntripc_user=.*|local_ntripc_user='${escapeSed cfg.localNtripCaster.user}'|"} "$conf"
          ''}
          ${lib.optionalString (cfg.localNtripCaster.password != null) ''
            sed -i ${lib.escapeShellArg "s|^local_ntripc_pwd=.*|local_ntripc_pwd='${escapeSed cfg.localNtripCaster.password}'|"} "$conf"
          ''}
          ${lib.optionalString (cfg.localNtripCaster.passwordFile != null) ''
            if [ -r ${lib.escapeShellArg (toString cfg.localNtripCaster.passwordFile)} ]; then
              pwd="$(tr -d '\r\n' < ${lib.escapeShellArg (toString cfg.localNtripCaster.passwordFile)})"
              escaped_pwd="$(printf '%s' "$pwd" | sed -e 's/[\\&|]/\\&/g')"
              sed -i "s|^local_ntripc_pwd=.*|local_ntripc_pwd='$escaped_pwd'|" "$conf"
            fi
          ''}
          ${lib.optionalString (cfg.localNtripCaster.port != null) ''
            sed -i ${lib.escapeShellArg "s|^local_ntripc_port=.*|local_ntripc_port='${toString cfg.localNtripCaster.port}'|"} "$conf"
          ''}
          ${lib.optionalString (cfg.localNtripCaster.mountPoint != null) ''
            sed -i ${lib.escapeShellArg "s|^local_ntripc_mnt_name=.*|local_ntripc_mnt_name='${escapeSed cfg.localNtripCaster.mountPoint}'|"} "$conf"
          ''}
          ${lib.optionalString (cfg.localNtripCaster.enable && cfg.localNtripCaster.mountPoint == null) ''
            sed -i -E ${lib.escapeShellArg "s|^local_ntripc_mnt_name=(''|)$|local_ntripc_mnt_name='BASE'|"} "$conf"
          ''}
          chmod 0640 "$conf"
          chown ${lib.escapeShellArg "${cfg.user}:${cfg.group}"} "$conf"
        ) 9>${lib.escapeShellArg "${toString cfg.stateDir}/.settings.lock"}
      '';
      path = [
        pkgs.coreutils
        pkgs.gnused
        pkgs.util-linux
      ];
    };

    systemd.paths.rtkbase-local-caster-sync = lib.mkIf (cfg.localNtripCaster.passwordFile != null) {
      wantedBy = [ "multi-user.target" ];
      pathConfig.PathChanged = cfg.localNtripCaster.passwordFile;
    };

    systemd.services.rtkbase-init = {
      description = "Initialize and update mutable RTKBase state directory";
      wantedBy = [ "multi-user.target" ];
      before = [
        "rtkbase_web.service"
        "str2str_tcp.service"
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStartPost = "-${pkgs.systemd}/bin/systemctl --no-block try-restart rtkbase_web.service str2str_tcp.service str2str_ntrip_A.service str2str_ntrip_B.service str2str_local_ntrip_caster.service str2str_rtcm_svr.service str2str_rtcm_serial.service str2str_file.service";
      };
      script = ''
        stamp="${cfg.stateDir}/.nix-package"
        current_pkg="${cfg.package}"

        if [ ! -e "${cfg.stateDir}/web_app/server.py" ] || [ "$(cat "$stamp" 2>/dev/null || true)" != "$current_pkg" ]; then
          for item in ${cfg.package}/share/rtkbase/*; do
            name="$(basename "$item")"
            case "$name" in
              settings.conf|data|logs)
                continue
                ;;
            esac
            rm -rf "${cfg.stateDir}/$name"
            cp -R "$item" "${cfg.stateDir}/$name"
          done
          chmod -R u+w "${cfg.stateDir}"
          printf '%s\n' "$current_pkg" > "$stamp"
          chown -R ${cfg.user}:${cfg.group} "${cfg.stateDir}"
        fi

        if [ ! -e "${cfg.stateDir}/settings.conf" ]; then
          cp "${cfg.stateDir}/settings.conf.default" "${cfg.stateDir}/settings.conf"
          ${pkgs.gnused}/bin/sed -i \
            ${lib.concatStringsSep " \\\n            " sedEdits} \
            "${cfg.stateDir}/settings.conf"
          chmod 0640 "${cfg.stateDir}/settings.conf"
          chown ${cfg.user}:${cfg.group} "${cfg.stateDir}/settings.conf"
        else
          new_version="$(${pkgs.gnugrep}/bin/grep -m1 '^version=' "${cfg.stateDir}/settings.conf.default" || true)"
          new_checkpoint="$(${pkgs.gnugrep}/bin/grep -m1 '^checkpoint_version=' "${cfg.stateDir}/settings.conf.default" || true)"
          if [ -n "$new_version" ]; then
            ${pkgs.gnused}/bin/sed -i "s|^version=.*|$new_version|" "${cfg.stateDir}/settings.conf"
          fi
          if [ -n "$new_checkpoint" ]; then
            ${pkgs.gnused}/bin/sed -i "s|^checkpoint_version=.*|$new_checkpoint|" "${cfg.stateDir}/settings.conf"
          fi
          chmod 0640 "${cfg.stateDir}/settings.conf"
          chown ${cfg.user}:${cfg.group} "${cfg.stateDir}/settings.conf"
        fi
      '';
    };

    # Upstream-compatible web service name (with rtkbase-web alias)
    systemd.services.rtkbase_web = {
      description = "RTKBase Web Server";
      aliases = [ "rtkbase-web.service" ];
      wantedBy = [ "multi-user.target" ];
      after = [
        "network-online.target"
        "rtkbase-init.service"
      ];
      wants = [ "network-online.target" ];
      requires = [ "rtkbase-init.service" ];
      environment.rtkbase_path = toString cfg.stateDir;
      path = [
        pkgs.systemd
        pkgs.procps
        pkgs.psmisc
        pkgs.socat
        cfg.rtklibPackage
      ];

      serviceConfig = {
        User = cfg.user;
        Group = cfg.group;
        WorkingDirectory = cfg.stateDir;
        ExecStart = "${cfg.package}/bin/rtkbase-web";
        Restart = "on-failure";
        RestartSec = 30;
        AmbientCapabilities = lib.optional (cfg.port < 1024) "CAP_NET_BIND_SERVICE";
        CapabilityBoundingSet = lib.optional (cfg.port < 1024) "CAP_NET_BIND_SERVICE";
        ReadWritePaths = [
          cfg.stateDir
          "/var/tmp"
        ];
      };
    };

    # Upstream-compatible service names expected by RTKBase web_app/server.py
    systemd.services.str2str_tcp = mkStr2StrService {
      description = "RTKBase main str2str TCP stream";
      castArgs = "in_serial out_tcp";
      wantedBy = lib.optional cfg.enableMainService "multi-user.target";
    };

    systemd.services.str2str_ntrip_A = mkStr2StrService {
      description = "RTKBase NTRIP A caster stream";
      castArgs = "in_tcp out_caster_A";
      extraAfter = [
        "str2str_tcp.service"
        "network-online.target"
      ];
      extraRequires = [ "str2str_tcp.service" ];
      extraWants = [ "network-online.target" ];
    };

    systemd.services.str2str_ntrip_B = mkStr2StrService {
      description = "RTKBase NTRIP B caster stream";
      castArgs = "in_tcp out_caster_B";
      extraAfter = [
        "str2str_tcp.service"
        "network-online.target"
      ];
      extraRequires = [ "str2str_tcp.service" ];
      extraWants = [ "network-online.target" ];
    };

    systemd.services.str2str_local_ntrip_caster = mkStr2StrService {
      description = "RTKBase local NTRIP caster";
      castArgs = "in_tcp out_local_caster";
      wantedBy = lib.optional cfg.localNtripCaster.enable "multi-user.target";
      extraAfter = [
        "str2str_tcp.service"
      ]
      ++ lib.optional hasLocalCasterConfig "rtkbase-local-caster-sync.service";
      extraRequires = [ "str2str_tcp.service" ];
      extraServiceConfig =
        let
          cap = lib.optional (
            cfg.localNtripCaster.port != null && cfg.localNtripCaster.port < 1024
          ) "CAP_NET_BIND_SERVICE";
        in
        lib.optionalAttrs (cap != [ ]) {
          AmbientCapabilities = cap;
          CapabilityBoundingSet = cap;
        };
    };

    systemd.services.str2str_rtcm_svr = mkStr2StrService {
      description = "RTKBase RTCM TCP server";
      castArgs = "in_tcp out_rtcm_svr";
      extraAfter = [ "str2str_tcp.service" ];
      extraRequires = [ "str2str_tcp.service" ];
    };

    systemd.services.str2str_rtcm_serial = mkStr2StrService {
      description = "RTKBase RTCM serial output";
      castArgs = "in_tcp out_rtcm_serial";
      extraAfter = [ "str2str_tcp.service" ];
      extraRequires = [ "str2str_tcp.service" ];
    };

    systemd.services.str2str_file = mkStr2StrService {
      description = "RTKBase local GNSS raw file logger";
      castArgs = "in_tcp out_file";
      extraAfter = [ "str2str_tcp.service" ];
      extraRequires = [ "str2str_tcp.service" ];
    };

    systemd.services.rtkbase_raw2nmea = {
      description = "RTKBase raw GNSS to NMEA TCP converter";
      after = [
        "rtkbase-init.service"
        "str2str_tcp.service"
      ];
      requires = [ "rtkbase-init.service" ];
      environment.rtkbase_path = toString cfg.stateDir;
      path = [
        pkgs.bash
        pkgs.coreutils
        pkgs.gnugrep
        pkgs.gnused
        pkgs.gawk
        pkgs.systemd
        cfg.rtklibPackage
      ];
      serviceConfig = {
        Type = "simple";
        User = cfg.user;
        Group = cfg.group;
        WorkingDirectory = cfg.stateDir;
        ExecStart = "${pkgs.bash}/bin/bash ${cfg.stateDir}/tools/raw2nmea/raw2nmea.sh";
        Restart = "on-failure";
        RestartSec = 30;
        ProtectHome = "read-only";
        ProtectSystem = "strict";
        ReadWritePaths = [ cfg.stateDir ];
      };
    };

    systemd.services.rtkbase_gnss_web_proxy = {
      description = "RTKBase reverse proxy for GNSS receiver web server";
      after = [
        "network-online.target"
        "rtkbase-init.service"
      ];
      wants = [ "network-online.target" ];
      requires = [ "rtkbase-init.service" ];
      environment.rtkbase_path = toString cfg.stateDir;
      serviceConfig = {
        User = cfg.user;
        Group = cfg.group;
        WorkingDirectory = cfg.stateDir;
        ExecStart = "${cfg.package}/bin/rtkbase-gnss-web-proxy";
        Restart = "on-failure";
        RestartSec = 30;
        ProtectHome = "read-only";
        ProtectSystem = "strict";
        ReadWritePaths = [
          cfg.stateDir
          "/var/tmp"
        ];
      };
    };

    systemd.timers.rtkbase_archive = {
      description = "Run rtkbase_archive.service daily at 04:00";
      wantedBy = lib.optional cfg.enableArchiveTimer "timers.target";
      timerConfig = {
        OnCalendar = "*-*-* 04:00:00";
        Persistent = true;
      };
    };

    systemd.services.rtkbase_archive = {
      description = "Archive and clean RTKBase data";
      after = [ "rtkbase-init.service" ];
      requires = [ "rtkbase-init.service" ];
      environment.rtkbase_path = toString cfg.stateDir;
      serviceConfig = {
        Type = "oneshot";
        User = cfg.user;
        Group = cfg.group;
        WorkingDirectory = cfg.stateDir;
        ExecStart = "${pkgs.bash}/bin/bash ${cfg.stateDir}/archive_and_clean.sh";
        ProtectHome = "read-only";
        ProtectSystem = "strict";
        ReadWritePaths = [ cfg.stateDir ];
      };
      path = [
        pkgs.bash
        pkgs.coreutils
        pkgs.findutils
        pkgs.gawk
        pkgs.gnugrep
        pkgs.zip
      ];
    };
  };
}
