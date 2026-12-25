# Umbriel's packaged config is the base; only the differences are set here.
{ lib, pkgs, ... }:
let
  tokens = import ../theme/tokens.nix;
  c = tokens.colors;
  shell = command: "spawn noctalia msg ${command}";
  once = action: {
    inherit action;
    repeat = false;
  };

  settings = (pkgs.formats.toml { }).generate "umbriel.toml" {
    include.files = [ "${pkgs.umbriel}/share/umbriel/config.toml" ];

    output = {
      eDP-1.scale = 1.1;
      HDMI-A-1 = {
        mode = "2560x1440@59.951";
        scale = 1.1;
      };
    };

    input = {
      touchpad = {
        tap = true;
        natural_scroll = true;
        disable_while_typing = true;
      };
      cursor = {
        theme = tokens.cursor.name;
        inherit (tokens.cursor) size;
      };
    };

    colors = {
      background = "${c.surface}FF";
      text_primary = "${c.foreground}FF";
      text_muted = "${c.foreground-dim}FF";
      accent_primary = "${c.accent-primary}FF";
      accent_secondary = "${c.accent-secondary}FF";
      warning = "${c.warning}FF";
      error = "${c.error}FF";
      insert_hint = "${c.accent-primary}80";
      backdrop = "${c.background-darkest}FF";
      border = {
        focused = "${c.accent-primary}FF";
        unfocused = "${c.surface}FF";
      };
    };

    layout.gap = 12;

    appearance = {
      corner_radius = 14;
      blur = {
        passes = 3;
        radius = 6;
        saturation = 1.25;
      };
      shadow = {
        softness = 30;
        offset_x = 0;
        offset_y = 6;
      };
    };

    animation = {
      windows_in.scale = 0.85;
      windows_out.scale = 0.9;
      dim_unfocused.dim = 0.1;
    };

    keybinds = {
      "Mod+Return" = once "spawn ghostty";
      "Mod+Shift+slash" = "cheatsheet-toggle";
      "Mod+E" = once "spawn luciole";
      "Mod+S" = once (shell "panel-toggle control-center");
      "Mod+V" = once (shell "panel-toggle clipboard");
      "Mod+X" = once (shell "panel-toggle session");
      "Mod+Y" = once (shell "panel-toggle wallpaper");
      "Mod+I" = once (shell "settings-toggle");
      "Mod+Alt+L" = once (shell "session lock");
      "Mod+Alt+V" = once "spawn vpn-toggle";

      "Print" = once (shell "screenshot-region");
      "Shift+Print" = once (shell "screenshot-fullscreen");
      "Alt+Print" = once (shell "screenshot-window");
      "Mod+Print" = once (shell "screenshot-annotate");
      "XF86AudioMicMute" = once (shell "mic-mute") // {
        allow_when_locked = true;
      };

      "Alt+Tab" = once (shell "window-switcher hold");
      "Alt+Shift+Tab" = once (shell "window-switcher hold reverse");
      "Mod+bracketleft" = "window-consume-or-expel-left";
      "Mod+bracketright" = "window-consume-or-expel-right";
      "Mod+G" = once "spawn layout-cycle";

      "Mod+Page_Down" = "workspace-next";
      "Mod+Page_Up" = "workspace-previous";
      "Mod+Shift+Page_Down" = "column-move-to-workspace-next";
      "Mod+Shift+Page_Up" = "column-move-to-workspace-previous";
    }
    //
      lib.concatMapAttrs
        (key: direction: {
          "Mod+Ctrl+${key}" = "output-focus-${direction}";
          "Mod+Ctrl+Shift+${key}" = "column-move-to-output-${direction}";
        })
        {
          Left = "left";
          Right = "right";
          Up = "up";
          Down = "down";
        };
  };
in
{
  xdg.configFile."umbriel/config.toml".source = pkgs.runCommand "umbriel-config.toml" { } ''
    export HOME=$TMPDIR XDG_RUNTIME_DIR=$TMPDIR
    ${lib.getExe pkgs.umbriel} config validate -c ${settings}
    cp ${settings} $out
  '';

  # The niri fallback session uses niri's stock config, pointed at programs that are installed.
  xdg.configFile."niri/config.kdl".source =
    pkgs.runCommand "niri-config.kdl" { nativeBuildInputs = [ pkgs.niri ]; }
      ''
        substitute ${pkgs.niri.src}/resources/default-config.kdl $out \
          --replace-fail 'spawn-at-startup "waybar"' "" \
          --replace-fail 'spawn "alacritty"' 'spawn "ghostty"' \
          --replace-fail 'spawn "fuzzel"' 'spawn "noctalia" "msg" "panel-toggle" "launcher"' \
          --replace-fail 'spawn "swaylock"' 'spawn "noctalia" "msg" "session" "lock"'
        export XDG_RUNTIME_DIR=$TMPDIR
        niri validate -c $out
      '';
}
