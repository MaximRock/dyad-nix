{
  description =
    "Unofficial Dyad (local AI app builder) package and Home Manager module for NixOS";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      dyad = pkgs.callPackage ./dyad.nix { };
    in {
      packages.${system} = {
        default = dyad;
        dyad = dyad;
      };

      apps.${system}.default = {
        type = "app";
        program = "${dyad}/bin/dyad";
      };

      overlays.default = final: prev: {
        dyad = final.callPackage ./dyad.nix { };
      };

      homeManagerModules.default = ./dyad-module.nix;

      checks.${system}.dyad = dyad;
    };
}
