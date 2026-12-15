{ config, pkgs }:
let
  servers = {
    nixos = {
      command = "${pkgs.mcp-nixos}/bin/mcp-nixos";
      args = [ ];
    };
    sequential-thinking = {
      command = "${pkgs.mcp-server-sequential-thinking}/bin/mcp-server-sequential-thinking";
      args = [ ];
    };
    context7 = {
      url = "https://mcp.context7.com/mcp";
      headers = {
        Authorization = "Bearer ${config.sops.placeholder."context7/token"}";
      };
    };
    stitch = {
      url = "https://stitch.googleapis.com/mcp";
      headers = {
        "X-Goog-Api-Key" = config.sops.placeholder."stitch/api-key";
      };
    };
  };

  codexServers = builtins.mapAttrs (
    _: server:
    if server ? url then
      {
        inherit (server) url;
        http_headers = server.headers or { };
      }
    else
      server
  ) servers;

  antigravityServers = builtins.mapAttrs (
    _: server:
    if server ? url then
      {
        serverUrl = server.url;
        headers = server.headers or { };
      }
    else
      server
  ) servers;

  opencodeServers = builtins.mapAttrs (
    _: server:
    if server ? url then
      {
        type = "remote";
        inherit (server) url;
        headers = server.headers or { };
        disabled = false;
        oauth = false;
      }
    else
      {
        type = "local";
        command = [ server.command ] ++ (server.args or [ ]);
        disabled = false;
      }
  ) servers;

  codexConfig = {
    approval_policy = "never";
    model = "gpt-6.2-sol";
    model_reasoning_effort = "medium";
    sandbox_mode = "danger-full-access";
    service_tier = "default";
    mcp_servers = codexServers;
    agents = {
      enabled = true;
      max_concurrent_threads_per_session = if pkgs.stdenv.hostPlatform.isLinux then 2 else 8;
      default_subagent_model = "gpt-6.1-terra";
      default_subagent_reasoning_effort = "high";
    };
  };

  antigravityConfig = {
    mcpServers = antigravityServers;
  };

  opencodeConfig = {
    "$schema" = "https://opencode.ai/config.json";
    plugins = [ ];
    mcp.servers = opencodeServers;
  };

  # sops-nix templates for the generated MCP configuration files. Callers add
  # owner and other activation-specific fields. Codex writes project and hook
  # trust to its user config, so the macOS caller renders the managed file at
  # the system layer and leaves ~/.codex/config.toml writable.
  mkTemplates =
    {
      xdgConfigHome,
      homeDirectory,
      codexConfigPath,
    }:
    {
      "opencode.jsonc" = {
        path = "${xdgConfigHome}/opencode/opencode.jsonc";
        mode = "0400";
        content = builtins.toJSON opencodeConfig;
      };
      "codex-config.toml" = {
        path = codexConfigPath;
        mode = "0400";
        file = (pkgs.formats.toml { }).generate "codex-config.toml" codexConfig;
      };
      "antigravity-mcp.json" = {
        path = "${homeDirectory}/.gemini/config/mcp_config.json";
        mode = "0400";
        content = builtins.toJSON antigravityConfig;
      };
    };
in
{
  inherit
    antigravityConfig
    codexConfig
    mkTemplates
    opencodeConfig
    ;
}
