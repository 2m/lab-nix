{
  lib,
  vars,
  ...
}:
{
  config = lib.mkMerge [
    {
      networking.hostName = vars.hostname;
    }
    (lib.optionalAttrs vars.is.linux {
      # publish and resolve *.local addresses
      services.avahi = {
        enable = true;
        nssmdns4 = true;
        settings.publish = {
          "disable-publishing" = false;
          "disable-user-service-publishing" = false;
          "publish-addresses" = true;
          "publish-domain" = true;
          "publish-hinfo" = true;
          "publish-workstation" = true;
        };
      };

      networking = {
        networkmanager.enable = true;
        nameservers = [
          "1.1.1.1"
          "8.8.8.8"
        ];
        firewall.enable = true;
      };
    })
  ];
}
