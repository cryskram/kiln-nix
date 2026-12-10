{ pkgs, ... }:
{
  # Lets prebuilt, non-Nix binaries (herdr-app, installed by its own script into ~/.local) find a dynamic linker and their libraries.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      libxcb
      libxkbcommon
      wayland
      vulkan-loader
      libGL
      fontconfig
      freetype
      libgcc.lib
    ];
  };
}
