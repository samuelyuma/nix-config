{
  config,
  host,
  lib,
  pkgs,
  ...
}:
let
  homeConfig = config.home-manager.users.${host.username};
  mcp = import ../shared/mcp-servers.nix { inherit config pkgs; };
in
{
  sops = {
    inherit (homeConfig.sops) defaultSopsFile;
    age = {
      keyFile = homeConfig.sops.age.keyFile;
      sshKeyPaths = [ ];
    };
    gnupg.sshKeyPaths = [ ];
    secrets."context7/token" = { };
    secrets."stitch/api-key" = { };
    templates = lib.mapAttrs (_: template: template // { owner = host.username; }) (
      mcp.mkTemplates {
        xdgConfigHome = homeConfig.xdg.configHome;
        inherit (host) homeDirectory;
        codexConfigPath = "/etc/codex/config.toml";
      }
    );
  };
}
