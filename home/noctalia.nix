{
  config,
  lib,
  pkgs,
  ...
}:
let
  tokens = import ../theme/tokens.nix;
  wallpapers = import ../theme/wallpapers.nix { inherit (pkgs) fetchurl; };
  wallpaperDir = "${config.home.homeDirectory}/Pictures/Wallpapers";
  c = tokens.colors;

  ansi =
    offset:
    lib.listToAttrs (
      lib.imap0 (i: name: lib.nameValuePair name (builtins.elemAt c.ansi (offset + i))) [
        "black"
        "red"
        "green"
        "yellow"
        "blue"
        "magenta"
        "cyan"
        "white"
      ]
    );

  settings = (pkgs.formats.toml { }).generate "noctalia.toml" {
    shell = {
      font_family = tokens.fonts.ui;
      polkit_agent = true;
      launch_apps_as_systemd_services = true;
      umbriel_overview_type_to_launch_enabled = true;
      umbriel_overview_close_on_launch_enabled = true;
      screenshot.directory = "~/Pictures/Screenshots";
      window_switcher.mru = true;
    };

    theme = {
      mode = "dark";
      source = "custom";
      custom_palette = "kiln";
      templates.builtin_ids = [ "luciole" ];
    };

    wallpaper = {
      directory = wallpaperDir;
      default.path = "${wallpaperDir}/${tokens.wallpapers}/${tokens.loginWallpaper}";
    };

    bar.main = {
      start = [
        "launcher"
        "workspaces"
        "active_window"
      ];
      center = [ "clock" ];
      end = [
        "media"
        "privacy"
        "tray"
        "sysmon"
        "timer"
        "notes"
        "notifications"
        "network"
        "bluetooth"
        "volume"
        "battery"
        "control-center"
        "session"
      ];
    };

    widget = {
      notes.type = "noctalia/notes:notes";
      timer.type = "noctalia/timer:bar";
    };

    dock = {
      enabled = true;
      smart_auto_hide = true;
      reserve_space = false;
    };

    # Noctalia ships both behaviours disabled.
    idle.behavior = {
      lock = {
        timeout = 300;
        action = "lock";
        enabled = true;
      };
      screen-off = {
        timeout = 330;
        action = "screen_off";
        enabled = true;
      };
    };

    plugins = {
      enabled = [
        "noctalia/notes"
        "noctalia/timer"
      ];
      auto_update = "official";
    };
  };
in
{
  xdg.configFile = {
    "noctalia/config.toml".source = pkgs.runCommand "noctalia-config.toml" { } ''
      export HOME=$TMPDIR
      ${lib.getExe pkgs.noctalia} config validate ${settings}
      cp ${settings} $out
    '';
    "noctalia/palettes/kiln.json".text = builtins.toJSON {
      version = 2;
      dark = import ../theme/noctalia.nix tokens // {
        terminal = {
          inherit (c) background foreground cursor;
          cursor_text = c.background-darkest;
          selection_bg = c.selectionBg;
          selection_fg = c.selectionFg;
          normal = ansi 0;
          bright = ansi 8;
        };
      };
    };
  };

  # The welcome wizard would offer its own palette and save it over this config.
  home.file = {
    ".local/state/noctalia/.setup-complete".text = "";
  }
  // lib.concatMapAttrs (
    set: walls:
    lib.listToAttrs (
      map (w: lib.nameValuePair "Pictures/Wallpapers/${set}/${w.name}" { source = w.path; }) walls
    )
  ) wallpapers;
}
