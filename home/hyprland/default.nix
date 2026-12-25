{ pkgs, ... }:
let
  tokens = import ../../theme/tokens.nix;
  c = tokens.colorsNoHash;

  config = pkgs.replaceVars ./hyprland.lua {
    accent = c.accent-primary;
    inactive = c.surface;
    background = c.background-darkest;
    cursorTheme = tokens.cursor.name;
    cursorSize = tokens.cursor.size;
    overview = "${pkgs.hyprlandPlugins.hyprspace}/lib/libhyprspace.so";
  };
in
{
  xdg.configFile."hypr/hyprland.lua".source =
    pkgs.runCommand "hyprland.lua" { nativeBuildInputs = [ pkgs.hyprland ]; }
      ''
        export HOME=$TMPDIR XDG_RUNTIME_DIR=$TMPDIR
        Hyprland --verify-config -c ${config}
        cp ${config} $out
      '';
}
