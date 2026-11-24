{
  config,
  lib,
  ...
}:
{
  programs = {
    direnv = {
      enable = true;
      nix-direnv = {
        enable = true;
      };
    };
    devenv = lib.mkIf config.vars.is.workstation {
      enable = true;
    };
    zed-editor = lib.mkIf config.programs.zed-editor.enable {
      userSettings = {
        load_direnv = "shell_hook";
      };
    };
  };
}
