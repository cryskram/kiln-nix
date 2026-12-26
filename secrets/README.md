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

`modules/vpn.nix` cannot see these files when building from a Git checkout, so placing one here and rebuilding does nothing. Never `git add -f` one to work around that: the key would end up in Git and in the world-readable Nix store. See `ARCHITECTURE.md` § Known caveats.

OpenVPN is not set up: NetworkManager would need `networkmanager-openvpn` in `networking.networkmanager.plugins` first.
