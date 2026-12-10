{ lib, ... }:
let
  # Tokyo Night Storm; not an app-wide palette, so it lives here, with the hues of pi/themes/tokyo-night-storm.json.
  tokyoNight = {
    slug = "tokyo-night-storm";
    colors = {
      background = "#24283b";
      background-deep = "#1f2335";
      background-darkest = "#16161e";
      surface = "#292e42";
      surface-elevated = "#2f3549";
      surface-hover = "#3b4261";
      border = "#3b4261";
      foreground = "#c0caf5";
      foreground-muted = "#a9b1d6";
      foreground-dim = "#737aa2";
      accent-primary = "#7aa2f7";
      info = "#7dcfff";
      warning = "#e0af68";
      success = "#9ece6a";
      cursor = "#c0caf5";
      selectionBg = "#2e3c64";
      ansi = [
        "#1d202f"
        "#f7768e"
        "#9ece6a"
        "#e0af68"
        "#7aa2f7"
        "#bb9af7"
        "#7dcfff"
        "#a9b1d6"
        "#414868"
        "#f7768e"
        "#9ece6a"
        "#e0af68"
        "#7aa2f7"
        "#bb9af7"
        "#7dcfff"
        "#c0caf5"
      ];
    };
  };

  catppuccin = import ../theme/palettes/catppuccin.nix { flavour = "mocha"; };

  palettes = [
    (
      catppuccin
      // {
        colors = catppuccin.colors // {
          background = catppuccin.colors.background-deep;
          background-deep = catppuccin.colors.background-darkest;
        };
      }
    )
    (import ../theme/palettes/everforest.nix)
    (import ../theme/palettes/gruvbox.nix)
    tokyoNight
  ];

  mkTheme =
    colors:
    builtins.toJSON {
      inherit (colors)
        background
        foreground
        cursor
        ansi
        ;
      selection = colors.selectionBg;
      colors = {
        canvas = colors.background-deep;
        chrome = colors.background-darkest;
        inherit (colors) surface border;
        raised = colors.surface-elevated;
        hover = colors.surface-hover;
        muted = colors.foreground-muted;
        dim = colors.foreground-dim;
        accent = colors.accent-primary;
        working = colors.info;
        blocked = colors.warning;
        done = colors.success;
      };
    };
in
{
  xdg.configFile = lib.listToAttrs (
    map (p: lib.nameValuePair "herdr-app/themes/${p.slug}.json" { text = mkTheme p.colors; }) palettes
  );
}
