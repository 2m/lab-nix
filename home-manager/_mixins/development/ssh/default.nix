{
  config,
  lib,
  pkgs,
  ...
}:
let
  codeSigningKeyFile = ../../../includes/id_ecdsa.pub;
  ssh-load = pkgs.writeShellScriptBin "ssh-load" ''
    set -euo pipefail
    for ref in op://ssh/id_ecdsa/id_ecdsa op://ssh/id_ed25519/id_ed25519; do
      key=$(op read "$ref")
      printf '%s\n' "$key" | ${lib.getExe' pkgs.openssh "ssh-add"} -
    done
  '';
in
{
  config = lib.mkIf config.vars.is.workstation {
    home.packages = [ ssh-load ];

    services.ssh-agent.enable = true;

    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;

      includes = lib.optionals config.vars.is.darwin [
        "${config.vars.homeDir}/.colima/ssh_config"
      ];

      settings = {
        "linux.fortuna.2m.lt" = {
          HostName = "linux.fortuna.2m.lt";
          User = "martynas";
          ForwardX11 = true;
          ForwardX11Trusted = true;
        };

        "eglute.local" = {
          HostName = "eglute.local";
          User = "martynas";
        };

        "openmower.2m.lt" = {
          HostName = "openmower.2m.lt";
          User = "openmower";
        };

        "hassio.ginkunai.2m.lt" = {
          ForwardAgent = true;
        };

        "hassio.kambarys.2m.lt" = {
          ForwardAgent = true;
        };

        "lab.2m.lt" = {
          ForwardAgent = true;
          AddKeysToAgent = "yes";
        };

        "github.com" = {
          IdentityFile = "${codeSigningKeyFile}";
          IdentitiesOnly = true;
        };

        "gitlab.com" = {
          IdentityFile = "${codeSigningKeyFile}";
          IdentitiesOnly = true;
        };
      };
    };
  };
}
