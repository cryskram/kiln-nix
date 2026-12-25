{
  description = "Reproducible NixOS desktop built around Umbriel and Noctalia";

  nixConfig = {
    extra-substituters = [
      "https://pi.cachix.org"
      "https://nix-community.cachix.org"
    ];
    extra-trusted-public-keys = [
      "pi.cachix.org-1:lGeoGJaZ5ZDabuRzkcD5EBTNnDM4HJ1vqeOxlWk1Flk="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pi.url = "github:lukasl-dev/pi.nix";

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Only its NixOS module is used: nixpkgs' version needs options 26.05 lacks.
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter/v1.7.3";
      flake = false;
    };

    # CLI behind the bar's AI usage widget.
    ai-usagebar = {
      url = "github:akitaonrails/ai-usagebar/v1.62.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      system = "x86_64-linux";
      user = "vageesh";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      packages.${system} = import ./pi/packages.nix { inherit pkgs; };

      formatter.${system} = pkgs.treefmt.withConfig {
        runtimeInputs = with pkgs; [
          nixfmt
          biome
          shfmt
        ];
        settings = {
          on-unmatched = "debug";
          excludes = [
            "flake.lock"
            "patches/*"
            "home/fish/completions/*"
          ];
          formatter = {
            nixfmt = {
              command = "nixfmt";
              includes = [ "*.nix" ];
            };
            biome = {
              command = "biome";
              options = [
                "format"
                "--write"
              ];
              includes = [
                "pi/extensions/*.ts"
                "pi/extensions/**/*.ts"
              ];
            };
            shfmt = {
              command = "shfmt";
              options = [
                "--write"
                "--indent=2"
                "--case-indent"
              ];
              includes = [ "*.sh" ];
            };
          };
        };
      };

      # Both config files run their program's own validator while building.
      checks.${system}.desktop-config =
        let
          files = self.nixosConfigurations.nixos.config.home-manager.users.${user}.xdg.configFile;
        in
        pkgs.linkFarm "desktop-config" {
          umbriel = files."umbriel/config.toml".source;
          noctalia = files."noctalia/config.toml".source;
        };

      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs user; };
        modules = [
          ./configuration.nix
          ./modules
          inputs.pi.nixosModules.default
          inputs.home-manager.nixosModules.home-manager
        ];
      };
    };
}
