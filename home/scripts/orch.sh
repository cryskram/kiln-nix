# orch — Claude <-> pi peer orchestration over herdr panes (TUI) or hc terminals (app).
# State lives outside repos: ~/.local/state/orch/<cwd-slug>/<NN-topic>/{brief.md,result.md,questions.md,pane,name,cwd,backend}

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

backend() {
  if [ -n "${ORCH_BACKEND:-}" ]; then
    echo "$ORCH_BACKEND"
  elif [ -n "${HC_TERMINAL_ID:-}" ]; then
    echo hc
  else
    echo herdr
  fi
}
rbackend() { cat "$1/backend" 2>/dev/null || echo herdr; }

# Resolve the lead (this Claude's) pane. $HERDR_PANE_ID and process ancestry are NOT trusted:
# in resumed/forked sessions both can point at another pane (verified 2026-12-09).
# Order: ORCH_LEAD_PANE override -> session-id match -> the single Claude pane in 'working'
# state (we are mid-tool-call, so we are working). Ambiguous -> refuse rather than guess.
me() {
  if [ -n "${ORCH_LEAD_PANE:-}" ]; then
    echo "$ORCH_LEAD_PANE"
    return
  fi
  if [ "$(backend)" = hc ]; then
    [ -n "${HC_TERMINAL_ID:-}" ] || die "HC_TERMINAL_ID unset (set ORCH_LEAD_PANE=<terminal address>)"
    hc get "$HC_TERMINAL_ID" >/dev/null 2>&1 || die "terminal $HC_TERMINAL_ID not found"
    echo "$HC_TERMINAL_ID"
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
  local lead ping="herdr agent prompt"
  lead=$(me)
  backend >"$run/backend"
  [ "$(backend)" = hc ] && ping="hc send"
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
  $ping $lead "pi $n-$topic needs a decision: $run/questions.md"
  then stop and wait. Ping for nothing else (it queues in the lead's input).
- You may use your own subagents for parallel/side work; keep their output out of result.md except conclusions.
- Be terse in result.md. Evidence over narrative.

## Task
EOF
    cat # task text from stdin
  } >"$run/brief.md"
  echo "$run"
}

mine_of() {
  local f d out=""
  for f in "$STATE"/*/*/pane; do
    [ -f "$f" ] || continue
    d=$(dirname "$f")
    [ "$(cat "$d/lead" 2>/dev/null)" = "$1" ] && out+="$(cat "$f") "
  done
  echo "$out"
}

# Pick where the next worker goes: "<pane> <right|down>", or empty = split the lead.
# Preference (not a rule): lead keeps the left; workers tile the rest. Among this lead's live
# worker panes in the lead's tab, take the largest and split its longer side (a terminal cell is
# ~2x taller than wide, so right if w >= 2h else down) -> workers fill out as a grid, not a column.
pick_target() {
  local lead="$1" mine
  mine=$(mine_of "$lead")
  [ -n "$mine" ] || return 0
  herdr pane layout --pane "$lead" | MINE="$mine" python3 -I -c '
import sys,json,os
mine=set(os.environ["MINE"].split())
ps=[p for p in json.load(sys.stdin)["result"]["layout"]["panes"] if p["pane_id"] in mine]
if ps:
    b=max(ps,key=lambda p:p["rect"]["width"]*p["rect"]["height"]); r=b["rect"]
    print(b["pane_id"], "right" if r["width"]>=2*r["height"] else "down")'
}

spawn_herdr() {
  local run="$1" lead="$2" force="$3" name cwd out pane target dir pick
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
}

# hc names are 1-32 of a-z0-9-_ and unique among live terminals: truncate and end with a short hash of the run dir.
spawn_hc() {
  local run="$1" lead="$2" force="$3" name cwd out addr dir=right
  name="$(printf '%s' "pi-$(basename "$run")" | cut -c1-26)-$(printf '%s' "$run" | cksum | cut -d' ' -f1 | tail -c 5)"
  cwd=$(cat "$run/cwd")
  [ "$force" = right ] || [ -z "$(mine_of "$lead")" ] || dir=down
  out=$(hc run --bg --name "$name" --cwd "$cwd" --no-notify --outlive-parent pi "Read $run/brief.md and do exactly what it says.") || die "pi failed to start"
  addr=$(echo "$out" | jget 'd["address"]')
  echo "$addr" >"$run/pane"
  echo "$name" >"$run/name"
  for _ in 1 2 3 4 5 6; do
    herdr-app "do" terminal.keep --terminal "$addr" --place "$dir" >/dev/null 2>&1 && break
    sleep 1
  done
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
  local lead
  lead=$(me)
  echo "$lead" >"$run/lead"
  case "$(rbackend "$run")" in
    hc) spawn_hc "$run" "$lead" "$force" ;;
    *) spawn_herdr "$run" "$lead" "$force" ;;
  esac
  echo "spawned $(cat "$run/name") in $(cat "$run/pane") (lead $lead)"
}

# hc wait exits 0 on timeout, so poll it in chunks until the deadline; sets st for cmd_wait.
# It also reports idle at startup, before pi picks up the launch task: idle with no result/questions is re-polled ~30s.
wait_hc() {
  local addr="$1" t="$2" end out reason ended left idle=0
  end=$((SECONDS + t))
  while :; do
    left=$((end - SECONDS))
    [ "$left" -gt 0 ] || {
      echo "TIMEOUT after ${t}s ($addr)"
      exit 2
    }
    out=$(hc wait "$addr" --timeout $((left < 300 ? left : 300))) || {
      echo "GONE $addr — run: orch peek <run>"
      exit 5
    }
    reason=$(echo "$out" | jget 'd.get("reason") or ""')
    st=$(echo "$out" | jget 'd.get("status") or ""')
    ended=$(echo "$out" | jget 'd.get("ended")')
    case "$reason" in
      timeout) continue ;;
      message)
        [ -f "$QFILE" ] && [ ! -f "$RFILE" ] && return 0
        continue
        ;;
    esac
    [ "$st" = error ] && st=blocked
    [ "$ended" = True ] && [ -z "$st" ] && st=exited
    if [ "$st" = idle ] && [ ! -f "$RFILE" ] && [ ! -f "$QFILE" ] && [ "$idle" -lt 10 ]; then
      idle=$((idle + 1))
      sleep 3
      continue
    fi
    return 0
  done
}

# Block until the worker has run and gone idle/done/blocked. Run via run_in_background to be woken free.
cmd_wait() {
  local run="${1:-}" t="${2:-1800}"
  run_ok "$run"
  local name st out
  name=$(cat "$run/name")
  QFILE="$run/questions.md"
  RFILE="$run/result.md"
  if [ "$(rbackend "$run")" = hc ]; then
    wait_hc "$(cat "$run/pane")" "$t"
  else
    herdr agent wait "$name" --until working --timeout 15000 >/dev/null 2>&1 || true # avoid the idle-before-working race
    out=$(herdr agent wait "$name" --until idle --until "done" --until blocked --timeout $((t * 1000)) 2>&1) || {
      echo "TIMEOUT after ${t}s ($name)"
      exit 2
    }
    st=$(echo "$out" | jget 'd["result"]["agent"]["agent_status"]')
  fi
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

worker_state() {
  local d="$1"
  if [ "$(rbackend "$d")" = hc ]; then
    hc get "$(cat "$d/pane")" 2>/dev/null | jget 'd["status"]["state"] if d.get("status") else d["state"]' 2>/dev/null || true
  else
    herdr agent get "$(cat "$d/name")" 2>/dev/null | jget 'd["result"]["agent"]["agent_status"]' 2>/dev/null || true
  fi
}
worker_close() {
  local d="$1"
  if [ "$(rbackend "$d")" = hc ]; then
    hc kill "$(cat "$d/pane")" >/dev/null 2>&1 || true
    hc rm "$(cat "$d/pane")" >/dev/null
  else
    herdr pane close "$(cat "$d/pane")" >/dev/null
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
  if [ "$(rbackend "$run")" = hc ]; then hc read "$(cat "$run/pane")" | tail -n "${2:-30}"; else
    herdr pane read "$(cat "$run/pane")" | tail -n "${2:-30}"
  fi
}
cmd_steer() {
  local run="${1:-}"
  shift
  run_ok "$run"
  if [ "$(rbackend "$run")" = hc ]; then hc send "$(cat "$run/pane")" "$*" >/dev/null && echo sent; else
    herdr agent prompt "$(cat "$run/name")" "$*" >/dev/null && echo sent
  fi
}
cmd_close() {
  local run="${1:-}"
  run_ok "$run"
  worker_close "$run" && rm -f "$run/pane" && echo closed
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
    st=$(worker_state "$d")
    if [ -z "$st" ]; then
      rm -f "$f"
      continue
    fi
    if [ -f "$d/result.md" ] && { [ "$st" = idle ] || [ "$st" = "done" ] || [ "$st" = finished ]; }; then
      worker_close "$d" 2>/dev/null || true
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
