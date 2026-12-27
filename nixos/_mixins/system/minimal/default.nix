{
  lib,
  vars,
  ...
}:
{
  config = lib.mkMerge [
    (lib.optionalAttrs vars.is.linux {
      # Prevent graphical modules from pulling in speech-dispatcher + mbrola (~650 MB)
      services.speechd.enable = lib.mkDefault false;

      # Strip documentation and default packages (perl, rsync, strace)
      documentation = {
        doc.enable = lib.mkDefault false;
        info.enable = lib.mkDefault false;
      };

      # no perl, rsync and strace
      environment.defaultPackages = lib.mkDefault [ ];

      system.tools.nixos-generate-config.enable = lib.mkDefault false;
      programs.command-not-found.enable = lib.mkDefault false;
    })
    (lib.optionalAttrs (vars.is.server && vars.is.linux) {
      # Avoid pulling mesa/llvm, pipewire/gstreamer/python, and libinput on headless servers
      hardware.graphics.enable = lib.mkDefault false;
      services.pipewire.enable = lib.mkDefault false;
      services.libinput.enable = lib.mkDefault false;

      # Disable fontconfig and default font packages on headless servers
      fonts = {
        enableDefaultPackages = lib.mkDefault false;
        fontconfig.enable = lib.mkDefault false;
      };

      # Do not pin the ~340 MB nixpkgs source tree in /etc/nix/registry.json on servers
      nixpkgs.flake = {
        setFlakeRegistry = lib.mkDefault false;
        setNixPath = lib.mkDefault false;
      };
    })
  ];
}
