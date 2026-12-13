{
  config,
  lib,
  pkgs,
  ...
}:
let
  ageDir = "${config.home.homeDirectory}/.config/age";
  keyFile = "${ageDir}/key.txt";
  pubFile = "${ageDir}/key.pub";
  ageKeygen = lib.getExe' pkgs.age "age-keygen";
  chmod = lib.getExe' pkgs.coreutils "chmod";
  install = lib.getExe' pkgs.coreutils "install";
in
{
  age.identityPaths = [
    keyFile
    "${config.home.homeDirectory}/.ssh/id_ed25519" # temporary fallback during PQ migration
  ];

  # runs after writeBoundary and before linkGeneration,
  # guaranteeing the key exists before both Linux reloadSystemd and macOS setupLaunchAgents
  home.activation.ageUserKey = lib.hm.dag.entryBetween [ "linkGeneration" ] [ "writeBoundary" ] ''
    if [ ! -f "${keyFile}" ]; then
      run ${install} -d -m 0700 "${ageDir}"
      (
        umask 0077
        run ${ageKeygen} -o "${keyFile}"
      )
      run ${chmod} 0600 "${keyFile}"
    fi
    if [ ! -f "${pubFile}" ]; then
      run ${ageKeygen} -y -o "${pubFile}" "${keyFile}"
      run ${chmod} 0644 "${pubFile}"
    fi
  '';
}
