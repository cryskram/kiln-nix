---
name: pi-peer
description: Delegate work to a pi (opencode-go) peer in a herdr split pane (TUI) or herdr-app terminal while Claude keeps working in parallel. Use when the user says to use pi / delegate / offload / run in parallel with pi, or when a bulk, well-specified task (research, scouting, implementation of a clear spec, test runs, boring refactors) would be cheaper on the pi subscription. Only inside herdr or herdr-app.
---

# pi-peer — Claude (lead) + pi (worker), parallel, via `orch`

Claude is the lead: owns decisions, review and anything ambiguous or risky. Pi does bulk work on the opencode-go subscription. Both run at once; pi shows up as a live split next to you (its own subagents show in `/subagents-fleet`).

## Flow (all via `~/.local/bin/orch`; mailbox is `~/.local/state/orch/<cwd-slug>/<NN-topic>/`, never in the repo)
1. **Brief** — task on stdin, run dir comes back. Be specific: goal, exact paths pi may touch, how to verify, what NOT to do.
   `RUN=$(orch new <topic> [--cwd DIR] <<'EOF' ... EOF)`
2. **Spawn** — `orch spawn "$RUN"`. Starts pi in a new split and sends a one-line prompt. Tiling is automatic: 1st worker goes right of Claude, later ones split the largest worker pane along its longer side (grid; ~4 workers fit readably). Claude's pane is only split with `--right`.
3. **Keep working yourself.** Do not poll. Start the wait in the background so you are woken for free:
   `orch wait "$RUN" 1800` with `run_in_background: true`.
4. **On wake**, read exit code/line: `DONE` → `orch result "$RUN"` (≤40 lines; that is all you read). `QUESTION` → read `questions.md`, answer with `orch steer "$RUN" "<answer>"`. `BLOCKED`/`IDLE-NO-RESULT`/`TIMEOUT` → `orch peek "$RUN" 30` once, then steer or `orch close`.
5. **Review** pi's output yourself before telling the user it is done (diff, tests). Pi's result is a claim, not evidence.
6. **Always close the panes before your final summary:** run `orch reap` (closes every finished worker of yours; keeps ones still working or blocked), or `orch close "$RUN"` for one. Panes are never closed automatically, and a session that skips this leaves idle pi panes open. `orch prune` removes runs >7 days.

## Rules
- **Token discipline:** never `herdr pane read` / `hc read` or paste pi's scrollback unless stuck; never copy big content into prompts, put it in brief.md. One-line prompts only.
- **No worktrees.** Parallel workers get disjoint paths; say so in each brief. Two workers must not edit the same file.
- **Pi must not** commit, push, deploy, or touch prod. State-changing actions stay with Claude (and the user's go-ahead).
- **Escalation:** pi may ping Claude only for decisions; the message queues until your turn ends (verified). Completion needs no ping.
- **Own pane:** `orch me` resolves it (never trust `$HERDR_PANE_ID`; it can be stale in resumed sessions; in herdr-app it is `$HC_TERMINAL_ID`). If it reports ambiguity, set `ORCH_LEAD_PANE`.
- Not in herdr (`HERDR_ENV` unset) and not in herdr-app (`HC_TERMINAL_ID` unset) → do not use this skill. `orch` picks the backend itself and records it per run; `ORCH_BACKEND=herdr|hc` forces one.
- After a run that mattered, add 2-3 lines to the vault worklog (summary only, no raw briefs).
