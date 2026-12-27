{
  description = "Terminal UI for browsing and managing Helm charts";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = inputs: {
    packages = builtins.mapAttrs (system: pkgs: {
      lazyhelm = pkgs.callPackage ./package.nix { };
      default = inputs.self.packages.${system}.lazyhelm;
    }) inputs.nixpkgs.legacyPackages;

    formatter = builtins.mapAttrs (_system: pkgs: pkgs.nixfmt-tree) inputs.nixpkgs.legacyPackages;
  };
}
