{
  mkMap = mode: key: action: desc: {
    inherit mode key action;
    options.desc = desc;
  };

  raw = lua: { __raw = lua; };

  telescope = fn: { __raw = "require('telescope.builtin').${fn}"; };

  neotest = expr: { __raw = "function() require('neotest').${expr} end"; };
}
