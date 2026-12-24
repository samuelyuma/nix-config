{
  paths = {
    opencode = {
      configDir = ".config/opencode";
      instructions = "opencode/AGENTS.md";
      mcp = "opencode/opencode.jsonc";
    };
    codex = {
      configDir = ".codex";
      instructions = ".codex/AGENTS.md";
      mcp = ".codex/config.toml";
    };
    antigravity = {
      configDir = ".gemini/config";
      instructions = ".gemini/config/AGENTS.md";
      skills = ".gemini/config/skills";
      mcp = ".gemini/config/mcp_config.json";
    };
    pi = {
      configDir = ".pi/agent";
      instructions = ".pi/agent/AGENTS.md";
      mcp = ".pi/agent/mcp.json";
    };
  };

  secrets = {
    "context7/token" = { };
    "stitch/api-key" = { };
  };

  mkMcp =
    {
      config,
      pkgs,
      maxAgentThreads,
    }:
    let
      agentPaths = (import ./agents.nix).paths;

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

      mapServers =
        { remote, local }:
        builtins.mapAttrs (_: server: if server ? url then remote server else local server) servers;

      codexServers = mapServers {
        remote = server: {
          inherit (server) url;
          http_headers = server.headers or { };
        };
        local = server: server;
      };

      antigravityServers = mapServers {
        remote = server: {
          serverUrl = server.url;
          headers = server.headers or { };
        };
        local = server: server;
      };

      opencodeServers = mapServers {
        remote = server: {
          type = "remote";
          inherit (server) url;
          headers = server.headers or { };
          disabled = false;
          oauth = false;
        };
        local = server: {
          type = "local";
          command = [ server.command ] ++ (server.args or [ ]);
          disabled = false;
        };
      };

      piServers = mapServers {
        remote = server: {
          inherit (server) url;
          headers = server.headers or { };
        };
        local = server: {
          inherit (server) command;
          args = server.args or [ ];
        };
      };

      codexConfig = {
        approval_policy = "never";
        model = "gpt-6.2-sol";
        model_reasoning_effort = "medium";
        sandbox_mode = "danger-full-access";
        service_tier = "default";
        mcp_servers = codexServers;
        agents = {
          enabled = true;
          max_concurrent_threads_per_session = maxAgentThreads;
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

      piConfig = {
        "$schema" = "https://pi.dev/schemas/mcp.schema.json";
        mcpServers = piServers;
      };
    in
    {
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
            path = "${xdgConfigHome}/${agentPaths.opencode.mcp}";
            mode = "0400";
            content = builtins.toJSON opencodeConfig;
          };
          "codex-config.toml" = {
            path = codexConfigPath;
            mode = "0400";
            file = (pkgs.formats.toml { }).generate "codex-config.toml" codexConfig;
          };
          "antigravity-mcp.json" = {
            path = "${homeDirectory}/${agentPaths.antigravity.mcp}";
            mode = "0400";
            content = builtins.toJSON antigravityConfig;
          };
          "pi-mcp.json" = {
            path = "${homeDirectory}/${agentPaths.pi.mcp}";
            mode = "0400";
            content = builtins.toJSON piConfig;
          };
        };
    };
}
