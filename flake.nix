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
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    treefmt = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents.url = "github:numtide/llm-agents.nix";
    dsh-src = {
      url = "github:shiguredo/deepseek-harness/shiguredo";
      flake = false;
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
      home-manager,
      ...
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];

      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system nixpkgs.legacyPackages.${system});

      treefmtEval = pkgs: inputs.treefmt.lib.evalModule pkgs ./nix/treefmt.nix;

      mkDevShell =
        system: pkgs:
        import ./nix/devshell.nix {
          inherit inputs pkgs system;
          formatter = (treefmtEval pkgs).config.build.wrapper;
        };

      mkHomeConfiguration =
        system: modules:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          extraSpecialArgs = { inherit inputs self; };
          inherit modules;
        };

      homeConfigurations = {
        "sotiak@e14-wsl" = mkHomeConfiguration "x86_64-linux" [ ./nix/hosts/e14-wsl.nix ];
        "sotiak@g11-wsl" = mkHomeConfiguration "x86_64-linux" [ ./nix/hosts/g11-wsl.nix ];
      };
    in
    {
      inherit homeConfigurations;

      packages = forAllSystems (
        system: pkgs:
        nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
          dsh = pkgs.callPackage ./nix/packages/dsh {
            src = inputs.dsh-src;
            revision = inputs.dsh-src.rev;
          };
        }
      );

      devShells = forAllSystems (
        system: pkgs: {
          default = mkDevShell system pkgs;
        }
      );

      formatter = forAllSystems (_: pkgs: (treefmtEval pkgs).config.build.wrapper);

      checks = forAllSystems (
        _: pkgs: {
          treefmt = (treefmtEval pkgs).config.build.check self;
        }
      );
    };
}
