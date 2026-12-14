{
  config,
  lib,
  pkgs,
  vars,
  ...
}:
let
  maxDownloadBufferSize = 500 * 1024 * 1024; # 500 MiB
  downloadBufferSize =
    if vars.memorySize == null then
      maxDownloadBufferSize
    else
      lib.min maxDownloadBufferSize (vars.memorySize * 1024 * 1024 / 16);
in
{
  config = lib.mkMerge [
    {
      environment.systemPackages = with pkgs; [
        git # for pushing initial nixos config
      ];

      # speedup system builds
      documentation.enable = false;
    }
    (lib.optionalAttrs vars.is.linux {
      documentation.nixos.enable = false;

      # Prepare /etc/nixos as a push-ready git repo for onboarding & deploys
      system.activationScripts.etcNixosGit.text = ''
        if [ ! -d /etc/nixos/.git ]; then
          ${pkgs.coreutils}/bin/mkdir -p /etc/nixos
          ${pkgs.git}/bin/git -C /etc/nixos init -b main
        fi
        ${pkgs.git}/bin/git -C /etc/nixos config receive.denyCurrentBranch updateInstead
      '';

      age.secrets.nix_ci_token.file = ../../../../secrets/nix_ci_token.age;

      nix.settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        download-buffer-size = downloadBufferSize;

        # nix-ci cache
        trusted-users = [
          "root"
          vars.username
        ]; # so non-root can use netrc-file setting
        netrc-file = config.age.secrets.nix_ci_token.path;
        substituters = [
          "https://cache.nix-ci.com"
        ];
        trusted-public-keys = [
          "nix-ci:g3xV5BDTLtIBZr/A00IU1x0EtKKlb7YLgBN2SgYgM6A="
        ];
      };
    })
    (lib.optionalAttrs vars.is.darwin {
      determinateNix = {
        customSettings = {
          download-buffer-size = downloadBufferSize;

          # nix-ci cache
          extra-substituters = [
            "https://cache.nix-ci.com"
          ];
          extra-trusted-public-keys = [
            "nix-ci:g3xV5BDTLtIBZr/A00IU1x0EtKKlb7YLgBN2SgYgM6A="
          ];
        };

        determinateNixd = {
          authentication.additionalNetrcSources = [
            # nix-ci cache
            "${vars.homeDir}/.netrc"
          ];
        };
      };
    })
  ];
}
