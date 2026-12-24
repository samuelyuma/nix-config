{
  description = "yumx's system configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nixvim.url = "github:nix-community/nixvim";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agent-skills-nix = {
      url = "github:Kyure-A/agent-skills-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Skill sources (consumed by modules/home/agents/skills.nix)
    personal-skills = {
      url = "git+https://github.com/samuelyuma/agent-skills";
      flake = false;
    };
    agent-browser = {
      url = "github:vercel-labs/agent-browser";
      flake = false;
    };
    ego-lite = {
      url = "github:citrolabs/ego-lite";
      flake = false;
    };
    grill = {
      url = "github:mattpocock/skills";
      flake = false;
    };
    anthropic-skills = {
      url = "github:anthropics/skills";
      flake = false;
    };
    tactile-design = {
      url = "github:kosta4a/tactile-design";
      flake = false;
    };
    emil-skills = {
      url = "github:emilkowalski/skills";
      flake = false;
    };
    security-audit-skill = {
      url = "github:cloudflare/security-audit-skill";
      flake = false;
    };
    impeccable = {
      url = "github:pbakaus/impeccable";
      flake = false;
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      sops-nix,
      nixvim,
      agent-skills-nix,
      ...
    }:
    let
      inherit (nixpkgs) lib;

      hosts = import ./flake/hosts.nix;
      nixpkgsConfig = import ./flake/nixpkgs.nix { inherit lib; };
      pkgsFor = nixpkgsConfig.pkgsFor nixpkgs;

      darwinHosts = lib.filterAttrs (_: host: host.class == "darwin") hosts;
      homeHosts = lib.filterAttrs (_: host: host.class == "home") hosts;

      systems = lib.unique (map (host: host.system) (builtins.attrValues hosts));
      # Representative host per system for flake-level per-system outputs
      # (checks, hooks, and the standalone `nxc` package).
      defaultHostFor =
        system:
        lib.findFirst (host: host.system == system) (throw "No host for ${system}") (
          builtins.attrValues hosts
        );

      localChecks = pkgs: host: import ./flake/git-hooks.nix { inherit inputs pkgs host; };

      defaultDarwinHost = hosts.darwin;
      activate = import ./flake/activate.nix {
        inherit inputs self;
        pkgs = pkgsFor defaultDarwinHost.system;
        host = defaultDarwinHost;
      };

      homeModules = [
        nixvim.homeModules.nixvim
        sops-nix.homeManagerModules.sops
        agent-skills-nix.homeManagerModules.default
      ];

      forEachSystem = lib.genAttrs systems;
    in
    {
      formatter = forEachSystem (system: (pkgsFor system).nixfmt-tree);

      overlays.default = nixpkgsConfig.overlay;

      packages = forEachSystem (
        system:
        let
          pkgs = pkgsFor system;
          host = defaultHostFor system;
        in
        {
          nxc = pkgs.callPackage ./pkgs/nxc {
            repo = host.dotfilesDirectory;
            hostName = host.name;
            isLinux = host.profile == "linux";
            homeManager = home-manager.packages.${system}.home-manager;
          };
          inherit (pkgs) opencode;
          shell-bundle = import ./modules/shared/shell/bundle.nix { inherit pkgs; };
        }
        // lib.optionalAttrs (host.profile == "darwin") {
          inherit activate;
          inherit (pkgs) ego-lite leaf rex;
        }
        // lib.optionalAttrs (host.profile == "linux") {
          home-manager = home-manager.packages.${system}.home-manager;
        }
      );

      apps.${defaultDarwinHost.system}.activate = {
        type = "app";
        program = "${activate}/bin/activate";
      };

      checks = forEachSystem (
        system:
        import ./flake/checks.nix {
          inherit self inputs localChecks;
          pkgs = pkgsFor system;
          host = defaultHostFor system;
        }
      );

      devShells = forEachSystem (
        system:
        let
          pkgs = pkgsFor system;
          host = defaultHostFor system;
        in
        {
          default = import ./flake/devshell.nix {
            inherit pkgs;
            localChecks = localChecks pkgs host;
          };
        }
      );

      darwinConfigurations = lib.mapAttrs (
        _: host:
        nix-darwin.lib.darwinSystem {
          inherit (host) system;
          specialArgs = {
            inherit host inputs;
          };
          modules = [
            ./hosts/${host.name}
            home-manager.darwinModules.home-manager
            sops-nix.darwinModules.sops
            {
              home-manager = {
                backupFileExtension = "hm-backup";
                extraSpecialArgs = {
                  inherit host inputs;
                };
                sharedModules = homeModules;
                useGlobalPkgs = true;
                useUserPackages = true;
                users.${host.username} = import ./modules/home;
              };
            }
          ];
        }
      ) darwinHosts;

      homeConfigurations = lib.mapAttrs (
        _: host:
        home-manager.lib.homeManagerConfiguration {
          pkgs = pkgsFor host.system;
          extraSpecialArgs = {
            inherit host inputs;
          };
          modules = homeModules ++ [ ./hosts/${host.name} ];
        }
      ) homeHosts;
    };
}
