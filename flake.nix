{
  description = "Drew's packages, installed with home-manager";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    claude-code.url = "github:sadjow/claude-code-nix";
    claude-code.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, home-manager, claude-code, ... }:
    let
      mkHome = { system, username, homeDirectory }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ claude-code.overlays.default ];
            config.allowUnfreePredicate = pkg:
              nixpkgs.lib.getName pkg == "claude-code";
          };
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
