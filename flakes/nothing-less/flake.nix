{
  description = "TUI pager with advanced support for tabular data";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = inputs: {
    packages = builtins.mapAttrs (system: pkgs: {
      nothing-less = pkgs.callPackage ./package.nix { };
      default = inputs.self.packages.${system}.nothing-less;
    }) inputs.nixpkgs.legacyPackages;

    formatter = builtins.mapAttrs (_system: pkgs: pkgs.nixfmt-tree) inputs.nixpkgs.legacyPackages;
  };
}
