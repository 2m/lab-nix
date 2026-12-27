{
  description = "galmon GNSS monitoring service";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = inputs: {
    packages = builtins.mapAttrs (system: pkgs: {
      galmon = pkgs.callPackage ./package.nix { };
      default = inputs.self.packages.${system}.galmon;
    }) inputs.nixpkgs.legacyPackages;

    nixosModules = {
      galmon = import ./module.nix;
      default = inputs.self.nixosModules.galmon;
    };

    formatter = builtins.mapAttrs (_system: pkgs: pkgs.nixfmt-tree) inputs.nixpkgs.legacyPackages;
  };
}
