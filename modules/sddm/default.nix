# The login screen: the lock screen's twin, drawn by the same Waterline and PasswordBox.
{
  lib,
  pkgs,
  user,
  ...
}:
let
  tokens = import ../../theme/tokens.nix;
  inherit (tokens) colors cursor palette;
  inherit (import ../../theme/skies.nix) horizons skies;
  wallpapers = (import ../../theme/wallpapers.nix { inherit (pkgs) fetchurl; }).${tokens.wallpapers};
  picture = name: lib.findFirst (w: w.name == name) null wallpapers;
  known = lib.mapAttrs (_: lib.filter (n: picture n != null)) skies;
  used = lib.unique ([ tokens.loginWallpaper ] ++ lib.concatLists (lib.attrValues known));

  look = pkgs.writeText "Look.qml" ''
    import QtQuick

    QtObject {
        readonly property color night: "${colors.background-darkest}"
        readonly property color text: "${colors.foreground}"
        readonly property color dim: "${colors.foreground-dim}"
        readonly property color sun: "${palette.orange}"
        readonly property color accent: "${palette.purple}"
        readonly property string font: "Bricolage Grotesque"
        readonly property string user: "${user}"
        readonly property string fallback: "${tokens.loginWallpaper}"
        readonly property var horizons: (${builtins.toJSON horizons})
        readonly property var skies: (${builtins.toJSON known})
    }
  '';

  theme = pkgs.runCommand "sddm-horizon" { } ''
    dir=$out/share/sddm/themes/horizon
    mkdir -p $dir/pictures
    cp ${./Main.qml} $dir/Main.qml
    cp ${../../home/horizon/shell/Waterline.qml} $dir/Waterline.qml
    cp ${../../home/horizon/shell/PasswordBox.qml} $dir/PasswordBox.qml
    cp ${look} $dir/Look.qml
    ${lib.concatMapStrings (n: "ln -s ${(picture n).path} $dir/pictures/${n}\n") used}
    printf '[SddmGreeterTheme]\nName=horizon\nMainScript=Main.qml\nTheme-API=2.0\nQtVersion=6\n' >$dir/metadata.desktop
  '';
in
{
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
    package = pkgs.kdePackages.sddm;
    theme = "horizon";
    settings.Theme = {
      CursorTheme = cursor.name;
      CursorSize = cursor.size;
    };
    extraPackages = [
      (lib.getAttrFromPath (lib.splitString "." cursor.package) pkgs)
      pkgs.kdePackages.qtsvg
    ];
  };

  environment.systemPackages = [ theme ];
}
