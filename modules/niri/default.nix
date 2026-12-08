# Dux Shell's stock niri config is used as shipped; dms/*.kdl fragments track the repo default until its Settings UI edits them.
{ pkgs, user, ... }:
let
  tokens = import ../../theme/tokens.nix;
  c = tokens.colors;
  stock = "${pkgs.dux-shell.src}/core/internal/config/embedded";

  config = pkgs.runCommand "niri-config.kdl" { } ''
    cat ${stock}/niri.kdl > $out
    printf '\ninclude "user.kdl"\n' >> $out
  '';

  binds = pkgs.runCommand "binds.kdl" { } ''
    substitute ${stock}/niri-binds.kdl $out --replace-fail '{{TERMINAL_COMMAND}}' ghostty
  '';

  defaults = {
    "colors.kdl" = pkgs.writeText "colors.kdl" ''
      layout {
          background-color "transparent"

          focus-ring {
              active-color "${c.accent-primary}"
              inactive-color "${c.surface-elevated}"
              urgent-color "${c.error}"
          }

          border {
              active-color "${c.accent-primary}"
              inactive-color "${c.surface-elevated}"
              urgent-color "${c.error}"
          }

          shadow {
              color "#00000070"
          }

          tab-indicator {
              active-color "${c.accent-primary}"
              inactive-color "${c.surface-elevated}"
              urgent-color "${c.error}"
          }

          insert-hint {
              color "${c.accent-primary}80"
          }
      }

      recent-windows {
          highlight {
              active-color "${c.surface-elevated}"
              urgent-color "${c.error}"
          }
      }
    '';
    "outputs.kdl" = pkgs.writeText "outputs.kdl" ''
      output "eDP-1" {
          scale 1.1
      }

      output "HDMI-A-1" {
          mode "2560x1440@59.951"
          scale 1.1
      }
    '';
    "cursor.kdl" = pkgs.writeText "cursor.kdl" ''
      cursor {
          xcursor-theme "${tokens.cursor.name}"
          xcursor-size ${toString tokens.cursor.size}
      }
    '';
    "layout.kdl" = "${stock}/niri-layout.kdl";
    "input.kdl" = "${stock}/niri-input.kdl";
    "alttab.kdl" = "${stock}/niri-alttab.kdl";
  };
in
{
  programs.niri.enable = true;
  services.displayManager.defaultSession = "niri";
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.swaylock = { };

  environment.systemPackages = with pkgs; [
    brightnessctl
    playerctl
    xwayland-satellite
  ];

  home-manager.users.${user} =
    { lib, ... }:
    {
      xdg.configFile = {
        "niri/config.kdl".source = config;
        "niri/user.kdl".source = ./user.kdl;
        "niri/dms/binds.kdl".source = binds;
      }
      // lib.mapAttrs' (
        name: source: lib.nameValuePair "niri/dms-defaults/${name}" { inherit source; }
      ) defaults;

      home.activation.niriSeedDms = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        dms="''${XDG_CONFIG_HOME:-$HOME/.config}/niri/dms"
        mkdir -p "$dms"
        for default in "$dms-defaults"/*; do
          name=$(basename "$default")
          target="$dms/$name" seeded="$dms/.seeded/$name"
          if [ ! -s "$target" ] || { [ -e "$seeded" ] && cmp -s "$target" "$seeded"; }; then
            install -m 644 "$default" "$target"
            install -D -m 644 "$default" "$seeded"
          fi
        done
      '';
    };
}
