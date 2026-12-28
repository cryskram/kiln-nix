{
  description = "Reproducible NixOS desktop built around niri and Horizon";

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
      packages.${system} = import ./pi/packages.nix { inherit pkgs; } // {
        horizon-test =
          let
            nixos = self.nixosConfigurations.nixos;
            home = nixos.config.home-manager.users.${user};
          in
          import ./home/horizon/test {
            inherit (nixos) pkgs;
            files = home.home-files;
            profile = home.home.path;
          };
      };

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

      checks.${system} = {
        # niri validates its config while building.
        desktop-config =
          self.nixosConfigurations.nixos.config.home-manager.users.${user}.xdg.configFile."niri/config.kdl".source;

        pi-extensions =
          let
            pi = "${self.nixosConfigurations.nixos.pkgs.pi-coding-agent}/lib/node_modules/pi-monorepo";
          in
          pkgs.runCommand "pi-extensions-test"
            {
              nativeBuildInputs = [ pkgs.nodejs ];
              PI_GUARD = self.packages.${system}.pi-guard;
              GUARD_RULES = pkgs.writeText "guard.json" (builtins.toJSON (import ./modules/pi/guard.nix));
            }
            ''
              cp -r ${./pi/extensions} extensions
              mkdir -p node_modules/@earendil-works/pi-ai
              ln -s ${pi} node_modules/@earendil-works/pi-coding-agent
              echo 'export * from "${pi}/dist/core/extensions/pi-ai-extension-view.js";' \
                >node_modules/@earendil-works/pi-ai/index.mjs
              echo '{ "exports": "./index.mjs" }' >node_modules/@earendil-works/pi-ai/package.json
              node --test extensions/tests/*.test.ts
              touch $out
            '';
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
