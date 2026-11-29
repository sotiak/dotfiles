{
  description = "Home Manager configurations";

  nixConfig = {
    extra-substituters = [
      "https://cache.nixos.org"
      "https://nix-community.cachix.org"
      "https://cache.numtide.com"
      "https://sotiak.cachix.org"
    ];
    extra-trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "sotiak.cachix.org-1:J7pEDpw1lZj5xF0P0MtvYKPYp47hrViSpydBa5uvWR4="
    ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    # Nixpkgs 26.11 dropped x86_64-darwin; keep the Intel Mac on its final supported release.
    nixpkgs-darwin.url = "github:nixos/nixpkgs/nixpkgs-26.05-darwin";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager-darwin = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs-darwin";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-wsl.url = "github:nix-community/NixOS-WSL/main";
    paseo.url = "github:getpaseo/paseo/v0.18.0";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    treefmt = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents.url = "github:numtide/llm-agents.nix";
    pi = {
      # Official flake: https://pi.dev/docs/latest/quickstart
      url = "github:earendil-works/pi/v1.5.1";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        "nixpkgs-darwin-x64".follows = "nixpkgs-darwin";
      };
    };

    # Skills for AI agents
    agent-skills = {
      url = "github:Kyure-A/agent-skills-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    natural-japanese = {
      url = "github:coji/natural-japanese";
      flake = false;
    };
    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
    };
    security-audit-skill = {
      url = "github:cloudflare/security-audit-skill";
      flake = false;
    };
    modern-web-guidance = {
      url = "github:GoogleChrome/modern-web-guidance";
      flake = false;
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      nixpkgs-darwin,
      home-manager,
      home-manager-darwin,
      ...
    }:
    let
      linuxSystem = "x86_64-linux";
      darwinSystem = "x86_64-darwin";
      linuxPkgs = nixpkgs.legacyPackages.${linuxSystem};
      darwinPkgs = nixpkgs-darwin.legacyPackages.${darwinSystem};

      mkDevShell =
        system: pkgs:
        import ./nix/devshell.nix {
          inherit inputs pkgs system;
          formatter = import ./nix/formatter.nix {
            inherit inputs pkgs;
          };
        };
    in
    {
      nixosConfigurations."e14-wsl" = nixpkgs.lib.nixosSystem {
        system = linuxSystem;
        specialArgs = { inherit inputs self; };
        modules = [ ./nix/hosts/e14-wsl/configuration.nix ];
      };

      homeConfigurations."sotiak@e14-wsl" = home-manager.lib.homeManagerConfiguration {
        pkgs = linuxPkgs;
        extraSpecialArgs = { inherit inputs self; };
        modules = [ ./nix/hosts/e14-wsl/home-configuration.nix ];
      };

      homeConfigurations."sk@mbp-a2159" = home-manager-darwin.lib.homeManagerConfiguration {
        pkgs = darwinPkgs;
        extraSpecialArgs = { inherit inputs self; };
        modules = [ ./nix/hosts/mbp-a2159/home-configuration.nix ];
      };

      devShells.${linuxSystem}.default = mkDevShell linuxSystem linuxPkgs;
      devShells.${darwinSystem}.default = mkDevShell darwinSystem darwinPkgs;

      formatter.${linuxSystem} = import ./nix/formatter.nix {
        inherit inputs;
        pkgs = linuxPkgs;
      };
      formatter.${darwinSystem} = import ./nix/formatter.nix {
        inherit inputs;
        pkgs = darwinPkgs;
      };
    };
}
