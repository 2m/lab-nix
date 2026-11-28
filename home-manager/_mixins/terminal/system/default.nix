{
  pkgs, ...
}:
{
  home = {
    packages = [
      pkgs.bat
      pkgs.dua
      pkgs.btop
      pkgs.wget
      pkgs.xh
      pkgs.jq
    ];
  };
}
