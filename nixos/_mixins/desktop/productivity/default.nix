{ lib, options, ... }:
{
  config = lib.optionalAttrs (options ? homebrew) {
    homebrew = {
      casks = [
        "tinycast" # a native macOS launcher built for productivity
      ];
    };
  };
}
