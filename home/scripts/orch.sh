# orch — Claude <-> pi peer orchestration over herdr panes.
# State lives outside repos: ~/.local/state/orch/<cwd-slug>/<NN-topic>/{brief.md,result.md,questions.md,pane,name,cwd}

STATE="${ORCH_STATE:-$HOME/.local/state/orch}"
PRUNE_DAYS="${ORCH_PRUNE_DAYS:-7}"

die() {
  echo "orch: $*" >&2
  exit 1
}
jget() { python3 -I -c "import sys,json;d=json.load(sys.stdin);print($1)"; }

slug() {
  local p="${1#/}"
  echo "--${p//\//-}--"
}

# Resolve the lead (this Claude's) pane. $HERDR_PANE_ID and process ancestry are NOT trusted:
# in resumed/forked sessions both can point at another pane (verified 2026-12-09).
# Order: ORCH_LEAD_PANE override -> session-id match -> the single Claude pane in 'working'
# state (we are mid-tool-call, so we are working). Ambiguous -> refuse rather than guess.
me() {
  if [ -n "${ORCH_LEAD_PANE:-}" ]; then
    echo "$ORCH_LEAD_PANE"
    return
  fi
  local p
  p=$(herdr agent list | SID="${CLAUDE_CODE_SESSION_ID:-}" python3 -I -c '
import sys,json,os
sid=os.environ.get("SID","")
cl=[a for a in json.load(sys.stdin)["result"]["agents"] if a.get("agent")=="claude"]
m=[a["pane_id"] for a in cl if sid and a.get("agent_session",{}).get("value")==sid]
if not m: m=[a["pane_id"] for a in cl if a.get("agent_status")=="working"]
if len(m)==1: print(m[0])
elif len(m)>1: print("AMBIGUOUS:"+",".join(m))')
  case "$p" in
    "") die "no matching Claude pane (set ORCH_LEAD_PANE=<pane id>)" ;;
    AMBIGUOUS:*) die "several Claude panes are working (${p#AMBIGUOUS:}); set ORCH_LEAD_PANE=<pane id>" ;;
  esac
  echo "$p"
}

run_ok() { [ -f "$1/brief.md" ] || die "not a run dir: $1"; }

cmd_new() {
  local topic="${1:-}" cwd="$PWD"
  [ -n "$topic" ] || die "usage: orch new <topic> [--cwd DIR] < task-text"
  shift
  while [ $# -gt 0 ]; do case "$1" in --cwd)
    cwd="$2"
    shift 2
    ;;
  *) die "unknown arg $1" ;; esac done
  [[ "$topic" =~ ^[a-z0-9-]+$ ]] || die "topic must be [a-z0-9-]"
  local base
  base="$STATE/$(slug "$cwd")"
  mkdir -p "$base"
  local max n
  max=$(find "$base" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sed -n 's/^\([0-9][0-9]*\)-.*/\1/p' | sort -n | tail -1)
  n=$(printf '%02d' $((10#${max:-0} + 1)))
  local run="$base/$n-$topic"
  mkdir "$run" || die "run dir exists: $run"
  local lead
  lead=$(me)
  echo "$cwd" >"$run/cwd"
  {
    cat <<EOF
# Brief $n-$topic
lead_pane: $lead
run_dir: $run
work_dir: $cwd

## Rules (you are peer worker "pi"; the lead is Claude, who makes final decisions)
- Work in work_dir. Touch only files the Task names or clearly implies. Do not commit, push, deploy, or run destructive commands.
- Write your final report to $run/result.md LAST (max 40 lines: outcome, files changed, how you verified, open questions). The lead is woken automatically when you go idle; do NOT ping on completion.
- If you need a decision only the lead can make: write it to $run/questions.md, then run
  herdr agent prompt $lead "pi $n-$topic needs a decision: $run/questions.md"
  then stop and wait. Ping for nothing else (it queues in the lead's input).
- You may use your own subagents for parallel/side work; keep their output out of result.md except conclusions.
- Be terse in result.md. Evidence over narrative.

## Task
EOF
    cat # task text from stdin
  } >"$run/brief.md"
  echo "$run"
}

# Pick where the next worker goes: "<pane> <right|down>", or empty = split the lead.
# Preference (not a rule): lead keeps the left; workers tile the rest. Among this lead's live
# worker panes in the lead's tab, take the largest and split its longer side (a terminal cell is
# ~2x taller than wide, so right if w >= 2h else down) -> workers fill out as a grid, not a column.
pick_target() {
  local lead="$1" mine="" f d p
  for f in "$STATE"/*/*/pane; do
    [ -f "$f" ] || continue
    d=$(dirname "$f")
    [ "$(cat "$d/lead" 2>/dev/null)" = "$lead" ] && mine+="$(cat "$f") "
  done
  [ -n "$mine" ] || return 0
  herdr pane layout --pane "$lead" | MINE="$mine" python3 -I -c '
import sys,json,os
mine=set(os.environ["MINE"].split())
ps=[p for p in json.load(sys.stdin)["result"]["layout"]["panes"] if p["pane_id"] in mine]
if ps:
    b=max(ps,key=lambda p:p["rect"]["width"]*p["rect"]["height"]); r=b["rect"]
    print(b["pane_id"], "right" if r["width"]>=2*r["height"] else "down")'
}

# --right forces a split of the lead (to its right); --down is accepted as a no-op alias for auto.
cmd_spawn() {
  local run="${1:-}" force=""
  run_ok "$run"
  shift || true
  while [ $# -gt 0 ]; do case "$1" in --down) shift ;; --right)
    force=right
    shift
    ;;
  *) die "unknown arg $1" ;; esac done
  local lead name cwd out pane target dir pick
  lead=$(me)
  name="pi-$(basename "$run")"
  cwd=$(cat "$run/cwd")
  target="$lead"
  dir=right
  if [ "$force" != right ]; then
    pick=$(pick_target "$lead")
    [ -n "$pick" ] && {
      target="${pick% *}"
      dir="${pick#* }"
    }
  fi
  echo "$lead" >"$run/lead"
  out=$(herdr pane split --pane "$target" --direction "$dir" --cwd "$cwd")
  pane=$(echo "$out" | jget 'd["result"]["pane"]["pane_id"]')
  case "$pane" in "${lead%%:*}":*) ;; *)
    herdr pane close "$pane" >/dev/null 2>&1 || true
    die "split landed outside lead's workspace ($pane vs $lead); aborted"
    ;;
  esac
  herdr pane rename "$pane" "$name" >/dev/null
  herdr agent start "$name" --kind pi --pane "$pane" >/dev/null || {
    herdr pane close "$pane" >/dev/null 2>&1 || true
    die "pi failed to start"
  }
  echo "$pane" >"$run/pane"
  echo "$name" >"$run/name"
  herdr agent prompt "$name" "Read $run/brief.md and do exactly what it says." >/dev/null
  echo "spawned $name in $pane (lead $lead)"
}

# Block until the worker has run and gone idle/done/blocked. Run via run_in_background to be woken free.
cmd_wait() {
  local run="${1:-}" t="${2:-1800}"
  run_ok "$run"
  local name
  name=$(cat "$run/name")
  herdr agent wait "$name" --until working --timeout 15000 >/dev/null 2>&1 || true # avoid the idle-before-working race
  local out st
  out=$(herdr agent wait "$name" --until idle --until "done" --until blocked --timeout $((t * 1000)) 2>&1) || {
    echo "TIMEOUT after ${t}s ($name)"
    exit 2
  }
  st=$(echo "$out" | jget 'd["result"]["agent"]["agent_status"]')
  [ "$st" = blocked ] && {
    echo "BLOCKED $name — run: orch peek $run"
    exit 3
  }
  if [ -f "$run/questions.md" ] && [ ! -f "$run/result.md" ]; then
    echo "QUESTION from $name: $run/questions.md"
    exit 4
  fi
  if [ -f "$run/result.md" ]; then echo "DONE $name: $run/result.md"; else
    echo "IDLE-NO-RESULT $name — run: orch peek $run"
    exit 5
  fi
}

cmd_result() {
  local run="${1:-}"
  run_ok "$run"
  [ -f "$run/result.md" ] || die "no result.md yet"
  head -c 8000 "$run/result.md"
  [ ! -f "$run/pane" ] || printf '\n(worker pane still open: orch close %s, or orch reap for all finished workers)\n' "$run"
}
cmd_peek() {
  local run="${1:-}"
  run_ok "$run"
  herdr pane read "$(cat "$run/pane")" | tail -n "${2:-30}"
}
cmd_steer() {
  local run="${1:-}"
  shift
  run_ok "$run"
  herdr agent prompt "$(cat "$run/name")" "$*" >/dev/null && echo sent
}
cmd_close() {
  local run="${1:-}"
  run_ok "$run"
  herdr pane close "$(cat "$run/pane")" >/dev/null && rm -f "$run/pane" && echo closed
  echo "reminder: if this run mattered, append 2-3 lines (summary only, no raw briefs) to the vault worklog + open-items."
}
# Close this lead's finished workers: result.md written and agent idle/done. Working or blocked
# workers are kept. Stale pane markers (pane already closed by hand) are dropped silently.
cmd_reap() {
  local lead f d name st n=0 kept=0
  lead=$(me)
  for f in "$STATE"/*/*/pane; do
    [ -f "$f" ] || continue
    d=$(dirname "$f")
    [ "$(cat "$d/lead" 2>/dev/null)" = "$lead" ] || continue
    name=$(cat "$d/name" 2>/dev/null || true)
    st=$(herdr agent get "$name" 2>/dev/null | jget 'd["result"]["agent"]["agent_status"]' 2>/dev/null || true)
    if [ -z "$st" ]; then
      rm -f "$f"
      continue
    fi
    if [ -f "$d/result.md" ] && { [ "$st" = idle ] || [ "$st" = "done" ]; }; then
      herdr pane close "$(cat "$f")" >/dev/null 2>&1 || true
      rm -f "$f"
      n=$((n + 1))
      echo "reaped $name"
    else
      kept=$((kept + 1))
      echo "kept $name (status $st, result.md: $([ -f "$d/result.md" ] && echo yes || echo no))"
    fi
  done
  echo "reap: closed $n, kept $kept"
  [ "$n" -eq 0 ] || echo "reminder: if these runs mattered, append 2-3 lines (summary only) to the vault worklog + open-items."
}
cmd_prune() {
  [ -d "$STATE" ] || exit 0
  find "$STATE" -mindepth 2 -maxdepth 2 -type d -mtime +"$PRUNE_DAYS" -print -exec rm -rf {} +
}
cmd_ls() { [ -d "$STATE" ] && find "$STATE" -mindepth 2 -maxdepth 2 -type d | sort || true; }

case "${1:-}" in
  me) me ;;
  new)
    shift
    cmd_new "$@"
    ;;
  spawn)
    shift
    cmd_spawn "$@"
    ;;
  wait)
    shift
    cmd_wait "$@"
    ;;
  result)
    shift
    cmd_result "$@"
    ;;
  peek)
    shift
    cmd_peek "$@"
    ;;
  steer)
    shift
    cmd_steer "$@"
    ;;
  close)
    shift
    cmd_close "$@"
    ;;
  reap) cmd_reap ;;
  prune) cmd_prune ;;
  ls) cmd_ls ;;
  *)
    cat <<EOF
orch me | new <topic> [--cwd D] <task on stdin> | spawn <run> [--down] | wait <run> [secs] | result <run> | peek <run> [n] | steer <run> <text> | close <run> | reap | ls | prune
EOF
    ;;
esac
