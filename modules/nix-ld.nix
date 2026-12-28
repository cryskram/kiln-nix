{
  # Prebuilt binaries such as Claude Code's own installer need a dynamic linker.
  programs.nix-ld.enable = true;
}
