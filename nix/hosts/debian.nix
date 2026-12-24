{
  imports = [ ../linux-desktop.nix ];

  home.stateVersion = "26.11";

  targets.genericLinux.enable = true;
}
