# Umbriel + Noctalia

Date: 2026-12-24. Superseded by [`hyprland-noctalia.md`](hyprland-noctalia.md) on 2026-12-26. Supersedes [`niri-dms.md`](niri-dms.md). The last niri + Dux Shell state is tagged `niri-dux`.

## Why

- **One family.** Compositor, shell, file manager, file picker, portal and login screen come from the same project and share a look, instead of being themed separately.
- **niri's strengths are kept.** Umbriel has workspaces per monitor and adds the dwindle, master and stacking layouts that niri lacks.
- **No source builds.** Everything is in nixpkgs-unstable and cached, which removes the reason Noctalia was dropped in October.

## What

- Umbriel 1.1.0, Noctalia 5.8.0, Luciole 1.2.0, Noctalia Greeter 1.7.3. Written fresh; nothing carried over from the Dux Shell setup except the tokens, wallpapers and monitor settings.
- Umbriel's packaged config is included and only differences are set.
- swayidle, swaylock, fuzzel, wlogout, satty, Nautilus, File Roller, SDDM and Dux Shell are gone; Noctalia and Luciole cover them.
- niri stays as a fallback session on its stock config, pointed at Ghostty and Noctalia.

## Tradeoffs

- Alt+Tab is Noctalia's switcher, because Umbriel 1.1.0 has none of its own.
- Umbriel reached 1.0 on 2026-12-08, so expect bugs. [Issue 1306](https://github.com/noctalia-dev/umbriel/issues/1306) reports it exiting right after a greeter hands over; it has not happened here. Do not wrap `ExecStart` in a script to work around it: Umbriel only reports readiness when systemd starts it directly, and without that `graphical-session.target` and Noctalia never start.
- Its portal does not support RemoteDesktop, so remote-control apps cannot drive the session.
- Noctalia's plugins are fetched at runtime from its official repository, not pinned by Nix.
