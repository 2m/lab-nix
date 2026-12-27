{
  description = "mikrotik prometheus exporter";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = inputs: {
    nixosModules = {
      mikrotik-exporter = import ./module.nix;
      default = inputs.self.nixosModules.mikrotik-exporter;
    };

    formatter = builtins.mapAttrs (_system: pkgs: pkgs.nixfmt-tree) inputs.nixpkgs.legacyPackages;
  };
}
