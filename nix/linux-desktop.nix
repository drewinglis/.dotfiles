{ lib, ... }:

{
  home.file = {
    ".xinitrc".source = ../tag-xserver/xinitrc;
    ".Xmodmap".source = ../tag-xserver/Xmodmap;
  };

  xdg.configFile = lib.genAttrs [
    "foot/foot.ini"
    "fuzzel/fuzzel.ini"
    "mako/config"
    "niri/config.kdl"
    "swayidle/config"
    "swaylock/config"
    "waybar/config.jsonc"
    "waybar/style.css"
  ] (path: { source = ../tag-wayland/config + "/${path}"; });
}
