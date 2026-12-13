{
  config,
  lib,
  vars,
  ...
}:
{
  config = lib.mkMerge [
    {
      services.openssh = {
        enable = true;
        extraConfig = ''
          AllowAgentForwarding yes
        '';
      };

      users.users."root".openssh.authorizedKeys.keys = vars.authorizedKeys;
    }
    (lib.optionalAttrs vars.is.linux {
      # let you SSH in over the public internet
      networking.firewall.allowedTCPPorts = config.services.openssh.ports;
    })
  ];
}
