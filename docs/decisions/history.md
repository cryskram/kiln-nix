# Earlier desktops and themes

What came before [`niri-horizon.md`](niri-horizon.md) and [`theme-catppuccin.md`](theme-catppuccin.md), and why each was replaced. The full records are in Git history; tagged states can be checked out.

## Desktops

| From | Desktop | Why it was replaced | Last state |
|---|---|---|---|
| Sep 2026 | niri, hand-made Quickshell bar | worked but looked generic | Git history |
| 6 Sep 2026 | niri + Noctalia | rebuilt from source on every update (~15 min) | Git history |
| 15 Oct 2026 | niri + DankMaterialShell, later Dux Shell | tried Caelestia, made for Hyprland | Git history |
| Nov 2026 | Hyprland + Caelestia | config and shell came as one opinionated unit | `caelestia-hyprland` |
| 17 Nov 2026 | Hyprland + Dux Shell | workspaces are global, not per monitor; needed much glue | `hyprland-dux` |
| 3 Dec 2026 | niri + Dux Shell | wanted compositor, shell, files and login from one project | `niri-dux` |
| 24 Dec 2026 | Umbriel + Noctalia | aborted three times on a libinput 1.33.0 bug, closing every window | `047d57e` |
| 26 Dec 2026 | Hyprland + Noctalia | felt difficult; its overview needed a plugin inside the compositor | `8c1d8c3` |

Worth remembering:

- libinput must stay at 1.33.1 or later ([umbriel#1295](https://github.com/noctalia-dev/umbriel/issues/1295)); 1.33.0 aborted Umbriel on some touchpad taps, and other compositors use the same library.
- Shells that rewrite their own config from a settings window do not mix with files Nix owns.

## Themes

Tokyo Night, Catppuccin, Gruvbox Dark (17 Nov 2026), Everforest Dark (the same day), then Catppuccin Mocha (18 Nov 2026). Moving to Everforest introduced swappable palettes in `theme/palettes/`, which is why Gruvbox and Everforest are still one line away.
