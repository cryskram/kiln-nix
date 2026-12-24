# Noctalia palette roles, shared by the shell and the login screen.
{ colors, palette, ... }:
{
  primary = colors.accent-primary;
  on_primary = colors.background-darkest;
  secondary = colors.accent-secondary;
  on_secondary = colors.background-darkest;
  tertiary = palette.aqua;
  on_tertiary = colors.background-darkest;
  inherit (colors) error;
  on_error = colors.background-darkest;
  surface = colors.background;
  on_surface = colors.foreground;
  surface_container = colors.surface;
  on_surface_variant = colors.foreground-dim;
  outline_variant = colors.border;
  hover = colors.surface-elevated;
  on_hover = colors.foreground;
}
