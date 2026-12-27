{
  config,
  lib,
  pkgs,
  vars,
  ...
}:
let
  ageDir = "/etc/age";
  keyFile = "${ageDir}/key.txt";
  pubFile = "${ageDir}/key.pub";
  ageKeygen = lib.getExe' pkgs.age "age-keygen";
  chmod = lib.getExe' pkgs.coreutils "chmod";
  install = lib.getExe' pkgs.coreutils "install";

  generateHostKey = ''
    if [ ! -f "${keyFile}" ]; then
      ${install} -d -m 0755 -o 0 -g 0 "${ageDir}"
      (
        umask 0077
        ${ageKeygen} -o "${keyFile}"
      )
      ${chmod} 0400 "${keyFile}"
    fi
    if [ ! -f "${pubFile}" ]; then
      ${ageKeygen} -y -o "${pubFile}" "${keyFile}"
      ${chmod} 0644 "${pubFile}"
    fi
  '';
in
{
  age.identityPaths = [ keyFile ];

  system.activationScripts =
    if vars.is.linux then
      lib.mkMerge [
        {
          ageHostKey.text = generateHostKey;
        }
        # agenixInstall is only defined when the host has at least one secret and
        # agenix is using activationScripts (not systemd-sysusers / userborn,
        # where agenix-install-secrets.service runs after activationScripts).
        (lib.mkIf (config.age.enable && !config.systemd.sysusers.enable && !config.services.userborn.enable)
          {
            # always run agenix after we are sure keys are there
            agenixInstall.deps = [ "ageHostKey" ];
          }
        )
      ]
    else
      {
        # runs as root before launchd starts activate-agenix,
        # so always before agenix and no explicit ordering needed
        extraActivation.text = generateHostKey;
      };
}
