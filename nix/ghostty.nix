# Ghostty and its font, for machines with a display.
{ lib, pkgs, ... }:

{
  programs.ghostty = {
    enable = true;
    # nixpkgs only builds Ghostty from source on Linux.
    package =
      if pkgs.stdenv.hostPlatform.isDarwin then pkgs.ghostty-bin else pkgs.ghostty;
    settings = {
      font-family = "FiraCode Nerd Font";
      font-size = 11;
      # Vim's solarized colorscheme expects the terminal's palette to match.
      theme = "iTerm2 Solarized Dark";
      # The theme lightens color 8, which Vim's solarized uses as its background.
      palette = "8=#002b36";
      window-padding-x = 8;
      window-padding-y = 8;
      cursor-style = "block";
      mouse-hide-while-typing = true;
      # Remote hosts don't know xterm-ghostty: install its terminfo there, or
      # fall back to xterm-256color.
      shell-integration-features = "no-cursor,ssh-env,ssh-terminfo";
      # Leave alt+number to tmux, which switches windows with it.
      keybind = lib.concatMap (n: [
        "alt+${toString n}=unbind"
        "alt+digit_${toString n}=unbind"
      ]) (lib.range 1 9);
    };
  };

  fonts.fontconfig.enable = true;
  home.packages = [ pkgs.nerd-fonts.fira-code ];
}
