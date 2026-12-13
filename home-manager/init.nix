{ vars, ... }:

{
  users.users."${vars.username}" =
    if vars.is.darwin then
      {
        home = vars.homeDir;
      }
    else
      {
        isNormalUser = true;
        openssh.authorizedKeys.keys = vars.authorizedKeys;
        extraGroups = [
          "wheel"
        ];
      };

  home-manager = {
    extraSpecialArgs = { inherit vars; };

    users."${vars.username}" =
      { ... }:
      {
        imports = [
          ./default.nix
        ];

        home = {
          username = vars.username;
          homeDirectory = vars.homeDir;
          stateVersion = vars.homeStateVersion;
        };
      };

    backupFileExtension = "before-home-manager";
  };
}
