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
      rev = "0110ae71fd10e798e68b1c203735ca2143833d9c";
      hash = "sha256-A4f9i1WZU/9Qlv1hJeS+MCRlDjy0oDavsFC2IEgNIVE=";
      date = "2025-06-13";
    })
    (fromGitHub {
      owner = "girishji";
      repo = "vimcomplete";
      rev = "fc320acbabfb67882ffbe41eaac70de68a419604";
      hash = "sha256-U9vSPKrdf1FPfD9AaR6CPmdBPf0CNHhwjBRl5qf4+fY=";
      date = "2025-05-19";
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
