# Hyprland + Noctalia

Date: 2026-12-26. Superseded by [`niri-horizon.md`](niri-horizon.md) on 2026-12-27. Supersedes [`umbriel-noctalia.md`](umbriel-noctalia.md); its last commit is `047d57e`.

## Why

- **Umbriel aborted three times** (24 December 18:40, 26 December 00:59 and 01:01), closing every window. All three stopped on the same assertion, `tp_tap_handle_state: tp->tap.nfingers_down <= tp->nfingers_down`, in libinput 1.33.0.
- **The bug is libinput's, not Umbriel's or Noctalia's** ([umbriel#1295](https://github.com/noctalia-dev/umbriel/issues/1295)), and 1.33.1 fixes it. Hyprland uses the same library, so `nixpkgs-unstable` must stay at or past 2026-12-24.
- **Hyprland** is the more mature compositor, with the larger community.
- **Noctalia stays**: it was liked, and its settings carry over. Caelestia was tried on Hyprland the same day and rejected.

## What

- Hyprland 0.57 with one Lua file of our own. The binds follow the Umbriel ones.
- Noctalia and Luciole as before. SDDM with the Astronaut theme is back as the login screen, because the user preferred its look to Noctalia's greeter.
- Umbriel, Caelestia and niri are gone; there is no fallback session. Recover by booting an older generation.

## Tradeoffs

- Workspaces are global, not per monitor.
- Hyprland has no overview of its own. `Super+O` uses the Hyprspace plugin, which runs inside the compositor: a crash there ends the session, and a Hyprland update can break its build. Remove it at the first crash.
- Hyprland accepts only scales that divide the panel evenly: 1 on the laptop, 1.07 on HDMI.
