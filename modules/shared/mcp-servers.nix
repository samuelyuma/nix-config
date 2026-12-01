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
  };

  codexServers = builtins.mapAttrs (
    _: server:
    if server ? url then
      {
        inherit (server) url;
        http_headers = server.headers or { };
      }
    else
      removeAttrs server [ "codex" ] // (server.codex or { })
  ) servers;

  antigravityServers = builtins.mapAttrs (
    _: server:
    if server ? url then
      {
        serverUrl = server.url;
        headers = server.headers or { };
      }
    else
      removeAttrs server [ "codex" ]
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
      // pkgs.lib.optionalAttrs (server ? env) { environment = server.env; }
  ) servers;
in
{
  inherit servers;

  codexConfig = {
    approval_policy = "never";
    model = "gpt-6.2-sol";
    model_reasoning_effort = "medium";
    sandbox_mode = "danger-full-access";
    service_tier = "default";
    mcp_servers = codexServers;
    agents = {
      enabled = true;
      max_concurrent_threads_per_session = if pkgs.stdenv.isLinux then 2 else 8;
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
}
