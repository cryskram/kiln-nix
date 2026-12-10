# Claude + pi peer orchestration

Date: 2026-12-09. Claude Code (lead) and pi on opencode-go (worker) run side by side in herdr panes, so both subscriptions get used at once instead of switching between them.

## Why

- Two subscriptions, one person: delegating bulk work (research, scouting, well-specified implementation, test runs) to pi keeps Claude's budget for planning, review and risky calls.
- Live visibility: each worker is a real herdr pane, not a hidden headless run.
- Low token cost: Claude reads one short `result.md`, never pi's scrollback.

## What

- **`orch`** (`home/scripts/orch.sh`, packaged in `home/scripts.nix`): `new` writes a brief, `spawn` splits a pane and starts pi, `wait` blocks until pi is idle/done/blocked, `result`, `peek`, `steer`, `close`, `ls`, `prune`.
- **Skill `pi-peer`** (`home/claude/skills/pi-peer/SKILL.md`, linked by `home/claude-code.nix`): tells Claude when and how to delegate.
- **Mailbox** outside every repo: `~/.local/state/orch/<cwd-slug>/<NN-topic>/{brief.md,result.md,questions.md}`, pruned after 7 days. The pi-side rules travel inside each brief, so pi's own config (a read-only home-manager file) is untouched.
- **Wake-up:** Claude runs `orch wait` in the background and is woken for free; pi pings Claude only to ask a decision, and the ping queues until Claude's turn ends (tested).
- **Tiling:** the first worker goes right of Claude; later ones split the largest worker pane along its longer side (a grid). A preference, not a rule: `--right` forces a split of the lead.
- **Closing:** panes are never closed automatically (a finished worker stays steerable). `orch reap` closes this lead's workers that have a `result.md` and are idle/done, and keeps working or blocked ones; `orch result` hints when a pane is still open, and the skill makes `orch reap` the last step before the summary. Added after a session left two finished workers open (2026-12-09).
- **herdr-app backend (added 2026-12-10):** `orch` also drives herdr-core terminals via `hc` when `$HC_TERMINAL_ID` is set; each run records its backend. Workers start with `hc run --bg --no-notify --outlive-parent pi`, wait via `hc wait` polled in 300s chunks (it exits 0 on timeout), and are placed with `herdr-app do terminal.keep` (best effort, no grid tiling).
- **Pi's own subagents** stay on the packaged `pi-subagents` (herdr sidebar metadata, `/subagents-fleet` inspector).

## Tradeoffs

- `pi-herdr-subagents` was vetted and rejected: it duplicates `pi-subagents`, clashes on the `subagent` tool name, pins pi ~1.3 and writes `#!/bin/bash` scripts that fail on NixOS.
- The lead pane cannot be read from `$HERDR_PANE_ID` or process ancestry (both wrong in resumed/forked sessions). `orch` matches the session id, then the single Claude pane in `working` state, and refuses to guess; `ORCH_LEAD_PANE` overrides.
- `agent wait` straight after `agent prompt` returns instantly (still idle), so `orch wait` first waits for `working`.
- About four workers fit readably; more shrink below ~20 columns.
- Pi's report is a claim, not evidence: the lead reviews diffs and tests before calling work done.
