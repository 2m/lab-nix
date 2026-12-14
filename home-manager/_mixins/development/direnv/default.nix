{
  config,
  lib,
  vars,
  ...
}:
{
  programs = {
    direnv = lib.mkIf vars.is.workstation {
      enable = true;
      nix-direnv = {
        enable = true;
      };
    };
    devenv = lib.mkIf vars.is.workstation {
      enable = true;

      # disable fish integration for faster fish startup times
      # rely on direnv + nix-direnv and project specific .envrc
      enableFishIntegration = false;
    };
    zed-editor = lib.mkIf config.programs.zed-editor.enable {
      userSettings = {
        load_direnv = "shell_hook";
      };
    };
  };
}
