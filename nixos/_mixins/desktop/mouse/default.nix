{ lib, vars, ... }:
{
  config = lib.optionalAttrs (vars.is.workstation && vars.is.darwin) {
    homebrew.casks = [
      "linearmouse" # customize mouse and trackpad behavior independently
    ];

    home-manager.users.${vars.username} = {
      softFiles."Library/Application Support/linearmouse/linearmouse.json" = ./linearmouse.json;
    };
  };
}
