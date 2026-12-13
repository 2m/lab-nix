{
  config,
  lib,
  pkgs,
  vars,
  ...
}:
lib.mkIf vars.is.workstation {
  home = {
    packages =
      with pkgs;
      [
        scala-cli
        (stdenv.mkDerivation {
          name = "scala";
          version = scala-cli.version;
          buildCommand = ''
            mkdir -p $out/bin
            ln -s ${lib.getExe scala-cli} $out/bin/scala
          '';
        })
      ]
      ++ lib.optionals config.programs.zed-editor.enable [
        metals
      ];
  };

  programs = {
    zed-editor = lib.mkIf config.programs.zed-editor.enable {
      userSettings = {
        languages = {
          Scala = {
            language_servers = [
              "metals"
            ];
          };
        };
        lsp = {
          metals = {
            binary = {
              arguments = [
                "-Dmetals.http=on"
              ];
            };
            initialization_options = {
              isHttpEnabled = true;
            };
            settings = {
              autoImportBuilds = "all";
            };
            format_on_save = "on";
          };
        };
      };
      extensions = [
        "metals-zed"
      ];
    };
  };
}
