{
  config,
  lib,
  pkgs,
  ...
}:
{
  home = {
    packages =
      with pkgs;
      [
        yq-go # Terminal `jq` for YAML
      ]
      ++ lib.optionals config.programs.zed-editor.enable [
        yaml-language-server
        yamlfmt
        yamllint
      ];
  };

  programs = {
    zed-editor = lib.mkIf config.programs.zed-editor.enable {
      userSettings = {
        languages = {
          YAML = {
            format_on_save = "off";
          };
        };
        lsp = {
          yaml-language-server = {
            settings = {
              yaml = {
                # disables enforcing alphabetical ordering of keys in maps
                keyOrdering = false;
              };
            };
          };
        };
      };
    };
  };
}
