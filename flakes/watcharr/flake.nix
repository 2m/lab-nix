{
  description = "Self-hostable watched list (movies, TV, anime, games)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = inputs: {
    packages = builtins.mapAttrs (system: pkgs: {
      watcharr = pkgs.callPackage ./package.nix { };
      default = inputs.self.packages.${system}.watcharr;
    }) inputs.nixpkgs.legacyPackages;

    nixosModules = {
      watcharr = import ./module.nix;
      default = inputs.self.nixosModules.watcharr;
    };

    formatter = builtins.mapAttrs (_system: pkgs: pkgs.nixfmt-tree) inputs.nixpkgs.legacyPackages;
  };
}
