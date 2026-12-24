{ pkgs, lib, ... }:

let
  # Homebrew installs GNU tools on macOS with a "g" prefix so they don't
  # shadow the BSD ones; do the same for packages nixpkgs ships unprefixed.
  gPrefixed = pkg: bin:
    pkgs.runCommand "g${bin}" { } ''
      mkdir -p $out/bin
      ln -s ${pkg}/bin/${bin} $out/bin/g${bin}
    '';
in {
  programs.home-manager.enable = true;

  home.file = {
    ".aliasrc".source = ../aliasrc;
    ".bash_profile".source = ../bash_profile;
    ".bashrc".source = ../bashrc;
    ".dircolors".source = ../dircolors;
    ".exportrc".source = ../exportrc;
    ".inputrc".source = ../inputrc;
  };

  home.packages = with pkgs;
    [
      bashInteractive
      bash-completion
      pass
      rcm
      tmux
      universal-ctags
      vim
    ] ++ lib.optionals stdenv.isDarwin [
      coreutils-prefixed
      (gPrefixed gnused "sed")
      (gPrefixed getopt "getopt")
    ];
}
