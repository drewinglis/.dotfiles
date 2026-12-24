{ pkgs, ... }:

{
  imports = [ ../linux-desktop.nix ];

  home.stateVersion = "26.11";

  targets.genericLinux.enable = true;

  home.packages = [ pkgs.go ];

  home.file.".lein/profiles.clj".source = ../../lein/profiles.clj;
}
