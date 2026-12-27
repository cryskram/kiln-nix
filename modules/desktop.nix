# niri and what Horizon needs from the system; both are configured in home/.
{ lib, pkgs, ... }:
{
  programs.niri = {
    enable = true;
    useNautilus = false;
  };

  environment.systemPackages = [ pkgs.xwayland-satellite ];

  # Password checks for Horizon's lock screen, and for the locker behind it.
  security.pam.services = {
    horizon = { };
    swaylock = { };
  };

  services = {
    gvfs.enable = true;
    gnome.gnome-keyring.enable = true;
    displayManager.defaultSession = "niri";
  };

  xdg.portal = {
    extraPortals = [
      pkgs.luciole
      pkgs.xdg-desktop-portal-gtk
    ];
    config.niri."org.freedesktop.impl.portal.FileChooser" = lib.mkForce [ "luciole" ];
  };
}
