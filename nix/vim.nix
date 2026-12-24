{ pkgs, lib, ... }:

let
  fromGitHub = { owner, repo, rev, hash, date }:
    pkgs.vimUtils.buildVimPlugin {
      pname = repo;
      version = "0-unstable-${date}";
      src = pkgs.fetchFromGitHub { inherit owner repo rev hash; };
    };

  plugins = with pkgs.vimPlugins; [
    lightline-vim
    vim-beancount
    vim-buffergator
    vim-colors-solarized
    vim-polyglot
    vim-sensible
    vim-tmux-navigator
    (fromGitHub {
      owner = "yegappan";
      repo = "lsp";
      rev = "f3651dfd73f870e20b3b95d960f8771d0d78b575";
      hash = "sha256-v3zOyw/VDSSQRLWlPywM56BbuOXBh6R0C+pmp3n+AAU=";
      date = "2026-12-22";
    })
  ];
in {
  home.file = {
    ".vimrc".source = ../vimrc;
    ".vim/after".source = ../vim/after;
    ".vim/ftdetect".source = ../vim/ftdetect;
    ".vim/ftplugin".source = ../vim/ftplugin;
  } // lib.listToAttrs (map
    (plugin: lib.nameValuePair ".vim/pack/nix/start/${plugin.pname}" {
      source = plugin;
    })
    plugins);
}
