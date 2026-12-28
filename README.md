# kiln-nix

Reproducible NixOS desktop and developer workstation: [niri](https://github.com/YaLTeR/niri) with Horizon, a shell of our own, themed Catppuccin Mocha, Wayland-only.

![NixOS](https://img.shields.io/badge/NixOS-26.05-blue?logo=nixos)
![niri](https://img.shields.io/badge/compositor-niri-89b4fa)
![Shell](https://img.shields.io/badge/shell-Horizon-504945)

The Git repository is the single source of truth: clone it and rebuild on compatible hardware.

- **Compositor:** [niri](https://github.com/YaLTeR/niri) — windows on one endless strip, overview, blur
- **Shell:** Horizon, our own ([`home/horizon/`](home/horizon/), Quickshell) — a live map of the strip, day panel, launcher, notifications, lock, wallpapers
- **Files:** Luciole (also the Open/Save dialog), yazi in the terminal
- **Wallpapers:** curated Catppuccin, Everforest and Gruvbox collections, pinned by hash, in `~/Pictures/Wallpapers/<set>`
- **Theme:** Catppuccin Mocha from one set of tokens ([`theme/tokens.nix`](theme/tokens.nix)); palettes are swappable
- **Login:** SDDM with our own theme, the lock screen's twin
- **Workstation:** devenv + direnv, Docker, language toolchains, pi and OpenCode coding agents

Docs: [`ARCHITECTURE.md`](ARCHITECTURE.md) (how and why) · [`AGENTS.md`](AGENTS.md) (working rules) · [`RICE.md`](RICE.md) (visual spec) · [`DEV_ENVIRONMENT.md`](DEV_ENVIRONMENT.md) · [`docs/decisions/`](docs/decisions/)

## Quick start

```bash
git clone https://github.com/cryskram/kiln-nix.git ~/kiln-nix
cd ~/kiln-nix
nix flake check
sudo nixos-rebuild switch --flake .#nixos --accept-flake-config
```

Requires NixOS 26.05 on x86_64 with flakes enabled. Built on Intel graphics at 1920×1080; outputs are configured per connector, so additional monitors work.

## Layout

```
flake.nix            inputs, formatter, checks, the `nixos` system
configuration.nix    host basics (boot, locale, audio, user)
modules/             NixOS modules — nix, core, pi/, desktop, vpn, …
home/                Home Manager modules and scripts/
theme/tokens.nix     colours, fonts, cursor, icons
pi/                  pi extensions, skills, brain, themes, pinned packages
pkgs/                packages not in nixpkgs
dev/                 devenv fragments and project templates
```

See [`ARCHITECTURE.md`](ARCHITECTURE.md) for details.

## Keybindings

All binds are in [`home/niri/config.kdl`](home/niri/config.kdl); `Super+Shift+/` lists the main ones.

| Bind | Action |
|---|---|
| `Super+Space` | launcher; start with `=` for a sum, `;` clipboard, `:` emoji, `>` command |
| `Super+S`, `Super+N` | day panel, Wi-Fi |
| `Super+P` | screens: extend, mirror, scale, resolution |
| `Super+B` | give the bar's three groups a glass background, or take it away |
| `Super+V`, `Super+.`, `Super+Y` | clipboard, emoji, wallpaper |
| `Super+Return`, `Super+E` | Ghostty, Luciole |
| `Super+O`, `Alt+Tab` | overview, window switcher with previews |
| `Super+arrows` or `Super+HJKL` | focus; add `Shift` to move, `Ctrl` for another monitor |
| `Super+R`, `Super+-` / `Super+=` | next column width, narrower / wider |
| `Super+[` / `Super+]`, `Super+W` | stack windows in a column, show the stack as tabs |
| `Super+Q`, `Super+F`, `Super+M`, `Super+T` | close, fullscreen, full width, float |
| `Super+1..9`, `Super+Page_Up/Down` | workspaces; add `Shift` to take the column along |
| `Super+X`, `Super+Alt+L`, `Super+Alt+V` | power menu, lock, VPN |
| `Print`, `Shift+Print`, `Alt+Print`, `Super+Print` | region, screen, window, annotated screenshot |

Check Horizon before a switch, in a hidden session: `nix run .#horizon-test`.

## Development environments

```bash
mkdir ~/my-app && cd ~/my-app
cp -r ~/kiln-nix/dev/templates/go/. .   # or node, java, python, python-ai, rust
direnv allow
```

Templates are standalone, so a copied project does not depend on this repository. Company projects use a personal env from `dev/company/` without adding Nix files to the company repo (see [`dev/company/README.md`](dev/company/README.md)).

## VPN and secrets

Secrets never enter Git: `secrets/*` is ignored except its README and the sops-encrypted `secrets.yaml`. Tunnels are used through NetworkManager:

```bash
nmcli connection import type wireguard file ~/kiln-nix/secrets/wg0.conf
vpn-toggle    # or Super+Alt+V — also handles Proton VPN and Tailscale
vpn-status
```

See [`secrets/README.md`](secrets/README.md) and [`docs/tailscale.md`](docs/tailscale.md).

## Validate and rebuild

```bash
nix fmt                                   # nixfmt, biome, shfmt
nix flake check                           # evaluation, desktop config validation, pi extension tests
nixos-rebuild dry-build --flake .#nixos
sudo nixos-rebuild switch --flake .#nixos --accept-flake-config
```

## Updating

Update one flake input at a time and check what will compile before switching:

```bash
git tag pre-update-$(date +%Y%m%d)
nix flake update nixpkgs
nix build --dry-run --no-link .#nixosConfigurations.nixos.config.system.build.toplevel
nix flake check
```

| Input | Cost |
|---|---|
| `nixpkgs` | kernel modules (~10 min) when the kernel moves |
| `nixpkgs-unstable` | usually cached (also provides the shell and coding agents) |
| `pi` | cached via `pi.cachix.org` |
| `home-manager`, `spicetify-nix` | seconds |

Third-party pi extensions are pinned in [`pi/packages.nix`](pi/packages.nix), not as flake inputs:

```bash
scripts/update-pi-extensions.py                # report outdated pins
scripts/update-pi-extensions.py --update NAME  # bump one (or --update-all)
scripts/update-pi-extensions.py --rehash       # re-capture npm hashes after a nodejs bump
```

A `hash mismatch in fixed-output derivation … node-modules` error after a nixpkgs bump is expected: the build is reporting the new npm hash. `--rehash` captures it.

## Rollback

```bash
sudo nixos-rebuild switch --rollback
git log --oneline --tags
```
