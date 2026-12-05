{
  pkgs, ...
}:
{
  home = {
    packages =
    with pkgs;
    [
      bat
      dua
      btop
      wget
      xh
      jq
    ];
  };
}
