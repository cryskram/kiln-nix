{ config, lib, ... }:
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      # The agent holds more keys than sshd's six tries, so offer only the right one.
      "*.phoenix.sustvest.in" = {
        User = "vageesh";
        IdentityFile = "~/.ssh/id_rsa_vageesh";
        IdentitiesOnly = true;
      };
    };
  };

  # Copied, not linked: Orca's sandbox sees store files as owned by nobody, and ssh refuses those.
  home.file.".ssh/config".enable = false;
  home.activation.sshConfigCopy = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run rm -f "$HOME/.ssh/config"
    run install -m 600 ${config.home.file.".ssh/config".source} "$HOME/.ssh/config"
  '';
}
