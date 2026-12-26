{
  pkgs, ...
}:
{
  home = {
    packages =
    with pkgs;
    [
      whosthere
      trippy # better traceroute
    ];
  };
}
