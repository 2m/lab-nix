{
  description = "2m systems NixOS configuration";

  inputs = {
    determinate = {
      url = "https://flakehub.com/f/DeterminateSystems/determinate/*";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixflix = {
      url = "github:kiriwalawren/nixflix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    intel-gpu-exporter = {
      url = "./flakes/intel-gpu-exporter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mikrotik-exporter = {
      url = "./flakes/mikrotik-exporter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rtkbase = {
      url = "./flakes/rtkbase";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    galmon = {
      url = "./flakes/galmon";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    watcharr = {
      url = "./flakes/watcharr";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    alacritty-theme = {
      url = "github:alexghr/alacritty-theme.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    musnix = {
      url = "github:musnix/musnix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vicinae = {
      url = "github:vicinaehq/vicinae";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia-shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-colors = {
      url = "github:misterio77/nix-colors";
    };

    nixpkgs-patcher.url = "github:gepbird/nixpkgs-patcher";
    # nixpkgs-patch-cookcli = {
    #   url = "https://github.com/NixOS/nixpkgs/pull/552347.diff";
    #   flake = false;
    # };

    matthew-hardware = {
      url = "git+https://codeberg.org/matthewcroughan/matthew-hardware.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    chirpstack = {
      url = "github:2m/blazing-cluster/fix/chirpstack-flake-2m?dir=flakes/chirpstack-network-server";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    let
      mkVars =
        hostVars:
        (inputs.nixpkgs.lib.evalModules {
          modules = [
            ./vars.nix
            hostVars
          ];
        }).config.vars;

      nixosConfigurations = {
        lab-hb =
          let
            vars = mkVars ./lab-hb/vars.nix;
          in
          inputs.nixpkgs-patcher.lib.nixosSystem {
            system = vars.platform;
            modules = [
              ./lab-hb/configuration.nix
              inputs.home-manager.nixosModules.home-manager
              {
                home-manager.useGlobalPkgs = true;
                home-manager.useUserPackages = true;
                home-manager.sharedModules = [ inputs.agenix.homeManagerModules.default ];
              }
              inputs.agenix.nixosModules.default
              inputs.nixflix.nixosModules.default
              inputs.intel-gpu-exporter.nixosModules.default
              inputs.watcharr.nixosModules.default
            ];
            specialArgs = inputs // {
              inherit vars;
            };
          };
        darwix =
          let
            vars = mkVars ./darwix/vars.nix;
          in
          inputs.nixpkgs-patcher.lib.nixosSystem {
            system = vars.platform;
            modules = [
              ./darwix/configuration.nix
              inputs.home-manager.nixosModules.home-manager
              {
                home-manager.useGlobalPkgs = true;
                home-manager.useUserPackages = true;
                home-manager.sharedModules = [
                  inputs.agenix.homeManagerModules.default
                  inputs.niri.homeModules.niri
                  inputs.vicinae.homeManagerModules.default
                  inputs.noctalia.homeModules.default
                  inputs.nix-colors.homeManagerModules.default
                ];
              }
              inputs.agenix.nixosModules.default
              {
                nixpkgs.overlays = [
                  inputs.alacritty-theme.overlays.default
                ];
              }
            ];
            specialArgs = inputs // {
              inherit vars;
            };
          };
        lab-rpi =
          let
            vars = mkVars ./lab-rpi/vars.nix;
          in
          inputs.nixpkgs-patcher.lib.nixosSystem {
            system = vars.platform;
            modules = [
              ./lab-rpi/configuration.nix
              inputs.home-manager.nixosModules.home-manager
              {
                home-manager.useGlobalPkgs = true;
                home-manager.useUserPackages = true;
                home-manager.sharedModules = [ inputs.agenix.homeManagerModules.default ];
              }
              inputs.agenix.nixosModules.default
              inputs.mikrotik-exporter.nixosModules.default
              inputs.rtkbase.nixosModules.default
              inputs.chirpstack.nixosModules.chirpstack-network-server
              inputs.chirpstack.nixosModules.chirpstack-gateway-bridge
            ];
            specialArgs = inputs // {
              inherit vars;
            };
          };
        gnss-base =
          let
            vars = mkVars ./gnss-base/vars.nix;
          in
          inputs.nixpkgs-patcher.lib.nixosSystem {
            system = vars.platform;
            modules = [
              ./gnss-base/configuration.nix
              inputs.agenix.nixosModules.default
              inputs.rtkbase.nixosModules.default
              inputs.galmon.nixosModules.default
            ];
            specialArgs = inputs // {
              inherit vars;
            };
          };
        gnss-base-vm = gnssBaseVm.nixosConfiguration;
      };

      gnssBaseVm = import ./gnss-base/vm.nix {
        inherit (nixosConfigurations) gnss-base;
        hostPkgs = inputs.nixpkgs.legacyPackages.aarch64-darwin;
      };

      nurChecks =
        system:
        let
          pkgs = inputs.nixpkgs.legacyPackages.${system};
          inherit (pkgs) lib;
        in
        lib.mapAttrs' (name: lib.nameValuePair "nur-${name}") (
          lib.filterAttrs (_: lib.isDerivation) (import ./nur.nix { inherit pkgs; })
        );

      formatter = builtins.mapAttrs (_system: pkgs: pkgs.nixfmt-tree) inputs.nixpkgs.legacyPackages;

      fmtCheck =
        system:
        let
          pkgs = inputs.nixpkgs.legacyPackages.${system};
          inherit (pkgs) lib;
          nixFiles = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.fileFilter (file: file.hasExt "nix") ./.;
          };
        in
        pkgs.runCommand "fmt-check" { } ''
          cp -r --no-preserve=mode ${nixFiles} src
          ${lib.getExe formatter.${system}} --ci --walk filesystem --tree-root src
          touch $out
        '';
    in
    {
      inherit nixosConfigurations;

      darwinConfigurations."carla" =
        let
          vars = mkVars ./carla/vars.nix;
        in
        inputs.nix-darwin.lib.darwinSystem {
          system = vars.platform;
          modules = [
            ./carla/configuration.nix
            inputs.determinate.darwinModules.default
            inputs.home-manager.darwinModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.sharedModules = [ inputs.agenix.homeManagerModules.default ];
            }
            inputs.agenix.nixosModules.default
            {
              nixpkgs.overlays = [
                inputs.alacritty-theme.overlays.default
              ];
            }
          ];
          specialArgs = inputs // {
            inherit vars;
          };
        };

      inherit formatter;

      packages.aarch64-linux.gnss-base-image =
        nixosConfigurations.gnss-base.config.system.build.image-with-pmbr;

      packages.aarch64-darwin.gnss-base-vm = gnssBaseVm.package;

      apps.aarch64-darwin.gnss-base-vm = {
        type = "app";
        program = "${inputs.self.packages.aarch64-darwin.gnss-base-vm}/bin/gnss-base-vm";
      };

      checks.x86_64-linux = {
        fmt = fmtCheck "x86_64-linux";
        lab-hb = nixosConfigurations.lab-hb.config.system.build.toplevel;
      }
      // nurChecks "x86_64-linux";

      checks.aarch64-linux = {
        fmt = fmtCheck "aarch64-linux";
        lab-rpi = nixosConfigurations.lab-rpi.config.system.build.toplevel;
        gnss-base = nixosConfigurations.gnss-base.config.system.build.toplevel;
        gnss-base-vm = nixosConfigurations.gnss-base-vm.config.system.build.toplevel;
      }
      // nurChecks "aarch64-linux";

      checks.aarch64-darwin = {
        fmt = fmtCheck "aarch64-darwin";
      };
    };
}
