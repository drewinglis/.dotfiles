{
  description = "Drew's packages, installed with home-manager";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, home-manager, ... }:
    let
      mkHome = { system, username, homeDirectory }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          modules = [
            ./nix/home.nix
            { home = { inherit username homeDirectory; }; }
          ];
        };
    in {
      homeConfigurations.mac = mkHome {
        system = "aarch64-darwin";
        username = "drewinglis";
        homeDirectory = "/Users/drewinglis";
      };
    };
}
