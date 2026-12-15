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
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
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
    mcp-servers-nix = {
      url = "github:natsukium/mcp-servers-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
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
      linuxSystem = "x86_64-linux";
      linuxPkgs = nixpkgs.legacyPackages.${linuxSystem};

      mkDevShell =
        system: pkgs:
        import ./nix/devshell.nix {
          inherit inputs pkgs system;
          formatter = import ./nix/formatter.nix {
            inherit inputs pkgs;
          };
        };

      mkHomeConfiguration =
        modules:
        home-manager.lib.homeManagerConfiguration {
          pkgs = linuxPkgs;
          extraSpecialArgs = { inherit inputs self; };
          inherit modules;
        };

      homeConfigurations = {
        "sotiak@e14-wsl" = mkHomeConfiguration [ ./nix/hosts/e14-wsl.nix ];
        "sotiak@g11-wsl" = mkHomeConfiguration [ ./nix/hosts/g11-wsl.nix ];
      };
    in
    {
      inherit homeConfigurations;

      # nix-diff-action only accepts attribute paths made of plain identifiers,
      # and the profile names contain "@". Expose the activation packages under
      # plain names so the flake.lock update PR can diff what they install.
      packages.${linuxSystem} = {
        dsh = linuxPkgs.callPackage ./nix/packages/dsh {
          src = inputs.dsh-src;
          revision = inputs.dsh-src.rev;
        };
        # agent-skills reads these package outputs during evaluation, which
        # `nix flake check --no-build` cannot build by itself.
        agent-browser = inputs.llm-agents.packages.${linuxSystem}.agent-browser;
        chrome-devtools-mcp = inputs.mcp-servers-nix.packages.${linuxSystem}.chrome-devtools-mcp;
        activation-e14-wsl = homeConfigurations."sotiak@e14-wsl".activationPackage;
        activation-g11-wsl = homeConfigurations."sotiak@g11-wsl".activationPackage;
      };

      devShells.${linuxSystem}.default = mkDevShell linuxSystem linuxPkgs;

      formatter.${linuxSystem} = import ./nix/formatter.nix {
        inherit inputs;
        pkgs = linuxPkgs;
      };
    };
}
