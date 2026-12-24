{
  config,
  host,
  pkgs,
  ...
}:
let
  agents = import ../../shared/agents.nix;
  mcp = agents.mkMcp {
    inherit config pkgs;
    inherit (host) maxAgentThreads;
  };
in
{
  sops = {
    inherit (agents) secrets;

    templates = mcp.mkTemplates {
      xdgConfigHome = config.xdg.configHome;
      homeDirectory = config.home.homeDirectory;
      codexConfigPath = "${config.home.homeDirectory}/${agents.paths.codex.mcp}";
    };
  };
}
