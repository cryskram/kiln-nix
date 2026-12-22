{
  inputs,
  pkgs,
  user,
  ...
}:
{
  imports = [ inputs.sops-nix.nixosModules.sops ];

  environment.systemPackages = with pkgs; [
    sops
    age
    ssh-to-age
  ];

  sops = {
    defaultSopsFile = ../secrets/secrets.yaml;
    age.keyFile = "/home/${user}/.config/sops/age/keys.txt";
    secrets.example.owner = user;
  };
}
