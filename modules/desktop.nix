# Hyprland and Noctalia; per-user settings live in home/hyprland and home/noctalia.nix.
{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  unstableModules = "${inputs.nixpkgs-unstable}/nixos/modules";
in
{
  imports = [
    "${unstableModules}/programs/wayland/noctalia.nix"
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
      # Hyprland also ships a session without UWSM, in which Noctalia never starts.
      sessionPackages = lib.mkForce [
        (pkgs.runCommand "hyprland-uwsm-session" { passthru.providedSessions = [ "hyprland-uwsm" ]; } ''
          install -Dm644 -t $out/share/wayland-sessions \
            ${pkgs.hyprland}/share/wayland-sessions/hyprland-uwsm.desktop
        '')
      ];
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
