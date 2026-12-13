{
  lib,
  vars,
  ...
}:
{
  config = lib.mkMerge [
    {
      time.timeZone = "Europe/Vilnius";
    }
    (lib.optionalAttrs vars.is.linux {
      swapDevices = [
        {
          device = "/swapfile";
          size = 4 * 1024;
        }
      ];
    })
  ];
}
