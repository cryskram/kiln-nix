{ inputs, ... }:
{
  imports = [
    inputs.spicetify-nix.homeManagerModules.default
    inputs.nix-index-database.homeModules.nix-index
    inputs.rex.homeManagerModules.default
    ./desktop.nix
    ./theme.nix
    ./shell.nix
    ./files.nix
    ./scripts.nix
    ./git.nix
    ./ssh.nix
    ./development.nix
    ./claude-code.nix
    ./vault.nix
    ./applications.nix
    ./spicetify.nix
    ./neovim.nix
    ./zed.nix
    ./herdr-core.nix
    ./herdr-app.nix
  ];

  home.stateVersion = "26.05";

  xdg.configFile."nixpkgs/config.nix".text = "{ allowUnfree = true; }";
}
