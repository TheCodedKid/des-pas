{
  description = "Example: declarative login sound using des pas";

  inputs = {
    nixpkgs.url      = "github:NixOS/nixpkgs/nixos-unstable";
    des-pas.url      = "github:you/des-pas";  # replace with real URL
    des-pas.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, des-pas }:
    let
      system = "x86_64-linux";
    in
    {
      # Quick play: nix run .#
      apps.${system}.default = {
        type = "app";
        program =
          let
            pkgs  = nixpkgs.legacyPackages.${system};
            piece = des-pas.lib.${system}.mkTidalPiece {
              file     = ./boot.tidal;
              duration = 4;
            };
          in
          "${piece}/bin/des-pas";
      };

      # NixOS system configuration
      nixosConfigurations.my-machine = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          des-pas.nixosModules.default

          {
            services.desPas = {
              enable   = true;
              file     = ./boot.tidal;
              duration = 4;
              # withSamples = true;  # uncomment to load Dirt-Samples (~3 GB)
            };

            # Required: PipeWire with JACK support
            services.pipewire = {
              enable      = true;
              jack.enable = true;
              alsa.enable = true;
            };
          }
        ];
      };
    };
}
