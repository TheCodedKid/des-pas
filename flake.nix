{
  description = "des pas: declarative TidalCycles login sound for NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    superdirt = {
      url = "github:musikinformatik/SuperDirt";
      flake = false;
    };

    vowel = {
      url = "github:supercollider-quarks/Vowel";
      flake = false;
    };

    dirt-samples = {
      url = "github:tidalcycles/Dirt-Samples";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, superdirt, vowel, dirt-samples }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      desPasLib = pkgs.callPackage ./lib {
        inherit superdirt vowel dirt-samples;
      };

      demoPiece = desPasLib.mkTidalPiece {
        file = ./example/boot.tidal;
        duration = 4;
        withSamples = false;
      };
    in
    {
      # Exported lib for downstream flakes
      lib.${system} = {
        inherit (desPasLib) mkTidalPiece;
      };

      # nix run .#
      apps.${system}.default = {
        type = "app";
        program = "${demoPiece}/bin/des-pas";
      };

      # nix build
      packages.${system}.default = demoPiece;

      # NixOS modules
      nixosModules.desPas = import ./module.nix {
        inherit desPasLib;
      };
      nixosModules.default = self.nixosModules.desPas;
    };
}
