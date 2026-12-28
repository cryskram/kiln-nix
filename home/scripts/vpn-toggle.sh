# Usage: vpn-toggle [wg0|proton|proton-gui|tailscale] — no argument opens a chooser.
choose() {
  local options=()
  has_nm_connection wg0 && options+=("wg0 (company)")
  has_nm_connection proton && options+=("proton (Proton VPN)")
  command -v protonvpn-app >/dev/null && options+=("proton-gui (Proton VPN app)")
  command -v tailscale >/dev/null && options+=("tailscale (mesh VPN)")
  printf '%s\n' "${options[@]}" | horizon-menu "VPN" 2>/dev/null | cut -d' ' -f1
}

toggle_tailscale() {
  case "$(tailscale_state)" in
    Running)
      tailscale down 2>/dev/null || true
      notify "Tailscale disconnected"
      ;;
    Stopped)
      if tailscale up 2>/dev/null; then notify "Tailscale connected"; else notify "Tailscale failed — check: tailscale status"; fi
      ;;
    *) notify "Tailscale not logged in — run: sudo tailscale up" ;;
  esac
}

launch_proton_gui() {
  if pgrep -f protonvpn-app-wrapped >/dev/null; then
    notify "Proton VPN GUI already running"
  else
    protonvpn-app >/dev/null 2>&1 &
    disown
    notify "Proton VPN GUI launched"
  fi
}

toggle_tunnel() {
  if ! has_nm_connection "$1"; then
    notify "$1 is not set up — see secrets/README.md"
  elif tunnel_state "$1"; then
    if nmcli connection down "$1"; then notify "$1 disconnected"; else notify "$1 did not disconnect — check nmcli"; fi
  elif nmcli connection up "$1"; then
    notify "$1 connected"
  else
    notify "$1 failed — check nmcli"
  fi
}

target="${1:-$(choose)}"
case "$target" in
  "") exit 0 ;;
  tailscale) toggle_tailscale ;;
  proton-gui) launch_proton_gui ;;
  proton) toggle_tunnel proton ;;
  wg0) toggle_tunnel wg0 ;;
  *)
    echo "usage: vpn-toggle [wg0|proton|proton-gui|tailscale]" >&2
    exit 1
    ;;
esac
