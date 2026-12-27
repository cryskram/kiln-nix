{ lib, pkgs, ... }:
let
  tokens = import ../../theme/tokens.nix;
  c = tokens.colors;

  config = pkgs.replaceVars ./config.kdl {
    sun = tokens.palette.orange;
    urgent = c.error;
    inactive = c.surface;
    night = c.background-darkest;
    cursorTheme = tokens.cursor.name;
    cursorSize = tokens.cursor.size;
    # wpctl's own names, not placeholders.
    DEFAULT_AUDIO_SINK = null;
    DEFAULT_AUDIO_SOURCE = null;
  };
in
{
  xdg.configFile."niri/config.kdl".source = pkgs.runCommand "niri-config.kdl" { } ''
    ${lib.getExe pkgs.niri} validate -c ${config}
    cp ${config} $out
  '';
}
