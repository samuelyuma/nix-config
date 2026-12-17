{ host, lib, ... }:

let
  inherit (import ./lib.nix) mkMap raw;
  palette = import ./palette.nix;
in

{
  imports = lib.optionals (!host.minimal) [
    ./languages.nix
    ./testing.nix
  ];

  programs.nixvim = {
    enable = true;
    defaultEditor = true;
    impureRtp = false;
    luaLoader.enable = true;
    wrapRc = true;

    globals = {
      mapleader = " ";
      maplocalleader = " ";
      have_nerd_font = true;
    };

    clipboard.register = "unnamedplus";

    colorscheme = "default";

    filetype.extension.gotmpl = "gotmpl";

    highlightOverride = {
      Comment = {
        fg = palette.muted;
        italic = true;
      };
      Constant.fg = palette.yellow;
      String.fg = palette.green;
      Character.fg = palette.green;
      Number.fg = palette.blue;
      Boolean.fg = palette.yellow;
      Float.fg = palette.blue;
      Identifier.fg = palette.foreground;
      Function.fg = palette.blue;
      Statement.fg = palette.pink;
      Operator.fg = palette.pink;
      Type.fg = palette.cyan;
      Special.fg = palette.cyan;
      Underlined = {
        fg = palette.cyan;
        underline = true;
      };
      Error = {
        fg = palette.red;
        bold = true;
      };
      Todo = {
        fg = palette.background;
        bg = palette.yellow;
        bold = true;
      };

      "@variable".fg = palette.foreground;
      "@variable.nix".fg = palette.blue;
      "@variable.builtin".fg = palette.red;
      "@variable.parameter".fg = palette.foreground;
      "@variable.member".fg = palette.cyan;
      "@constant".fg = palette.yellow;
      "@constant.builtin".fg = palette.yellow;
      "@module".fg = palette.cyan;
      "@string".fg = palette.green;
      "@string.escape".fg = palette.yellow;
      "@boolean".fg = palette.yellow;
      "@number".fg = palette.blue;
      "@number.float".fg = palette.blue;
      "@function".fg = palette.blue;
      "@function.builtin".fg = palette.cyan;
      "@function.call".fg = palette.blue;
      "@constructor".fg = palette.cyan;
      "@keyword".fg = palette.pink;
      "@keyword.function".fg = palette.pink;
      "@keyword.operator".fg = palette.pink;
      "@operator".fg = palette.pink;
      "@type".fg = palette.cyan;
      "@type.builtin".fg = palette.cyan;
      "@property".fg = palette.cyan;
      "@attribute".fg = palette.yellow;
      "@tag".fg = palette.blue;
      "@tag.attribute".fg = palette.yellow;
      "@markup.link" = {
        fg = palette.cyan;
        underline = true;
      };
    };

    opts = {
      background = "dark";
      number = true;
      mouse = "a";
      showmode = false;
      breakindent = true;
      undofile = true;
      ignorecase = true;
      smartcase = true;
      signcolumn = "yes";
      updatetime = 250;
      timeoutlen = 300;
      splitright = true;
      splitbelow = true;
      list = true;
      listchars = {
        tab = "» ";
        trail = "·";
        nbsp = "␣";
      };
      inccommand = "split";
      cursorline = true;
      scrolloff = 10;
      confirm = true;
    };

    diagnostic.settings = {
      update_in_insert = false;
      severity_sort = true;
      float = {
        border = "rounded";
        source = "if_many";
      };
      underline.severity.min = raw "vim.diagnostic.severity.WARN";
      virtual_text = true;
      virtual_lines = false;
      jump.on_jump = raw (builtins.readFile ./lua/diagnostic-jump.lua);
    };

    autoGroups.kickstart-highlight-yank.clear = true;

    autoCmd = [
      {
        event = "TextYankPost";
        group = "kickstart-highlight-yank";
        desc = "Highlight when yanking text";
        callback = raw "function() vim.hl.on_yank() end";
      }
    ];

    keymaps = [
      (mkMap "n" "<Esc>" "<cmd>nohlsearch<CR>" null)
      (mkMap "n" "<leader>q" (raw "vim.diagnostic.setloclist") "Open diagnostic quickfix list")
      (mkMap "t" "<Esc><Esc>" "<C-\\><C-n>" "Exit terminal mode")
      (mkMap "n" "<C-h>" "<C-w><C-h>" "Move focus to the left window")
      (mkMap "n" "<C-l>" "<C-w><C-l>" "Move focus to the right window")
      (mkMap "n" "<C-j>" "<C-w><C-j>" "Move focus to the lower window")
      (mkMap "n" "<C-k>" "<C-w><C-k>" "Move focus to the upper window")
      (mkMap "n" "-" "<cmd>Oil<CR>" "Open parent directory")
      (mkMap "n" "<leader>sh" (raw "require('telescope.builtin').help_tags") "Search help")
      (mkMap "n" "<leader>sk" (raw "require('telescope.builtin').keymaps") "Search keymaps")
      (mkMap "n" "<leader>sf" (raw "require('telescope.builtin').find_files") "Search files")
      (mkMap "n" "<leader>ss" (raw "require('telescope.builtin').builtin") "Search Telescope pickers")
      (mkMap [
        "n"
        "v"
      ] "<leader>sw" (raw "require('telescope.builtin').grep_string") "Search current word")
      (mkMap "n" "<leader>sg" (raw "require('telescope.builtin').live_grep") "Search by grep")
      (mkMap "n" "<leader>sd" (raw "require('telescope.builtin').diagnostics") "Search diagnostics")
      (mkMap "n" "<leader>sr" (raw "require('telescope.builtin').resume") "Resume search")
      (mkMap "n" "<leader>s." (raw "require('telescope.builtin').oldfiles") "Search recent files")
      (mkMap "n" "<leader>sc" (raw "require('telescope.builtin').commands") "Search commands")
      (mkMap "n" "<leader><leader>" (raw "require('telescope.builtin').buffers") "Find existing buffers")
      (mkMap "n" "<leader>/" (raw (
        builtins.readFile ./lua/search-current-buffer.lua
      )) "Search in current buffer")
      (mkMap "n" "<leader>s/" (raw (
        builtins.readFile ./lua/search-open-files.lua
      )) "Search in open files")
      (mkMap "n" "<leader>sn" (raw ''
        function()
          require("telescope.builtin").find_files({
            cwd = "${host.dotfilesDirectory}/modules/home/editor",
            follow = true,
          })
        end
      '') "Search Neovim configuration")
    ];

    plugins = {
      guess-indent.enable = true;

      gitsigns = {
        enable = true;
        settings.signs = {
          add.text = "+";
          change.text = "~";
          delete.text = "_";
          topdelete.text = "‾";
          changedelete.text = "~";
        };
      };

      which-key = {
        enable = true;
        settings = {
          delay = 0;
          icons.mappings = true;
          spec = [
            {
              __unkeyed-1 = "<leader>s";
              group = "Search";
              mode = [
                "n"
                "v"
              ];
            }
            {
              __unkeyed-1 = "<leader>t";
              group = "Tests";
            }
            {
              __unkeyed-1 = "<leader>h";
              group = "Git hunk";
              mode = [
                "n"
                "v"
              ];
            }
            {
              __unkeyed-1 = "gr";
              group = "LSP actions";
              mode = "n";
            }
          ];
        };
      };

      todo-comments = {
        enable = true;
        settings.signs = false;
      };

      mini-icons = {
        enable = true;
        mockDevIcons = true;
      };

      mini-ai = {
        enable = true;
        settings = {
          mappings = {
            around_next = "aa";
            inside_next = "ii";
          };
          n_lines = 500;
        };
      };

      mini-surround.enable = true;

      mini-statusline = {
        enable = true;
        settings.use_icons = true;
      };

      oil = {
        enable = true;
        settings.columns = [ "icon" ];
      };

      telescope = {
        enable = true;
        extensions = {
          fzf-native.enable = true;
          ui-select.enable = true;
        };
      };

      fidget.enable = true;

    };

    extraConfigLuaPost = builtins.readFile ./lua/statusline.lua;
  };
}
