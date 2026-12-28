# secrets

Everything here is gitignored except this file and `secrets.yaml`, which is encrypted with sops.

## Encrypted secrets

`sec` edits `secrets.yaml` with the age key in `~/.config/sops/age/keys.txt`:

```bash
sec ls              # names only
sec set NAME        # prompts, so the value stays out of shell history
sec get NAME
```

## VPN tunnels

Keep the WireGuard file here as a local file and import it into NetworkManager:

```bash
nmcli connection import type wireguard file ~/kiln-nix/secrets/wg0.conf
vpn-toggle
```

NetworkManager then owns the tunnel, so no rebuild is needed. Never `git add -f` a tunnel file: its private key would end up in Git and in the world-readable Nix store.

OpenVPN is not set up: NetworkManager would need `networkmanager-openvpn` in `networking.networkmanager.plugins` first.
