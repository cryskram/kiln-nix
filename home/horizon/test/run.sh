# Usage: horizon-test [--pictures DIR]. Exits with 1 if a check fails.
pictures=""
if [ "${1:-}" = --pictures ]; then
  pictures=$(realpath -m "${2:?--pictures needs a folder}")
  mkdir -p "$pictures"
fi

work=$(mktemp -d)
cleanup() {
  # shellcheck disable=SC2046
  kill $(jobs -p) 2>/dev/null || true
  wait 2>/dev/null || true
  rm -rf "$work"
}
trap cleanup EXIT

home=$work/home
mkdir -p "$home"/{.config,.local/state/horizon,.claude/sessions,Pictures} "$work"/{run,pam,fakes}
chmod 700 "$work/run"
cp -rL --no-preserve=mode "$FILES"/.config/{niri,quickshell,ghostty} "$home/.config/"
ln -s "$FILES/Pictures/Wallpapers" "$home/Pictures/Wallpapers"
sed -i "s#\"/home/[^/\"]*/Pictures#\"$home/Pictures#" "$home/.config/quickshell/horizon/Theme.qml"
printf '\nspawn-at-startup "bash" "%s"\n' "$INSIDE" >>"$home/.config/niri/config.kdl"

# The lock screen asks a stand-in that only knows the password "letmein".
printf 'auth required %s/pam_exec.so quiet expose_authtok %s\naccount required %s/pam_permit.so\n' "$PAM" "$work/fakes/password-check" "$PAM" >"$work/pam/horizon"
sed -i "s#config: \"horizon\"#config: \"horizon\"; configDirectory: \"$work/pam\"#" "$home/.config/quickshell/horizon/Lock.qml"
grep -q configDirectory "$home/.config/quickshell/horizon/Lock.qml"

for fake in "$FAKES"/*; do
  {
    echo "#!$BASH"
    cat "$fake"
  } >"$work/fakes/$(basename "$fake")"
done
chmod +x "$work"/fakes/*
: >"$work/results"

sealed=(env -i WORK="$work" PICTURES="$pictures" HOME="$home" XDG_RUNTIME_DIR="$work/run"
  PATH="$work/fakes:$PATH:$PROFILE/bin" REAL_NIRI="$(command -v niri)" LANG=en_US.UTF-8
  XDG_DATA_DIRS="$PROFILE/share:/run/current-system/sw/share" QS_ICON_THEME="${QS_ICON_THEME:-Tela-circle-purple-dark}"
  DBUS_SYSTEM_BUS_ADDRESS="unix:path=$work/no-system-bus")

"${sealed[@]}" weston --backend=headless --renderer=gl --width=1920 --height=1080 --shell=kiosk --socket=host --idle-time=0 >"$work/weston.log" 2>&1 &
for _ in $(seq 50); do
  [ -S "$work/run/host" ] && break
  sleep 0.1
done
"${sealed[@]}" WAYLAND_DISPLAY=host timeout 170 dbus-run-session --config-file="$BUS" -- niri >"$work/niri.log" 2>&1 &
session=$!

echo "Testing Horizon in a hidden session, about a minute"
tail -n +1 -f --pid="$session" "$work/results" | sed -u '/^done$/q' || true

passed=$(grep -c '^ok' "$work/results" || true)
failed=$(grep -c '^FAILED' "$work/results" || true)
if ! grep -q '^done$' "$work/results"; then
  echo "FAILED  the session ended early"
  failed=$((failed + 1))
  tail -n 15 "$work/niri.log" "$work/shell.log" 2>/dev/null || true
fi
echo "$passed passed, $failed failed"
[ -z "$pictures" ] || echo "Pictures are in $pictures"
[ "$failed" -eq 0 ]
