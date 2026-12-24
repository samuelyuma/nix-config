_:
let
  inherit (import ../../shared/agents.nix) paths;
in
{
  xdg.configFile.${paths.opencode.instructions}.source = ./global-agents.md;
  home.file = {
    ${paths.codex.instructions}.source = ./global-agents.md;
    ${paths.antigravity.instructions}.source = ./global-agents.md;
    ${paths.pi.instructions}.source = ./global-agents.md;
  };
}
