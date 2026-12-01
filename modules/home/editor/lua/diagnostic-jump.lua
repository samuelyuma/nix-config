function(_, bufnr)
  vim.diagnostic.open_float({
    bufnr = bufnr,
    scope = "cursor",
    focus = false,
  })
end
