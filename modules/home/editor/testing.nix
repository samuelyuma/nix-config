_:

let
  inherit (import ./lib.nix) mkMap raw;
in

{
  programs.nixvim = {
    keymaps = [
      (mkMap "n" "<leader>tt" (raw "function() require('neotest').run.run() end") "Run nearest test")
      (mkMap "n" "<leader>tf" (raw "function() require('neotest').run.run(vim.fn.expand('%')) end")
        "Run test file"
      )
      (mkMap "n" "<leader>tl" (raw "function() require('neotest').run.run_last() end") "Run last test")
      (mkMap "n" "<leader>ts" (raw "function() require('neotest').summary.toggle() end")
        "Toggle test summary"
      )
      (mkMap "n" "<leader>to" (raw "function() require('neotest').output_panel.toggle() end")
        "Toggle test output"
      )
      (mkMap "n" "<leader>tS" (raw "function() require('neotest').run.stop() end") "Stop nearest test")
    ];

    plugins.neotest = {
      enable = true;
      adapters = {
        golang.enable = true;
        jest.enable = true;
        playwright.enable = true;
        python.enable = true;
        vitest.enable = true;
      };
    };
  };
}
