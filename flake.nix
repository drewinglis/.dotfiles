{
  description = "Drew's dotfiles and packages, installed with home-manager";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.11";
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    claude-code.url = "github:sadjow/claude-code-nix";
    claude-code.inputs.nixpkgs.follows = "nixpkgs";
    agent-skills.url = "github:drewinglis/agent-skills";
  };

  outputs = { nixpkgs, home-manager, claude-code, agent-skills, ... }:
    let
      homeModule = {
        imports = [ ./nix/home.nix ];
        _module.args = { inherit agent-skills; };
      };

      mkHome = { system, username, homeDirectory, host }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ claude-code.overlays.default ];
            config.allowUnfreePredicate = pkg:
              builtins.elem (nixpkgs.lib.getName pkg) [
                "claude-code"
                "vim-buffergator"
                "vim-polyglot"
              ];
          };
          modules = [
            homeModule
            host
            { home = { inherit username homeDirectory; }; }
          ];
        };
    in {
      homeManagerModules.default = homeModule;
      homeManagerModules.ghostty = ./nix/ghostty.nix;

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
