{
  description = "RTKBase GNSS base station";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = inputs: {
    packages = builtins.mapAttrs (
      system: pkgs:
      let
        rtklib = pkgs.callPackage ./rtklib.nix { };
      in
      {
        inherit rtklib;
        rtkbase = pkgs.callPackage ./package.nix { inherit rtklib; };
        default = inputs.self.packages.${system}.rtkbase;
      }
    ) inputs.nixpkgs.legacyPackages;

    nixosModules = {
      rtkbase = import ./module.nix;
      default = inputs.self.nixosModules.rtkbase;
    };

    formatter = builtins.mapAttrs (_system: pkgs: pkgs.nixfmt-tree) inputs.nixpkgs.legacyPackages;
  };
}
