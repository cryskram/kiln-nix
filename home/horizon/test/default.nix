# nix run .#horizon-test: runs this repo's Horizon in a hidden niri and checks it, before a switch.
{
  pkgs,
  files,
  profile,
}:
pkgs.writeShellApplication {
  name = "horizon-test";
  runtimeInputs = with pkgs; [
    coreutils
    dbus
    findutils
    gnugrep
    gnused
    grim
    jq
    libnotify
    niri
    procps
    python3
    quickshell
    weston
    wl-clipboard
    wtype
  ];
  runtimeEnv = {
    FILES = files;
    PROFILE = profile;
    PAM = "${pkgs.linux-pam}/lib/security";
    FAKES = ./fakes;
    INSIDE = ./inside.sh;
    BUS = ./bus.conf;
  };
  text = builtins.readFile ./run.sh;
}
