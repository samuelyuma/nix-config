{
  config,
  host,
  lib,
  ...
}:

let
  herdr = lib.getExe config.programs.herdr.package;
  herdrIntegrations = [
    "codex"
    "antigravity-cli"
    "opencode"
  ];
in
{
  imports = lib.optionals (host.profile == "darwin") [
    ./rex.nix
  ];

  programs.herdr = {
    enable = true;
    desktop.enable = host.profile == "darwin";
  };

  # `herdr integration install` manages the hook/plugin scripts in place and is
  # idempotent. Run it after linkGeneration and sops-nix so the read-only
  # OpenCode cli.json and Linux Codex config.toml already contain the entries
  # Herdr expects.
  home.activation.herdr-integrations = lib.hm.dag.entryAfter [ "linkGeneration" "sops-nix" ] ''
    run mkdir -p \
      "${config.home.homeDirectory}/.codex" \
      "${config.home.homeDirectory}/.gemini/config" \
      "${config.xdg.configHome}/opencode"
    ${lib.concatMapStringsSep "\n" (agent: ''
      XDG_CONFIG_HOME="${config.xdg.configHome}" run "${herdr}" integration install ${agent} >/dev/null || true
    '') herdrIntegrations}
  '';
}
