{ config, ... }:

let
  inherit (import ./lib.nix) mkMap raw;
in

{
  programs.nixvim = {
    keymaps = [
      (mkMap [
        "n"
        "v"
      ] "<leader>f" (raw "function() require('conform').format({ async = true }) end") "Format buffer")
    ];

    plugins = {
      which-key.settings.spec = [
        {
          __unkeyed-1 = "gr";
          group = "LSP actions";
          mode = "n";
        }
      ];

      conform-nvim = {
        enable = true;
        autoInstall.enable = true;
        settings = {
          notify_on_error = false;
          default_format_opts.lsp_format = "fallback";
          formatters_by_ft = {
            lua = [ "stylua" ];
            nix = [ "nixfmt" ];
            python = [ "ruff_format" ];
          };
        };
      };

      luasnip.enable = true;

      blink-cmp = {
        enable = true;
        settings = {
          keymap.preset = "default";
          appearance.nerd_font_variant = "mono";
          completion.documentation = {
            auto_show = false;
            auto_show_delay_ms = 500;
          };
          sources.default = [
            "lsp"
            "path"
            "snippets"
          ];
          snippets.preset = "luasnip";
          fuzzy.implementation = "lua";
          signature.enabled = true;
        };
      };

      lspconfig.enable = true;

      treesitter = {
        enable = true;
        highlight.enable = true;
        indent.enable = true;
        grammarPackages = with config.programs.nixvim.plugins.treesitter.package.builtGrammars; [
          bash
          c
          diff
          go
          html
          javascript
          json
          lua
          luadoc
          markdown
          markdown_inline
          nix
          python
          query
          tsx
          typescript
          vim
          vimdoc
        ];
      };

      treesitter-context = {
        enable = true;
        settings.max_lines = 3;
      };

      ts-autotag.enable = true;
    };

    lsp = {
      servers = {
        "*".config.capabilities = raw (builtins.readFile ./lua/lsp-capabilities.lua);

        basedpyright = {
          enable = true;
          config.settings.basedpyright.disableOrganizeImports = true;
        };
        gopls.enable = true;

        lua_ls = {
          enable = true;
          config.settings.Lua = {
            # Also cleared in lsp-on-attach.lua so Conform handles Lua formatting once.
            format.enable = false;
            runtime = {
              version = "LuaJIT";
              path = [
                "lua/?.lua"
                "lua/?/init.lua"
              ];
            };
            workspace = {
              checkThirdParty = false;
              library = raw "vim.api.nvim_get_runtime_file('', true)";
            };
          };
        };

        nixd.enable = true;
        ruff.enable = true;
        ts_ls.enable = true;
      };

      onAttach = builtins.readFile ./lua/lsp-on-attach.lua;
    };
  };
}
