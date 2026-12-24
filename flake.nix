{
  description = "Drew's dotfiles and packages, installed with home-manager";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.11";
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, home-manager, ... }:
    let
      mkHome = { system, username, homeDirectory, host }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfreePredicate = pkg:
              builtins.elem (nixpkgs.lib.getName pkg) [
                "vim-buffergator"
                "vim-polyglot"
              ];
          };
          modules = [
            ./nix/home.nix
            host
            { home = { inherit username homeDirectory; }; }
          ];
        };
    in {
      homeManagerModules.default = ./nix/home.nix;

      homeConfigurations.work-mac = mkHome {
        system = "aarch64-darwin";
        username = "drewinglis";
        homeDirectory = "/Users/drewinglis";
        host = ./nix/hosts/work-mac.nix;
      };

      homeConfigurations.debian = mkHome {
        system = "x86_64-linux";
        username = "drew";
        homeDirectory = "/home/drew";
        host = ./nix/hosts/debian.nix;
      };
    };
}
