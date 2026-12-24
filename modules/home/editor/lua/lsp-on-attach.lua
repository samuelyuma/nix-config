local map = function(keys, func, desc, mode)
  vim.keymap.set(mode or "n", keys, func, {
    buffer = bufnr,
    desc = "LSP: " .. desc,
  })
end

map("grn", vim.lsp.buf.rename, "Rename")
map("gra", vim.lsp.buf.code_action, "Code action", { "n", "x" })
map("grD", vim.lsp.buf.declaration, "Go to declaration")
map("grr", require("telescope.builtin").lsp_references, "Go to references")
map("gri", require("telescope.builtin").lsp_implementations, "Go to implementation")
map("grd", require("telescope.builtin").lsp_definitions, "Go to definition")
map("gO", require("telescope.builtin").lsp_document_symbols, "Document symbols")
map("gW", require("telescope.builtin").lsp_dynamic_workspace_symbols, "Workspace symbols")
map("grt", require("telescope.builtin").lsp_type_definitions, "Go to type definition")

-- Conform handles Lua formatting; disable lua_ls so formatting runs once.
if client.name == "lua_ls" then
  client.server_capabilities.documentFormattingProvider = false
end

-- Ruff hover is not useful for this setup.
if client.name == "ruff" then
  client.server_capabilities.hoverProvider = false
end

if client:supports_method("textDocument/documentHighlight", bufnr) then
  local highlight_group = vim.api.nvim_create_augroup(
    "user-lsp-highlight-" .. bufnr,
    { clear = true }
  )

  vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
    buffer = bufnr,
    group = highlight_group,
    callback = vim.lsp.buf.document_highlight,
  })

  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
    buffer = bufnr,
    group = highlight_group,
    callback = vim.lsp.buf.clear_references,
  })

  vim.api.nvim_create_autocmd("LspDetach", {
    group = highlight_group,
    buffer = bufnr,
    callback = function(event)
      local another_client_supports_highlight = false
      for _, attached_client in ipairs(vim.lsp.get_clients({ bufnr = event.buf })) do
        if
          attached_client.id ~= event.data.client_id
          and attached_client:supports_method(
            "textDocument/documentHighlight",
            event.buf
          )
        then
          another_client_supports_highlight = true
          break
        end
      end

      -- Keep highlights while another attached client still supports them.
      if not another_client_supports_highlight then
        vim.lsp.buf.clear_references()
        vim.api.nvim_clear_autocmds({
          group = highlight_group,
          buffer = event.buf,
        })
      end
    end,
  })
end

if client:supports_method("textDocument/inlayHint", bufnr) then
  map("grh", function()
    vim.lsp.inlay_hint.enable(
      not vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
    )
  end, "Toggle inlay hints")
end
