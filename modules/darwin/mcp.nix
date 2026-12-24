{
  config,
  host,
  lib,
  pkgs,
  ...
}:
let
  homeConfig = config.home-manager.users.${host.username};
  agents = import ../shared/agents.nix;
  mcp = agents.mkMcp {
    inherit config pkgs;
    inherit (host) maxAgentThreads;
  };
in
{
  sops = {
    inherit (homeConfig.sops) defaultSopsFile;
    inherit (agents) secrets;
    age = {
      keyFile = homeConfig.sops.age.keyFile;
      sshKeyPaths = [ ];
    };
    gnupg.sshKeyPaths = [ ];
    templates = lib.mapAttrs (_: template: template // { owner = host.username; }) (
      mcp.mkTemplates {
        xdgConfigHome = homeConfig.xdg.configHome;
        inherit (host) homeDirectory;
        codexConfigPath = "/etc/codex/config.toml";
      }
    );
  };
}
