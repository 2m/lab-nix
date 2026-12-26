{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.watcharr;
  jsonFormat = pkgs.formats.json { };

  mergedSettings =
    {
      JWT_SECRET = "@JWT_SECRET@";
      DEFAULT_COUNTRY = "US";
      SIGNUP_ENABLED = true;
    }
    // cfg.settings
    // {
      HEADER_AUTH = {
        enabled = cfg.headerAuth.enable;
        headerName = cfg.headerAuth.headerName;
        autoLogin = cfg.headerAuth.autoLogin;
        logoutUrl = cfg.headerAuth.logoutUrl;
      };
    };

  settingsFile = jsonFormat.generate "watcharr-settings.json" mergedSettings;
in
{
  options.services.watcharr = {
    enable = lib.mkEnableOption "Self-hostable watched list (movies, TV, anime, games)";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../../pkgs/watcharr { };
      description = "watcharr package to run.";
    };

    uiPort = lib.mkOption {
      type = lib.types.int;
      default = 3080; # this is hardcoded in watcharr
      description = "port that watcharr runs on";
    };

    serverPort = lib.mkOption {
      type = lib.types.int;
      default = 3000; # this is hardcoded in watcharr
      description = "port that watcharr runs on";
    };

    dataDir = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/watcharr";
      description = "Mutable watcharr state directory.";
    };

    user = lib.mkOption {
      type = lib.types.str;
      default = "watcharr";
      description = "User running watcharr.";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "watcharr";
      description = "Group running watcharr.";
    };

    jwtSecretFile = lib.mkOption {
      type = lib.types.path;
      description = "Path to a file containing the JWT_SECRET used by watcharr to sign session tokens.";
    };

    headerAuth = {
      enable = lib.mkEnableOption "trusted header authentication (reverse proxy SSO)";

      headerName = lib.mkOption {
        type = lib.types.str;
        default = "";
        example = "X-User";
        description = "Name of the trusted HTTP header containing the authenticated username.";
      };

      autoLogin = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Whether the frontend should attempt automatic login when trusted header auth is enabled.";
      };

      logoutUrl = lib.mkOption {
        type = lib.types.str;
        default = "";
        example = "https://oauth.example.com/oauth2/sign_out";
        description = "URL to redirect the user to when logging out of the auth service.";
      };
    };

    settings = lib.mkOption {
      type = jsonFormat.type;
      default = { };
      description = "Additional settings written to watcharr.json.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = !cfg.headerAuth.enable || cfg.headerAuth.headerName != "";
        message = "services.watcharr.headerAuth.headerName must be set when services.watcharr.headerAuth.enable is true.";
      }
    ];
    users.groups.${cfg.group} = { };
    users.users.${cfg.user} = {
      isSystemUser = true;
      group = cfg.group;
    };

    systemd.tmpfiles.rules = [
      "d ${cfg.dataDir} 0750 ${cfg.user} ${cfg.group} - -"
    ];

    systemd.services.watcharr = {
      description = "Watcharr server";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];

      environment = {
        WATCHARR_DATA = toString cfg.dataDir;
      };
      path = [ pkgs.nodejs_24 ];

      preStart = ''
        ${pkgs.coreutils}/bin/install -m 600 ${settingsFile} "${cfg.dataDir}/watcharr.json"
        ${pkgs.replace-secret}/bin/replace-secret '@JWT_SECRET@' "$CREDENTIALS_DIRECTORY/jwt_secret" "${cfg.dataDir}/watcharr.json"
      '';

      serviceConfig = {
        Type = "simple";
        User = cfg.user;
        Group = cfg.group;
        LoadCredential = "jwt_secret:${cfg.jwtSecretFile}";

        # Run inside the store path so relative "./ui" resolves
        WorkingDirectory = cfg.package;

        # Prefer $out/bin/watcharr; fall back to $out/bin/server if needed
        ExecStart = "${cfg.package}/bin/Watcharr";

        Restart = "on-failure";
        RestartSec = "2s";

        # Hardening (unchanged)
        NoNewPrivileges = true;
        PrivateTmp = true;
        PrivateDevices = true;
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

        # Allow writes only to the data dir
        ReadWritePaths = [ cfg.dataDir ];
      };
    };
  };
}
