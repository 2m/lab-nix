{
  description = "intel-gpu-exporter flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = inputs: {
    packages = builtins.mapAttrs (system: pkgs: {
      intel-gpu-exporter = pkgs.callPackage ./package.nix { };
      default = inputs.self.packages.${system}.intel-gpu-exporter;
    }) inputs.nixpkgs.legacyPackages;

    nixosModules = {
      intel-gpu-exporter = import ./module.nix;
      default = inputs.self.nixosModules.intel-gpu-exporter;
    };

    formatter = builtins.mapAttrs (_system: pkgs: pkgs.nixfmt-tree) inputs.nixpkgs.legacyPackages;
  };
}
