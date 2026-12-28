{ config, lib, ... }:
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    # Private hosts live in ~/.ssh/config.local, outside this public repo.
    includes = [ "config.local" ];
  };

  # Copied, not linked: Orca's sandbox sees store files as owned by nobody, and ssh refuses those.
  home.file.".ssh/config".enable = false;
  home.activation.sshConfigCopy = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run rm -f "$HOME/.ssh/config"
    run install -m 600 ${config.home.file.".ssh/config".source} "$HOME/.ssh/config"
  '';
}
