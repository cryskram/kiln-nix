# niri + Dux Shell

Superseded by [`umbriel-noctalia.md`](umbriel-noctalia.md) (2026-12-24); the last state is tagged `niri-dux`. Date: 2026-12-03. Supersedes [`hyprland-dms.md`](hyprland-dms.md). niri is the only compositor; Hyprland and hyprshell were removed. The last Hyprland state is tagged `hyprland-dux`.

## Why

- **Per-monitor workspaces.** Hyprland workspaces are global, so an external display could not carry its own set (journalled 2026-11). niri workspaces belong to each output.
- **A switcher with previews, built in.** niri's `recent-windows` (Alt+Tab) shows window previews and is already configured by Dux's stock `niri.kdl`; hyprshell had no previews and a stuck-switcher bug upstream.
- **Less glue.** The Hyprland setup needed a Lua user layer, per-layout bind logic and a third-party switcher. niri's scrolling model is the only layout, so `user.kdl` is a dozen lines.

## What

- **Compositor:** niri 26.04 from nixpkgs (`programs.niri`), session `niri` from SDDM. `xwayland-satellite` supplies X11 for the few apps that need it.
- **Config:** Dux Shell's stock `niri.kdl`, taken unchanged from the packaged source, plus one appended `include "user.kdl"`. Dux's Settings UI owns `dms/*.kdl`; those are seeded from `niri/dms-defaults/` and follow the repo default until edited (same scheme as before). `dms/binds.kdl` is repo-owned, with Ghostty as the terminal.
- **Idle:** swayidle powers monitors off and on through `niri msg action power-{off,on}-monitors`.
- **Check:** `nix flake check` runs `niri validate` over the installed config plus the seeded defaults.

## Tradeoffs

- niri has one layout (scrolling columns); the dwindle, master and monocle cycling is gone.
- Hovering a fully visible window focuses it (`focus-follows-mouse max-scroll-amount="0%"`). Hyprland's `follow_mouse = 2` scrolled a hovered window without moving focus; niri has no equivalent.
- Blur on Ghostty comes from a `background-effect` window rule in `user.kdl`.
