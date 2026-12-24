# Umbriel, Noctalia and its greeter; per-user settings live in home/umbriel.nix and home/noctalia.nix.
{
  inputs,
  lib,
  pkgs,
  user,
  ...
}:
let
  tokens = import ../theme/tokens.nix;
  wallpapers = import ../theme/wallpapers.nix { inherit (pkgs) fetchurl; };
  roles = import ../theme/noctalia.nix tokens;
  unstableModules = "${inputs.nixpkgs-unstable}/nixos/modules";
in
{
  imports = [
    "${unstableModules}/programs/wayland/noctalia.nix"
    "${unstableModules}/programs/wayland/umbriel.nix"
    "${inputs.noctalia-greeter}/nix/nixos-module.nix"
  ];

  programs.umbriel.enable = true;
  programs.noctalia = {
    enable = true;
    systemd.enable = true;
  };

  # Fallback session, in case Umbriel fails to start; its config is in home/umbriel.nix.
  programs.niri = {
    enable = true;
    useNautilus = false;
  };

  services = {
    gvfs.enable = true;
    gnome.gnome-keyring.enable = true;

    displayManager = {
      defaultSession = "umbriel";
      noctalia-greeter = {
        enable = true;
        package = pkgs.noctalia-greeter;
        settings = {
          session.default = "Umbriel";
          user.default = user;
          appearance = {
            scheme = "Synced";
            theme_mode = "dark";
            font_family = tokens.fonts.ui;
            palette =
              removeAttrs roles [
                "surface_container"
                "outline_variant"
              ]
              // {
                surface_variant = roles.surface_container;
                outline = roles.outline_variant;
                inherit (tokens.colors) shadow;
              };
            wallpaper.path = "${(lib.findFirst (
              w: w.name == tokens.loginWallpaper
            ) null wallpapers.${tokens.wallpapers}).path
            }";
          };
          cursor = {
            theme = tokens.cursor.name;
            inherit (tokens.cursor) size;
            path = "${lib.getAttrFromPath (lib.splitString "." tokens.cursor.package) pkgs}/share/icons";
          };
          keyboard.layout = "us";
        };
      };
    };
  };

  # Umbriel's portal config already prefers Luciole for Open and Save dialogs.
  xdg.portal.extraPortals = [
    pkgs.luciole
    pkgs.xdg-desktop-portal-gtk
  ];
}
