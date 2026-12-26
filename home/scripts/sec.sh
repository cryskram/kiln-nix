# Usage: sec [edit] | sec ls | sec get NAME | sec set NAME [VALUE] | sec rm NAME
# VALUE omitted → prompted silently, so it never lands in shell history.
cd "${SEC_REPO:-$HOME/kiln-nix}"
file=secrets/secrets.yaml
key() { jq -rn --arg k "$1" '[$k] | tojson'; }

case "${1:-edit}" in
  edit) sops "$file" ;;
  ls) grep -oE '^[A-Za-z0-9_.-]+:' "$file" | grep -vx 'sops:' | tr -d : ;;
  get) sops decrypt --extract "$(key "$2")" "$file" ;;
  set)
    value="${3:-}"
    if [ $# -lt 3 ]; then
      read -rsp "$2: " value
      echo
    fi
    sops set "$file" "$(key "$2")" "$(jq -n --arg v "$value" '$v')"
    ;;
  rm) sops unset "$file" "$(key "$2")" ;;
  *)
    echo "usage: sec [edit] | ls | get NAME | set NAME [VALUE] | rm NAME" >&2
    exit 1
    ;;
esac
