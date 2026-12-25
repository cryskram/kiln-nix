# Hyprland, Noctalia and its greeter; per-user settings live in home/hyprland and home/noctalia.nix.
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
    "${inputs.noctalia-greeter}/nix/nixos-module.nix"
  ];

  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };

  programs.noctalia = {
    enable = true;
    systemd.enable = true;
  };

  services = {
    gvfs.enable = true;
    gnome.gnome-keyring.enable = true;

    displayManager = {
      defaultSession = "hyprland-uwsm";
      noctalia-greeter = {
        enable = true;
        package = pkgs.noctalia-greeter;
        settings = {
          session.default = "Hyprland (uwsm-managed)";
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

  xdg.portal = {
    extraPortals = [
      pkgs.luciole
      pkgs.xdg-desktop-portal-gtk
    ];
    config.hyprland = {
      default = [
        "hyprland"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = [ "luciole" ];
      "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
    };
  };
}
