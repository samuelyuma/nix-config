{ host, lib, ... }:

let
  inherit (import ./lib.nix) mkMap raw telescope;
in

{
  imports = [
    ./theme.nix
  ]
  ++ lib.optionals (host.role == "workstation") [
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

    autoGroups.user-highlight-yank.clear = true;

    autoCmd = [
      {
        event = "TextYankPost";
        group = "user-highlight-yank";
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
      (mkMap "n" "<leader>sh" (telescope "help_tags") "Search help")
      (mkMap "n" "<leader>sk" (telescope "keymaps") "Search keymaps")
      (mkMap "n" "<leader>sf" (telescope "find_files") "Search files")
      (mkMap "n" "<leader>ss" (telescope "builtin") "Search Telescope pickers")
      (mkMap [
        "n"
        "v"
      ] "<leader>sw" (telescope "grep_string") "Search current word")
      (mkMap "n" "<leader>sg" (telescope "live_grep") "Search by grep")
      (mkMap "n" "<leader>sd" (telescope "diagnostics") "Search diagnostics")
      (mkMap "n" "<leader>sr" (telescope "resume") "Resume search")
      (mkMap "n" "<leader>s." (telescope "oldfiles") "Search recent files")
      (mkMap "n" "<leader>sc" (telescope "commands") "Search commands")
      (mkMap "n" "<leader><leader>" (telescope "buffers") "Find existing buffers")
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

    extraConfigLuaPost = ''
      require("mini.statusline").section_location = function()
        return "%2l:%-2v"
      end
    '';
  };
}
