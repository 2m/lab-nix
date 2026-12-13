{
  pkgs,
  vars,
  ...
}:
{
  fonts.packages =
    with pkgs;
    [

    ]
    ++ lib.optionals vars.is.workstation [
      nerd-fonts.fira-code
    ];
}
