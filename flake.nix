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
    # Package source (consumed by pkgs/).
    rtk = {
      url = "github:rtk-ai/rtk/v0.48.0";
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
      inherit (hosts)
        darwin
        linux
        ;

      systems = [
        darwin.system
        linux.system
      ];

      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [ "rex" ];
        };
      hostFor = system: if system == darwin.system then darwin else linux;

      localChecks = pkgs: host: import ./flake/git-hooks.nix { inherit inputs pkgs host; };

      activate = import ./flake/activate.nix {
        inherit inputs;
        pkgs = pkgsFor darwin.system;
        host = darwin;
        inherit self;
      };

      mkPackages = host: pkgs: {
        nxc = pkgs.callPackage ./pkgs/nxc {
          repo = "${host.homeDirectory}/nix-config";
          hostName = host.name;
          isLinux = host.profile == "linux";
          homeManager = inputs.home-manager.packages.${host.system}.home-manager;
        };
        opencode = pkgs.callPackage ./pkgs/opencode { };
        rtk = pkgs.callPackage ./pkgs/rtk.nix { src = inputs.rtk; };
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

      packages = forEachSystem (
        system:
        let
          pkgs = pkgsFor system;
          host = hostFor system;
        in
        mkPackages host pkgs
        // lib.optionalAttrs (host.profile == "darwin") {
          inherit activate;
          anyscp = pkgs.callPackage ./pkgs/anyscp { };
          dbdelve = pkgs.callPackage ./pkgs/dbdelve { };
          docker-credential-osxkeychain = pkgs.callPackage ./pkgs/docker-credential-osxkeychain.nix { };
          ego-lite = pkgs.callPackage ./pkgs/ego-lite { };
          kiri = pkgs.callPackage ./pkgs/kiri { };
          leaf = pkgs.callPackage ./pkgs/leaf { };
          monocode = pkgs.callPackage ./pkgs/monocode { };
          rex = pkgs.callPackage ./pkgs/rex { };
          synara = pkgs.callPackage ./pkgs/synara { };
        }
        // lib.optionalAttrs (host.profile == "linux") {
          home-manager = inputs.home-manager.packages.${system}.home-manager;
        }
      );

      apps.${darwin.system}.activate = {
        type = "app";
        program = "${activate}/bin/activate";
      };

      checks = forEachSystem (
        system:
        let
          pkgs = pkgsFor system;
          host = hostFor system;
        in
        if host.profile == "darwin" then
          {
            darwin = self.darwinConfigurations.darwin.system;
            hooks = localChecks pkgs host;
            sops-activation-order =
              let
                dag = import (home-manager.outPath + "/modules/lib/dag.nix") { inherit (pkgs) lib; };
                activation =
                  self.darwinConfigurations.darwin.config.home-manager.users.${darwin.username}.home.activation;
                order = map (entry: entry.name) (dag.topoSort activation).result;
                index = name: pkgs.lib.lists.findFirstIndex (entry: entry == name) null order;
              in
              assert index "setupLaunchAgents" < index "sops-nix";
              pkgs.runCommand "sops-activation-order" { } "touch $out";
          }
        else
          {
            home-manager = self.homeConfigurations.linux.activationPackage;
          }
      );

      devShells = forEachSystem (system: {
        default = import ./flake/devshell.nix {
          pkgs = pkgsFor system;
          localChecks = localChecks (pkgsFor system) (hostFor system);
        };
      });

      darwinConfigurations.darwin = nix-darwin.lib.darwinSystem {
        inherit (darwin) system;
        specialArgs = {
          host = darwin;
          inherit inputs;
        };
        modules = [
          ./hosts/darwin
          home-manager.darwinModules.home-manager
          sops-nix.darwinModules.sops
          {
            home-manager = {
              backupFileExtension = "hm-backup";
              extraSpecialArgs = {
                host = darwin;
                inherit inputs;
              };
              sharedModules = homeModules;
              useGlobalPkgs = true;
              useUserPackages = true;
              users.${darwin.username} = import ./modules/home;
            };
          }
        ];
      };

      homeConfigurations.linux = home-manager.lib.homeManagerConfiguration {
        pkgs = pkgsFor linux.system;
        extraSpecialArgs = {
          host = linux;
          inherit inputs;
        };
        modules = homeModules ++ [ ./hosts/linux ];
      };
    };
}
