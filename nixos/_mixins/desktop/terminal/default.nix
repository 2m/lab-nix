{ lib, options, ... }:
{
  config = lib.optionalAttrs (options ? homebrew) {
    # homebrew = {
    #   taps = [
    #     "menemy/macuake"
    #   ];
    #   casks = [
    #     "menemy/macuake/macuake"
    #   ];
    # };
  };
}
