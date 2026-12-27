# niri + Horizon

Date: 2026-12-27. Supersedes [`hyprland-noctalia.md`](hyprland-noctalia.md); its last commit is `04aac6e`.

## Why

- **niri** suits the user better: Hyprland was "difficult", and niri has the overview, 1.1 scaling and previews built in.
- **Something new.** The user asked for a shell of our own rather than another ready-made one.

## What

- **Horizon**, about 2,500 lines of QML on Quickshell 0.3. The idea comes from niri's strip of windows and from the wallpapers' horizons: a live, to-scale map of the strip in the bar, a sky with the real sun, and a lock screen whose clock stands on the wallpaper's waterline.
- Quickshell gives notifications, tray, audio, networking, Bluetooth, polkit and the session lock; the whole interface is ours.
- SDDM with the Astronaut theme, Ghostty and Luciole stay.

## Tradeoffs

- We maintain it; Quickshell updates can break it.
- niri does not report how far a workspace is scrolled. The map follows the focus the way niri does, so it is off after `center-column` until the focus moves.
- niri cannot bind a tap of Super alone, so the launcher is on `Super+Space`.
- Gone with Noctalia: dock, notes, timer, lock screen widgets, and a Settings window.
