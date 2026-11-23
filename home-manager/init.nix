{ config, ... }:

{
  users.users."${config.vars.username}" =
    if config.vars.is.darwin then
      {
        home = config.vars.homeDir;
      }
    else
      {
        isNormalUser = true;
        openssh.authorizedKeys.keys = config.vars.authorizedKeys;
        extraGroups = [
          "wheel"
        ];
      };

  home-manager = {
    users."${config.vars.username}" =
      { ... }:
      {
        imports = [
          ../${config.vars.hostname}/vars.nix
          ./default.nix
        ];

        home = {
          username = config.vars.username;
          homeDirectory = config.vars.homeDir;
          stateVersion = config.vars.homeStateVersion;
        };
      };

    backupFileExtension = "before-home-manager";
  };
}
