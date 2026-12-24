{ config, pkgs, lib, ... }:

let
  # Homebrew installs GNU tools on macOS with a "g" prefix so they don't
  # shadow the BSD ones; do the same for packages nixpkgs ships unprefixed.
  gPrefixed = pkg: bin:
    pkgs.runCommand "g${bin}" { } ''
      mkdir -p $out/bin
      ln -s ${pkg}/bin/${bin} $out/bin/g${bin}
    '';
in {
  imports = [ ./vim.nix ];

  programs.home-manager.enable = true;

  home.file = {
    ".aliasrc".source = ../aliasrc;
    ".bash_profile".source = ../bash_profile;
    ".bashrc".source = ../bashrc;
    ".ctags".source = ../ctags;
    ".dircolors".source = ../dircolors;
    ".exportrc".source = ../exportrc;
    ".gitconfig".source = ../gitconfig;
    ".gitignore".source = ../gitignore;
    ".git_template".source = ../git_template;
    ".gnupg/gpg-agent.conf".text = builtins.readFile ../gnupg/gpg-agent.conf + ''
      pinentry-program ${config.home.homeDirectory}/bin/pinentry-auto
    '';
    ".gnupg/gpg.conf".source = ../gnupg/gpg.conf;
    ".inputrc".source = ../inputrc;
    ".psqlrc".source = ../psqlrc;
    ".tmux.conf".source = ../tmux.conf;

    # A real ~/bin, so machine-local tools can sit next to these.
    "bin" = {
      source = ../bin;
      recursive = true;
    };

    # Claude Code writes its state here, so link the checkout itself rather
    # than a read-only copy in the store.
    ".claude".source = config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/.dotfiles/claude";
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  home.activation.gnupgHome = lib.hm.dag.entryBefore [ "writeBoundary" ] ''
    run install -d -m 700 "$HOME/.gnupg"
  '';

  home.packages = with pkgs;
    [
      bashInteractive
      bash-completion
      gopls
      pass
      rcm
      tmux
      universal-ctags
      vim
    ] ++ lib.optionals stdenv.hostPlatform.isDarwin [
      coreutils-prefixed
      (gPrefixed gnused "sed")
      (gPrefixed getopt "getopt")
    ];
}
