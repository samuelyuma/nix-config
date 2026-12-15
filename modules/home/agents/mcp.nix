{
  config,
  pkgs,
  ...
}:
let
  mcp = import ../../shared/mcp-servers.nix { inherit config pkgs; };
in
{
  sops = {
    secrets."context7/token" = { };
    secrets."stitch/api-key" = { };

    templates = mcp.mkTemplates {
      xdgConfigHome = config.xdg.configHome;
      homeDirectory = config.home.homeDirectory;
      codexConfigPath = "${config.home.homeDirectory}/.codex/config.toml";
    };
  };
}
