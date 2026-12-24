_:

let
  inherit (import ./lib.nix) mkMap neotest;
in

{
  programs.nixvim = {
    keymaps = [
      (mkMap "n" "<leader>tt" (neotest "run.run()") "Run nearest test")
      (mkMap "n" "<leader>tf" (neotest "run.run(vim.fn.expand('%'))") "Run test file")
      (mkMap "n" "<leader>tl" (neotest "run.run_last()") "Run last test")
      (mkMap "n" "<leader>ts" (neotest "summary.toggle()") "Toggle test summary")
      (mkMap "n" "<leader>to" (neotest "output_panel.toggle()") "Toggle test output")
      (mkMap "n" "<leader>tS" (neotest "run.stop()") "Stop nearest test")
    ];

    plugins = {
      which-key.settings.spec = [
        {
          __unkeyed-1 = "<leader>t";
          group = "Tests";
        }
      ];

      neotest = {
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
  };
}
