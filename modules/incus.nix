{ user, ... }:
{
  virtualisation.incus.enable = true;
  # The NixOS Incus module requires the nftables firewall backend.
  networking.nftables.enable = true;
  # Lets containers on the Incus bridge get DHCP/DNS from the host.
  networking.firewall.trustedInterfaces = [ "incusbr0" ];

  users.users.${user}.extraGroups = [ "incus-admin" ];
}
