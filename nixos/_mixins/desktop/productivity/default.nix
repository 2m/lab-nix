{ lib, vars, ... }:
{
  config = lib.optionalAttrs (vars.is.workstation && vars.is.darwin) {
    homebrew = {
      casks = [
        "tinycast" # a native macOS launcher built for productivity
      ];
    };
  };
}
