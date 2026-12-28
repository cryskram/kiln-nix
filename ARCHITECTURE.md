# Architecture

How the repository is put together, and the non-obvious reasons behind it. Code comments are kept to a minimum; the *why* lives here and in [`docs/decisions/`](docs/decisions/).

## Layout

```
flake.nix                 inputs, formatter (treefmt), desktop config check, the `nixos` system
configuration.nix         host: boot, locale, audio, printing, the user account
hardware-configuration.nix  generated — do not edit
modules/                  NixOS modules (imported by modules/default.nix)
  nix.nix                 nix settings, GC, nixpkgs-unstable overlay
  core.nix                Home Manager wiring, session variables, desktop services
  pi/                     pi coding agent: default.nix (agent), guard.nix (permissions), mcp.nix (MCP servers)
  desktop.nix             niri, portals, the lock screen's password checks
  sddm/                   login screen, drawn like the lock screen
  theme, shell, docker, incus, cron, ollama, direnv, vpn, tailscale, ssh, android, nix-ld, sops
home/                     Home Manager modules (imported by home/default.nix)
  niri/                   niri config, coloured from the tokens
  horizon/                our desktop shell: shell/ is the QML, default.nix the theme and services
  scripts/*.sh            user scripts, built with writeShellApplication (shellcheck at build time)
theme/                    tokens.nix (selects the active palette), palettes/ (catppuccin mocha/macchiato, everforest, gruvbox), wallpapers.nix (pinned collections)
pi/                       pi assets: extensions (TS), skills, brain, themes, pinned packages
pkgs/                     packages missing from nixpkgs
dev/                      devenv fragments and project templates
```

`flake.nix` passes two special arguments to every module: `inputs` (all flake inputs) and `user` (the account name). Paths under the user's home are derived from `config.users.users.${user}.home`, never hard-coded.

## Nix

- **Unstable packages** come from one overlay in `modules/nix.nix`. It uses `import nixpkgs-unstable { config = prev.config; }` rather than `legacyPackages`, because `legacyPackages` carries nixpkgs' default config and refuses unfree packages such as `claude-code`.
- **`nix flake check`** builds the niri config, which runs `niri validate`. It also runs `pi/extensions/tests/`: the Google extension against a stubbed network, and `guard.nix` through pi-guard's own matcher. Those tests import pi's `pi-ai-extension-view.js` as `pi-ai`, because pi's extension loader makes the same substitution.
- **Formatting** is `nix fmt` (treefmt with nixfmt, Biome and shfmt).
- **Rebuilds and GC** go through `nh` (`nh os switch`, flake path preset). Its weekly `nh clean` replaces `nix.gc`: it also removes stale `result`/direnv GC roots and always keeps the last 5 generations, so a quiet week never deletes every rollback.
- **Ad-hoc tools** come from `nix-index-database` (prebuilt weekly index, no local `nix-index` run): `, <cmd>` runs a command from whichever package provides it, and fish's command-not-found names that package. Nothing is installed, unlike `nix profile`.

## Visual system

`theme/palettes/*.nix` are the only places colours are defined, and `theme/tokens.nix` picks the active one. Each palette exports the same shape: `accents` (red…purple, exposed as `tokens.palette`), `colors` (roles such as `background`, `accent-primary`, `error`, plus the 16-slot ANSI list), and `apps` (GTK theme, icon colourway, cursor, Neovim colorscheme, pi theme, wallpaper set). Everything themed derives from it: niri's borders, Horizon, Ghostty, fish, starship, the Claude Code status line, Spotify (spicetify), Sioyek, GTK/icons/cursor, Neovim, pi, and SDDM. bat and delta use the `base16` theme, so they follow the terminal palette instead of naming a theme.

Apps whose theme is a user choice (Zed, VS Code, browsers) only get the theme made available, never selected btop is the middle case: it rewrites `btop.conf` from its own menu, so the repo owns only `btop/themes/kiln.theme` (generated from the palette) and seeds `btop.conf` once with `color_theme = "kiln"`. Picking another theme in btop sticks; staying on `kiln` follows palette switches. zathura and fzf have no theme picker, so their colours are owned outright.

Blur is decorative: niri blurs translucent windows and Horizon's panels, and Ghostty's `background-opacity` lets it show through.

## Desktop session

niri with Horizon, a shell of our own; why, and what came before, is in [`docs/decisions/niri-horizon.md`](docs/decisions/niri-horizon.md).

- **niri** runs `home/niri/config.kdl`, validated while building.
- **Horizon** (`home/horizon/shell/`) is QML run by Quickshell as `horizon.service`. `Niri.qml` follows niri's event stream; `System.qml`, `Sky.qml`, `Notices.qml` and `Usage.qml` hold the data, `Tools.qml` the timer, recorder and colour picker; `Stats.qml` and `Tunnels.qml` only read while the day panel is open; `Panels.qml` shows one panel at a time. `Theme.qml` is generated from the tokens. What the user picks at run time (wallpaper, bar style, do not disturb, night light) is in `~/.local/state/horizon/state.json`.
- **Movement** goes through `Motion.qml` and `Glide.qml`, so it shares one set of timings and can be turned off (launcher, "Animations").
- **Window previews.** niri cannot show a hidden window, so `Snapshots.qml` keeps a small picture of each window from when it last came to rest on screen or the map was hovered, in the runtime folder (memory, not disk). `grim` takes them: Quickshell's own `ScreencopyView` crashes the shell ([quickshell#1094](https://github.com/quickshell-mirror/quickshell/issues/1094)), so do not use it.
- **Screens.** `Displays.qml` arranges outputs with `niri msg output`, which lasts until logout; permanent settings belong in `config.kdl`. If no screen is lit, it turns the laptop's back on.
- **AI page.** `Usage.qml` shows plan limits from `ai-usagebar` and reads `~/.claude/sessions/*.json` (state, name and folder only, never transcripts) to show which Claude Code sessions wait for the user. That file format is undocumented and may change.
- **Living sky.** Unless a wallpaper is picked, the picture follows the sun: `theme/skies.nix` lists pictures for dawn, day, dusk and night, and where each one's water starts. The login screen reads the same file.
- **Alt+Tab** is `Switcher.qml`; niri only sends each press. `horizon-alt-held` asks the keyboard once whether Alt is still down, for quick taps, which works because the user is in the `input` group. `Super+Tab` stays niri's own switcher.
- **Login screen.** `modules/sddm/` is the lock screen's twin and shares `Waterline.qml` and `PasswordBox.qml`, so those two may only use plain QtQuick.
- **Self-test.** `nix run .#horizon-test` (`home/horizon/test/`) starts this repo's Horizon in niri inside a headless weston, with stand-ins for passwords, screens, accounts and the network, and no system bus. `--pictures DIR` saves every panel. It is not part of `nix flake check`, because it needs a GPU.
- **Commands.** `horizon toggle day|launcher|session|wallpaper`, `horizon page wifi`, `horizon search ";"`, `horizon bar`, `horizon record`. `horizon-menu` is a chooser for scripts.
- **Lock.** `horizon-lock` locks through Horizon and falls back to swaylock if it does not answer. If the shell dies while locked, niri keeps the screen covered, and the restarted shell locks again (marker `$XDG_RUNTIME_DIR/horizon.locked`). swayidle calls it after 5 minutes and before sleep.
- **Weather** comes from wttr.in, which finds the place from the IP address.
- **Wallpapers** (`theme/wallpapers.nix`) are named collections fetched by hash (orangci/walls-catppuccin-mocha, Apeiros-46B/everforest-walls, AngelJumbo/gruvbox-wallpapers) into `~/Pictures/Wallpapers/<set>`.

## Pi

The agent is configured in `modules/pi/default.nix` through pi.nix's `programs.pi.coding-agent`.

- **Virtual `auto` model.** `pi/extensions/jev-router.ts` registers `opencode-go/auto`. It sits under the `opencode-go` provider because pi resolves credentials by provider. Anything that builds its own resource loader must load the router explicitly:
  - subagents run without ambient extensions, so `subagents.defaultSubagentOnlyExtensions` lists the router and `pi-web-access`;
  - pi-btw reads `~/.pi/agent/btw.json`, which lists the router;
  - pi-web-access cannot stream a virtual model, so `web-search.json` pins a concrete one.
- **Subagents** inherit project context, global context and skills explicitly (pi-subagents omits them by default). `deepseek-*` models are avoided for tool-driven roles because they emit tool calls as text.
- **pi-lens** would otherwise install language servers imperatively; `PI_LENS_DISABLE_*_INSTALL` stops that, and servers come from devenv shells.
- **Company skills** stay outside the repo and are passed with `--skill` paths.

### Permissions (`modules/pi/guard.nix`)

pi-guard matches tool names exactly and takes the **last** matching rule; settings are serialised sorted, so `*` (bash) and `**` (paths) act as catch-alls. A tool with no rule falls through to `ask`, which **blocks** headless runs (subagents, `pi -p`). The rule set is therefore complete: every tool any extension or MCP server registers is listed. When adding an extension or MCP server, add its tools (`/guard list` shows the effective policy; MCP direct tools are named `<server>_<tool>`).

- pi-guard looks inside `sudo`, `env`, `bash -c` and similar, but not `run0`, so each deny/ask rule is repeated with a `run0` prefix.
- Bash rules match the command name exactly and glob the remaining tokens, so database clients are listed by name (`psql`, `mysql`, …). `dd` is denied outright because no glob reliably matches its `of=` path.
- Path rules use `**`, not `*`: a single `*` does not cross `/`.
- Reads are deliberately unrestricted; writes and edits are blocked for keys, `.env` files and `secrets/`.
- `ast_grep_replace` writes through an array parameter that path rules cannot see.
- Slack posting is allowed without a prompt; deleting a Slack message asks.

### MCP (`modules/pi/mcp.nix`)

pi-mcp-adapter replaces pi's built-in MCP (`-builtin:mcp`) and reads `~/.pi/agent/mcp.json`. Disable a server globally with `enabled = false;` in its entry, or per project with `/mcp-adapter disable <name>`.

- **Slack** uses korotovsky/slack-mcp-server with a user session (xoxc/xoxd) or app token, read at start-up from gitignored files in `secrets/` by `modules/pi/slack-mcp.sh`, so no credential reaches the Nix store. Caches are pinned to `~/.cache/slack-mcp`; they are what resolve `#channel` and `@user_dm`, so never run with `-no-cache`. Write tools are registered only when named in `--enabled-tools`, and posting additionally needs `SLACK_MCP_ADD_MESSAGE_TOOL`. See [`docs/slack.md`](docs/slack.md).
- **Bruno** runs real requests from the pinned workspaces; treat its output as live traffic.
- **VeriDB** is built in `~/Projects/veridb`; its credentials stay in that project's `.env`.

## Scripts

`home/scripts/*.sh` become commands via `writeShellApplication`. `vpn-toggle` deliberately leaves `systemctl` to the system `PATH`: the passwordless sudo rules in `modules/vpn.nix` match `/run/current-system/sw/bin/systemctl` exactly.

- `get-sts` keeps the source profile (long-term IAM key) and the target profile (session credentials) separate; writing session credentials into the source profile destroys its key.
- `figma-session-import` copies Chrome's Figma cookies into figma-linux, whose own browser login stores an incomplete set. See [`docs/figma.md`](docs/figma.md).

## Known caveats

- `modules/vpn.nix` checks for tunnel configs in `secrets/` with `builtins.pathExists`. Flakes only see Git-tracked files, and `secrets/` is gitignored, so those units are never generated from a Git checkout. NetworkManager imports (which `vpn-toggle` prefers) are unaffected. A working declarative route needs a secret manager such as sops-nix or agenix, which would also keep the config out of the world-readable store.
- The gh credential helper is configured as `!gh auth git-credential` (resolved from `PATH`) rather than through Home Manager's option, which pins a store path that breaks once that gh is garbage-collected.
