{ pkgs, ... }:
let
  tokens = import ../theme/tokens.nix;
  inherit (tokens) colors fonts;
in
{
  programs.ghostty = {
    enable = true;
    settings = {
      font-family = fonts.mono;
      font-size = fonts.size.md;
      background = colors.background-darkest;
      foreground = colors.foreground;
      cursor-color = colors.cursor;
      cursor-text = colors.background-darkest;
      selection-background = colors.selectionBg;
      selection-foreground = colors.selectionFg;
      palette = builtins.genList (i: "${toString i}=${builtins.elemAt colors.ansi i}") 16;
      # Umbriel's packaged window rule blurs what shows through this opacity.
      background-opacity = 0.82;
      background-blur = 32;
      unfocused-split-opacity = 1;
      window-decoration = false;
      window-padding-x = 12;
      window-padding-y = 12;
      copy-on-select = "clipboard";
    };
  };

  home.packages = with pkgs; [
    networkmanagerapplet
    wl-clipboard
    grim
    slurp
    wf-recorder
    wl-mirror
  ];
}
