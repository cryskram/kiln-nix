{
  config,
  inputs,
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
      panel.transparency_mode = "glass";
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

    notification.background_opacity = 0.8;
    osd.background_opacity = 0.8;

    bar.main = {
      background_opacity = 0.5;
      capsule = true;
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

    # A tint, not a solid fill: some widgets draw their own light or red text.
    widget =
      lib.recursiveUpdate
        (lib.mapAttrs
          (_: accent: {
            capsule_fill = tokens.palette.${accent};
            capsule_opacity = 0.25;
            color = tokens.palette.${accent};
          })
          {
            launcher = "purple";
            active_window = "aqua";
            clock = "purple";
            media = "purple";
            sysmon = "green";
            timer = "orange";
            notes = "yellow";
            notifications = "orange";
            network = "blue";
            bluetooth = "blue";
            volume = "aqua";
            battery = "green";
            control-center = "purple";
            session = "red";
            bar = "purple";
          }
        )
        {
          notes.type = "noctalia/notes:notes";
          timer.type = "noctalia/timer:bar";
          # The name the Settings window gave the AI usage widget.
          bar.type = "felipeartur/ai-usagebar:bar";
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
        "felipeartur/ai-usagebar"
      ];
      auto_update = "official";
    };
  };
in
{
  home.packages = [ inputs.ai-usagebar.packages.${pkgs.stdenv.hostPlatform.system}.default ];

  xdg.configFile = {
    # Claude and OpenCode Go reuse their CLIs' logins; the rest have none here.
    "ai-usagebar/config.toml".source = (pkgs.formats.toml { }).generate "ai-usagebar.toml" {
      ui.primary = "anthropic";
      anthropic.enabled = true;
      opencode-go.enabled = true;
      openai.enabled = false;
      zai.enabled = false;
      openrouter.enabled = false;
    };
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
