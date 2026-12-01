(function()
  local capabilities = require("blink.cmp").get_lsp_capabilities()
  capabilities.general = capabilities.general or {}
  capabilities.general.positionEncodings = { "utf-16" }
  return capabilities
end)()
