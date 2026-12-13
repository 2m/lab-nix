{
  config,
  lib,
  vars,
  ...
}:
{
  config = lib.mkMerge [
    {
      programs.nh = {
        enable = true;
        clean = {
          # nix-darwin's programs.nh.clean.enable asserts nix.enable (false with Determinate Nix),
          # so Darwin configures launchd.daemons.nh-clean below instead.
          enable = lib.mkDefault vars.is.linux;
          extraArgs = "--keep 10 --keep-since 14d";
        };
      };
    }
    (lib.optionalAttrs vars.is.darwin {
      launchd.daemons.nh-clean = {
        script = ''
          export PATH="/nix/var/nix/profiles/default/bin:/usr/bin:/bin"
          exec ${lib.getExe config.programs.nh.package} clean all ${config.programs.nh.clean.extraArgs}
        '';
        serviceConfig = {
          RunAtLoad = false;
          StartCalendarInterval = config.programs.nh.clean.interval;
          WorkingDirectory = "/var/root";
          LowPriorityIO = true;
          LowPriorityBackgroundIO = true;
          ProcessType = "Background";
        };
      };
    })
  ];
}
