# kiln-nix

Reproducible NixOS desktop and developer workstation: [Umbriel](https://github.com/noctalia-dev/umbriel) with the [Noctalia](https://github.com/noctalia-dev/noctalia) shell, themed Catppuccin Mocha, Wayland-only.

![NixOS](https://img.shields.io/badge/NixOS-26.05-blue?logo=nixos)
![Umbriel](https://img.shields.io/badge/compositor-Umbriel-89b4fa)
![Shell](https://img.shields.io/badge/shell-Noctalia-504945)

The Git repository is the single source of truth: clone it and rebuild on compatible hardware.

- **Compositor:** Umbriel — scrolling, dwindle, master and stacking layouts, per-monitor workspaces, overview with live previews; niri stays installed as a fallback session
- **Shell:** Noctalia — bar, dock, launcher, control centre, notifications, lock, idle, wallpapers, screenshots
- **Files:** Luciole (also the Open/Save dialog), yazi in the terminal
- **Wallpapers:** curated Catppuccin, Everforest and Gruvbox collections, pinned by hash, in `~/Pictures/Wallpapers/<set>`
- **Theme:** Catppuccin Mocha from one set of tokens ([`theme/tokens.nix`](theme/tokens.nix)); palettes are swappable
- **Login:** Noctalia Greeter on greetd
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

Umbriel's [packaged binds](https://docs.noctalia.dev/umbriel/keybinds/) apply, plus the additions in [`home/umbriel.nix`](home/umbriel.nix). The essentials:

| Bind | Action |
|---|---|
| `Super` (tap) | launcher |
| `Super+Shift+/` | show all keybinds |
| `Super+Return`, `Super+E` | Ghostty, Luciole |
| `Alt+Tab` / `Alt+Shift+Tab` | previous window / pick from previews of all windows |
| `Super+Q`, `Super+F`, `Super+M`, `Super+T` | close, fullscreen, maximise, toggle floating |
| `Super+arrows` or `Super+HJKL` | focus; `Super+Shift+arrows` moves |
| `Super+1..9`, `Super+Shift+1..9` | go to / move window to workspace |
| `Super+Page_Up/Down` | previous / next workspace; add `Shift` to take the column along |
| `Super+Ctrl+arrows` | focus another monitor; add `Shift` to take the column along |
| `Super+R`, `Super+W`, `Super+O` | cycle column width, tabbed column, overview |
| `Super+[` / `Super+]` | move a window out of its stacked column, or into the neighbouring one |
| `Super+G` | cycle layout: scrolling, dwindle, master, stacking |
| `Super+Space`, `Super+Shift+Space` | toggle scratchpad, send window to it |
| `Super+S`, `Super+V`, `Super+Y`, `Super+I` | control centre, clipboard, wallpaper, shell settings |
| `Super+X`, `Super+Alt+L`, `Super+Escape` | session menu, lock, quit Umbriel |
| `Print`, `Shift+Print`, `Alt+Print`, `Super+Print` | region, full, window, annotated screenshot |
| `Super+Alt+V` | VPN chooser |

Hovering a fully visible window focuses it, so scrolling reaches it without a click.

## Development environments

```bash
mkdir ~/my-app && cd ~/my-app
cp -r ~/kiln-nix/dev/templates/go/. .   # or node, java, python, python-ai, rust
direnv allow
```

Templates are standalone, so a copied project does not depend on this repository. Company projects use a personal env from `dev/company/` without adding Nix files to the company repo (see [`dev/company/README.md`](dev/company/README.md)).

## VPN and secrets

Secrets never enter Git: `secrets/*` is ignored except its README. Tunnels are used through NetworkManager:

```bash
nmcli connection import type wireguard file ~/kiln-nix/secrets/wg0.conf
vpn-toggle    # or Super+Alt+V — also handles Proton VPN and Tailscale
vpn-status
```

See [`secrets/README.md`](secrets/README.md) and [`docs/tailscale.md`](docs/tailscale.md).

## Validate and rebuild

```bash
nix fmt                                   # nixfmt, biome, shfmt
nix flake check                           # evaluation + validates the active compositor config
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
