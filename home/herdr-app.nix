let
  tokens = import ../theme/tokens.nix;
  inherit (tokens) colors slug;
in
{
  xdg.configFile."herdr-app/themes/${slug}.json".text = builtins.toJSON {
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
}
