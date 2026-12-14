# Standalone schema for per-host static variables, evaluated via `mkVars` in
# flake.nix and passed into system and Home Manager modules via `specialArgs.vars`.
{ config, lib, ... }:

{
  options.vars = {
    fqdn = lib.mkOption {
      type = lib.types.str;
      description = "Full domain name of this machine";
    };

    hostname = lib.mkOption {
      type = lib.types.str;
      description = "Local hostname of this machine";
    };

    username = lib.mkOption {
      type = lib.types.str;
      description = "Main username of this machine";
    };

    kind = lib.mkOption {
      type = lib.types.enum [
        "workstation"
        "server"
      ];
      description = "Kind of this machine";
    };

    platform = lib.mkOption {
      type = lib.types.str;
      description = "Architecture string (e.g. \"x86_64-linux\", \"aarch64-darwin\") of this machine";
    };

    homeStateVersion = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Home Manager state version for this machine (should stay at the version originally installed)";
    };

    memorySize = lib.mkOption {
      type = lib.types.nullOr lib.types.ints.positive;
      default = null;
      description = "Physical RAM size of this machine in MiB (used to scale memory-sensitive settings like Nix download buffer)";
    };

    # --------------
    #  Derived vars
    # --------------

    authorizedKeys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        (lib.removeSuffix "\n" (builtins.readFile ./home-manager/includes/id_ecdsa.pub))
      ];
      description = "Authorized SSH keys for this machine";
      readOnly = true;
    };

    email = lib.mkOption {
      type = lib.types.str;
      default = "self@2m.lt";
      description = "Email to be used for git and elsewhere";
      readOnly = true;
    };

    tlsConfig = lib.mkOption {
      type = lib.types.str;
      default = ''
        tls /var/lib/acme/${config.vars.fqdn}/cert.pem /var/lib/acme/${config.vars.fqdn}/key.pem {
          protocols tls1.3
        }
      '';
      description = "TLS config to be used for Caddy virtual hosts";
      readOnly = true;
    };

    promptChar = lib.mkOption {
      type = lib.types.str;
      default = "λ";
      description = "Prompt character";
      readOnly = true;
    };

    os = lib.mkOption {
      type = lib.types.enum [
        "linux"
        "darwin"
      ];
      default = if lib.hasSuffix "-linux" config.vars.platform then "linux" else "darwin";
      description = "OS of this machine, derived from platform. Never set manually.";
      readOnly = true;
    };

    homeDir = lib.mkOption {
      type = lib.types.str;
      default =
        let
          suffix = if config.vars.is.darwin then "/Users" else "/home";
        in
        "${suffix}/${config.vars.username}";
      description = "Home directory of the main user";
      readOnly = true;
    };

    is = {
      server = lib.mkOption {
        type = lib.types.bool;
        default = config.vars.kind == "server";
        description = "Whether this machine is a server";
        readOnly = true;
      };

      workstation = lib.mkOption {
        type = lib.types.bool;
        default = config.vars.kind == "workstation";
        description = "Whether this machine is a workstation";
        readOnly = true;
      };

      darwin = lib.mkOption {
        type = lib.types.bool;
        default = config.vars.os == "darwin";
        description = "Whether this machine runs macOS (Darwin).";
        readOnly = true;
      };

      linux = lib.mkOption {
        type = lib.types.bool;
        default = config.vars.os == "linux";
        description = "Whether this machine runs Linux.";
        readOnly = true;
      };
    };
  };
}
