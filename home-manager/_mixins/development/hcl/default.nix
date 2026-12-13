{
  config,
  lib,
  pkgs,
  vars,
  ...
}:
let
  tofuFormatter = {
    external = {
      command = "${pkgs.opentofu}/bin/tofu";
      arguments = [
        "fmt"
        "-"
      ];
    };
  };
in
lib.mkIf vars.is.workstation {
  home = {
    packages =
      with pkgs;
      [
        opentofu
      ]
      ++ lib.optionals config.programs.zed-editor.enable [
        tflint
        tofu-ls
      ];
  };

  programs = {
    zed-editor = lib.mkIf config.programs.zed-editor.enable {
      extensions = [
        "opentofu"
        "tflint"
      ];
      userSettings = {
        file_types = {
          HCL = [
            "hcl"
          ];
          OpenTofu = [
            "tf"
            "tofu"
          ];
          "OpenTofu Vars" = [
            "tfvars"
          ];
        };
        languages = {
          HCL = {
            formatter = tofuFormatter;
          };
          OpenTofu = {
            formatter = tofuFormatter;
            language_servers = [
              "tofu-ls"
              "tflint"
            ];
          };
          "OpenTofu Vars" = {
            formatter = tofuFormatter;
            language_servers = [
              "tofu-ls"
            ];
          };
        };
        lsp = {
          tofu-ls = {
            initialization_options = {
              experimentalFeatures = {
                prefillRequiredFields = true;
              };
              tofu = {
                path = "${pkgs.opentofu}/bin/tofu";
              };
            };
          };
          tflint = { };
        };
      };
    };
  };
}
