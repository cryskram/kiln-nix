# Runs inside the hidden niri; every check prints one line.
check() {
  local what=$1
  shift
  if "$@"; then echo "ok      $what"; else echo "FAILED  $what"; fi >>"$WORK/results"
}
is() { [ "$1" = "$2" ]; }
soon() {
  for _ in $(seq 40); do
    "$@" && return 0
    sleep 0.1
  done
  return 1
}
layer() { niri msg -j layers | jq -e --arg n "$1" 'any(.[]; .namespace == $n)' >/dev/null; }
gone() { ! layer "$1"; }
locked() { is "$(horizon locked 2>/dev/null)" "$1"; }
picture() { [ -z "$PICTURES" ] || {
  sleep 0.6
  grim "$PICTURES/$1.png"
}; }
start() {
  WAYLAND_DEBUG=client quickshell -c horizon >>"$WORK/shell.log" 2>>"$WORK/wire.log" &
  shell=$!
}
answers() { horizon locked >/dev/null 2>&1; }
password() {
  wtype "$1"
  sleep 0.2
  wtype -k Return
}

export STATE=$WORK/outputs.json COMMANDS=$WORK/commands
: >"$COMMANDS"
mode='"modes":[{"width":1920,"height":1080,"refresh_rate":60000}],"current_mode":0'
echo "{\"eDP-1\":{\"name\":\"eDP-1\",\"make\":\"Test\",\"model\":\"Laptop\",$mode,\"logical\":{\"x\":0,\"y\":0,\"width\":1920,\"height\":1080,\"scale\":1}}}" >"$STATE"

start
check "starts" soon answers
check "shows the bar" soon layer horizon-bar
check "shows the wallpaper" soon layer horizon-wallpaper
ghostty --gtk-single-instance=false >/dev/null 2>&1 &
soon sh -c 'niri msg -j windows | jq -e "length == 1" >/dev/null'
ghostty --gtk-single-instance=false >/dev/null 2>&1 &
check "keeps a picture of a window" soon sh -c 'ls "$XDG_RUNTIME_DIR"/horizon-shots/*.jpg >/dev/null 2>&1'
picture desktop

for panel in day launcher session wallpaper; do
  horizon toggle $panel
  check "opens $panel" soon layer horizon-panel
  picture $panel
  sleep 0.4
  wtype -k Escape
  check "closes $panel with Escape" soon gone horizon-panel
done
for page in notifications wifi bluetooth sound vpn usage weather system timer screens; do
  horizon page $page
  sleep 0.5
  picture "page-$page"
done
check "stays up through every page" answers
wtype -k Escape
soon gone horizon-panel

focused() { niri msg -j focused-window | jq .id; }
elsewhere() { ! is "$(focused)" "$1"; }
here=$(focused)
horizon next
check "Alt+Tab opens the switcher" soon layer horizon-switcher
picture switcher
sleep 0.3
wtype -P Alt_L -p Alt_L
check "letting go of Alt goes to the previous window" soon elsewhere "$here"
soon gone horizon-switcher
here=$(focused)
touch "$WORK/tapped"
horizon next
check "a quick tap does the same" soon elsewhere "$here"
rm "$WORK/tapped"
soon gone horizon-switcher
here=$(focused)
horizon next
soon layer horizon-switcher
sleep 0.4
wtype -k Escape
soon gone horizon-switcher
check "Escape stays on the same window" is "$(focused)" "$here"

horizon search "=6*7"
sleep 0.8
wtype -k Return
sleep 0.4
check "launcher does sums and copies them" is "$(wl-paste 2>/dev/null)" 42
printf 'alpha\nbeta\n' | timeout 8 horizon-menu Pick >"$WORK/choice" &
sleep 1.2
wtype bet
sleep 0.4
wtype -k Return
sleep 0.4
check "scripts can ask with horizon-menu" is "$(cat "$WORK/choice")" beta

notify-send -a Slack "Hello" "one"
check "shows a notification" soon layer horizon-toast
picture notification

before=$(jq -r .island "$HOME/.local/state/horizon/state.json" 2>/dev/null)
horizon bar
sleep 0.6
check "remembers the bar style" sh -c '[ "$(jq -r .island "$HOME/.local/state/horizon/state.json")" != "$1" ]' sh "$before"

horizon toggle session
soon layer horizon-panel
sleep 0.6
wtype -k Return
check "power menu starts on Lock, wherever the mouse is" soon locked true
password letmein
soon locked false

horizon-lock
check "locks" locked true
password wrong
sleep 1.2
check "stays locked after a wrong password" locked true
password letmein
check "unlocks with the right one" soon locked false
horizon-lock
sleep 0.5
kill -9 "$shell"
sleep 0.5
start
check "locks again after a crash while locked" soon locked true
sleep 1
password letmein
sleep 0.15
horizon-lock
sleep 1
check "locking during the unlock wins" locked true
password letmein
check "unlocks at the end" soon locked false

jq '."eDP-1".logical = null | ."HDMI-A-1" = {name: "HDMI-A-1", make: "Test", model: "Screen", modes: ."eDP-1".modes, current_mode: 0, logical: {x: 0, y: 0, width: 1920, height: 1080, scale: 1}}' "$STATE" >"$STATE.new" && mv "$STATE.new" "$STATE"
horizon page screens
sleep 1.5
wtype -k Escape
: >"$COMMANDS"
jq 'del(."HDMI-A-1")' "$STATE" >"$STATE.new" && mv "$STATE.new" "$STATE"
check "relights the laptop when the cable is pulled" soon grep -qx 'eDP-1 on' "$COMMANDS"

check "registers each screen once (quickshell#1094)" is "$(grep -cE 'wl_registry.*bind\([0-9]+, "wl_output"' "$WORK/wire.log")" 2
check "logs no script errors" sh -c '! grep -E "TypeError|ReferenceError|SyntaxError|is not a type|Binding loop" "$WORK/shell.log" | sed "s/^/        /" | tee -a "$WORK/results" | grep -q .'
check "never crashes" sh -c '! grep -q "has crashed" "$WORK/shell.log"'
echo "done" >>"$WORK/results"
niri msg action quit --skip-confirmation
