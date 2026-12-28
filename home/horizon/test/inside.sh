# Runs inside the hidden niri; every check prints one line.
check() {
  local what=$1
  shift
  if "$@"; then echo "ok      $what"; else echo "FAILED  $what"; fi >>"$WORK/results"
}
ended() { ! kill -0 "$1" 2>/dev/null; }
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
echo one | timeout 8 horizon-menu First >/dev/null &
first=$!
sleep 1
echo two | timeout 8 horizon-menu Second >/dev/null &
second=$!
check "a second menu releases the first" soon ended "$first"
wtype -k Escape
check "Escape releases a menu" soon ended "$second"

notify-send -a Slack "Hello" "one"
check "shows a notification" soon layer horizon-toast
picture notification
python3 -u -m http.server 0 --bind 127.0.0.1 --directory "$WORK/run" >"$WORK/web.log" 2>&1 &
web=$!
soon grep -q "Serving HTTP" "$WORK/web.log"
port=$(sed -n 's/.* port \([0-9]*\) .*/\1/p' "$WORK/web.log")
src="src=\"http://127.0.0.1:$port"
notify-send -a Tracker1 "Pixel" "seen <img $src/pixel-plain.png\"> now"
notify-send -a Tracker2 "Pixel" "seen <im<img>g $src/pixel-nested.png\"> now"
notify-send -a Tracker3 "Pixel" "seen < img $src/pixel-space.png\"> now"
sleep 1.5
grep -o 'pixel-[a-z]*' "$WORK/web.log" | sort -u | sed 's/^/        fetched /' >>"$WORK/results"
check "a notification cannot load a picture from the web" sh -c '! grep -q pixel "$1"' sh "$WORK/web.log"
kill "$web"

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
