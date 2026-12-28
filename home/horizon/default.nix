# Horizon, our own desktop shell: Quickshell QML in ./shell, coloured from the tokens.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  tokens = import ../../theme/tokens.nix;
  wallpapers = import ../../theme/wallpapers.nix { inherit (pkgs) fetchurl; };
  wallpaperDir = "${config.home.homeDirectory}/Pictures/Wallpapers";
  c = tokens.colors;
  p = tokens.palette;

  # Where the water starts, as a share of the height, so the lock screen's clock can stand on it.
  horizons = {
    "mountain-range.jpg".line = 0.69;
    "river-city.jpg".line = 0.69;
    "dark-forest.jpg".line = 0.77;
    "horizon.jpg".line = 0.845;
    "lake-mirror.jpg".line = 0.605;
    "sunset.jpg".line = 0.735;
    "serenity.jpg".line = 0.83;
    "bluehour.jpg".line = 0.655;
    "cottages-river.png".line = 0.7;
    "eclipse.jpg".line = 0.61;
    "city-horizon.jpg".line = 0.87;
    "galaxy-waves.jpg".line = 0.65;
    "beach.jpg" = {
      line = 0.36;
      bright = true;
    };
    "windmill.jpg" = {
      line = 0.72;
      bright = true;
      darkGround = true;
    };
    "grandfather-tree.jpg" = {
      line = 0.83;
      bright = true;
    };
    "sakura-trees-over-river.jpg" = {
      line = 0.65;
      bright = true;
    };
    "temple.jpg" = {
      line = 0.93;
      bright = true;
    };
  };

  firstWallpaper =
    (lib.findFirst (w: w.name == "mountain-range.jpg") {
      name = tokens.loginWallpaper;
    } wallpapers.${tokens.wallpapers}).name;

  emoji = pkgs.runCommand "emoji.tsv" { } ''
    sed -nE 's/^[0-9A-F ]+; fully-qualified +# (\S+) E[0-9.]+ (.*)$/\1\t\2/p' \
      ${pkgs.unicode-emoji}/share/unicode/emoji/emoji-test.txt >$out
    test "$(wc -l <$out)" -gt 1000
  '';

  theme = pkgs.writeText "Theme.qml" ''
    pragma Singleton
    import QtQuick
    import Quickshell

    Singleton {
        readonly property color night: "${c.background-darkest}"
        readonly property color glass: Qt.alpha("${c.background-deep}", 0.74)
        readonly property color raised: Qt.alpha("${c.surface-hover}", 0.32)
        readonly property color hover: Qt.alpha("${c.surface-hover}", 0.6)
        readonly property color text: "${c.foreground}"
        readonly property color soft: "${c.foreground-muted}"
        readonly property color dim: "${c.foreground-dim}"
        readonly property color sun: "${p.orange}"
        readonly property color glow: "${p.yellow}"
        readonly property color accent: "${p.purple}"
        readonly property color calm: "${p.blue}"
        readonly property color good: "${p.green}"
        readonly property color bad: "${p.red}"
        readonly property list<color> hues: ${
          builtins.toJSON [
            p.blue
            p.purple
            p.orange
            p.aqua
            p.yellow
            p.green
          ]
        }

        readonly property string font: "Bricolage Grotesque"
        readonly property int gap: 12
        readonly property string emoji: "${emoji}"
        readonly property string wallpaperDir: "${wallpaperDir}/${tokens.wallpapers}"
        readonly property string wallpaper: wallpaperDir + "/${firstWallpaper}"
        readonly property string stateDir: Quickshell.env("HOME") + "/.local/state/horizon"
        readonly property var horizons: (${builtins.toJSON horizons})
    }
  '';

  shell = pkgs.runCommand "horizon-shell" { } ''
    mkdir $out
    cp ${./shell}/*.qml $out
    cp ${theme} $out/Theme.qml
  '';

  script =
    name: runtimeInputs: text:
    pkgs.writeShellApplication { inherit name runtimeInputs text; };

  horizon = script "horizon" [ pkgs.quickshell ] ''
    exec quickshell -c horizon ipc call shell "$@"
  '';

  lock = script "horizon-lock" [ horizon pkgs.swaylock pkgs.coreutils ] ''
    if timeout 3 horizon lock >/dev/null 2>&1; then
      for _ in $(seq 30); do
        [ "$(timeout 1 horizon locked 2>/dev/null)" = true ] && exit 0
        sleep 0.1
      done
    fi
    exec swaylock -f -c ${lib.removePrefix "#" c.background-darkest}
  '';

  menu = script "horizon-menu" [ horizon pkgs.coreutils ] ''
    dir=$(mktemp -d)
    trap 'rm -rf "$dir"' EXIT
    mkfifo "$dir/out"
    cat >"$dir/in"
    horizon menu "$1" "$dir" >/dev/null
    cat "$dir/out"
  '';

  service = description: exec: {
    Unit = {
      Description = description;
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = exec;
      Restart = "always";
      RestartSec = 1;
      Slice = "session.slice";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  start =
    script "horizon-start"
      (with pkgs; [
        quickshell
        niri
        brightnessctl
        cliphist
        curl
        findutils
        gnused
        jq
        grim
        libnotify
        slurp
        wf-recorder
        wireplumber
        wl-clipboard
        wl-mirror
        wlsunset
        lock
        inputs.ai-usagebar.packages.${stdenv.hostPlatform.system}.default
      ])
      ''
        # Window pictures from an earlier run.
        rm -rf "$XDG_RUNTIME_DIR/horizon-shots"
        exec quickshell -c horizon
      '';
in
{
  home.packages = [
    horizon
    lock
    menu
    pkgs.brightnessctl
    pkgs.playerctl
    pkgs.satty
    inputs.ai-usagebar.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  xdg.configFile = {
    "quickshell/horizon".source = shell;
    "ai-usagebar/config.toml".source = (pkgs.formats.toml { }).generate "ai-usagebar.toml" {
      ui.primary = "anthropic";
      anthropic.enabled = true;
      opencode-go.enabled = true;
      openai.enabled = false;
      zai.enabled = false;
      openrouter.enabled = false;
    };
  };

  systemd.user.services = {
    horizon = lib.recursiveUpdate (service "Horizon desktop shell" (lib.getExe start)) {
      Unit = {
        X-Restart-Triggers = [ "${shell}" ];
        StartLimitIntervalSec = 0;
      };
      Service.Environment = [ "QS_ICON_THEME=${tokens.icons.name}" ];
    };
    horizon-idle = service "Lock and screen off when idle" (
      lib.escapeShellArgs [
        (lib.getExe pkgs.swayidle)
        "-w"
        "timeout"
        "300"
        (lib.getExe lock)
        "timeout"
        "330"
        "${lib.getExe pkgs.niri} msg action power-off-monitors"
        "before-sleep"
        (lib.getExe lock)
        "lock"
        (lib.getExe lock)
      ]
    );
  };

  services.cliphist.enable = true;

  home.file = lib.concatMapAttrs (
    set: walls:
    lib.listToAttrs (
      map (w: lib.nameValuePair "Pictures/Wallpapers/${set}/${w.name}" { source = w.path; }) walls
    )
  ) wallpapers;
}
