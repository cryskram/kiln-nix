# Visual spec

What the desktop should look and feel like. How it is built is in [`ARCHITECTURE.md`](ARCHITECTURE.md); working rules are in [`AGENTS.md`](AGENTS.md).

## Direction

A sophisticated workstation that looks engineered, not a stereotypical cyberpunk interface. No heavy neon, fake hacker text, Matrix rain, scanlines, glowing borders or clutter.

When goals conflict: reliability, then usability, then looks, then decoration. A beautiful desktop that breaks when a network adapter disappears is not finished.

## Colour and type

- Colours come from the tokens (`theme/tokens.nix`, Catppuccin Mocha) and never appear as literals anywhere else. Horizon gets them through the generated `Theme.qml`.
- Bricolage Grotesque in Horizon and on the login screen, Inter in applications, JetBrains Mono in terminals and editors.

## Surfaces

- Panels are translucent, rounded and float over the desktop. A soft shadow lifts them off dark windows; there are no outlines, except the red edge on an urgent notification.
- Transparency shows layering, so the whole desktop is not see-through.
- Blur is decoration. Without it, everything must still be readable.

## Movement

- Animation explains a change of state and never slows down a repeated action.
- All timings come from `Motion.qml`, and movement can be turned off.

## The bar

- Shows a live map of the window strip, the time and a few status icons. Detail belongs in the day panel.
- Survives long titles, many workspaces, missing devices and several screens without overflowing, clipping or overlapping. Use flexible layouts and truncation, not fixed widths.

## Panels, launcher and notifications

- One panel at a time, all sharing the same surface, type, spacing and movement.
- The launcher is keyboard-first and opens instantly.
- Notifications are compact, dismissible, kept in a list, and aware of urgency.

## Login and lock

The two screens are twins: the clock stands on the wallpaper's waterline and the password box is the same. Reliability and correct authentication come before looks.
