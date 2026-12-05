{
  pkgs, ...
}:
{
  home = {
    packages =
    with pkgs;
    [
      whosthere
    ];
  };
}
