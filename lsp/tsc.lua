-- TypeScript 7+ native LSP (`tsc --lsp` / `tsgo --lsp`).
-- Only attaches where TS 7 is used; TS <= 6 projects go to lsp/ts_ls.lua.
-- See lua/core/typescript.lua for the detection logic.

---@type vim.lsp.Config
return {
  settings = {
    ['js/ts'] = {
      inlayHints = {
        parameterNames = {
          enabled = 'literals',
          suppressWhenArgumentMatchesName = true,
        },
        parameterTypes = { enabled = true },
        variableTypes = { enabled = true },
        propertyDeclarationTypes = { enabled = true },
        functionLikeReturnTypes = { enabled = true },
        enumMemberValues = { enabled = true },
      },
      referencesCodeLens = {
        enabled = true,
        showOnAllFunctions = true,
      },
      implementationsCodeLens = {
        enabled = true,
        showOnInterfaceMethods = true,
        showOnAllClassMethods = true,
      },
    },
  },
  cmd = function(dispatchers, config)
    local root = (config or {}).root_dir
    local bin = root and require('core.typescript').detect(root).bin or 'tsc'
    return vim.lsp.rpc.start({ bin, '--lsp', '--stdio' }, dispatchers)
  end,
  filetypes = {
    'javascript',
    'javascriptreact',
    'typescript',
    'typescriptreact',
  },
  root_dir = function(bufnr, on_dir)
    local ts = require('core.typescript')
    local root = ts.root(bufnr)
    if root and ts.detect(root).server == 'tsc' then
      on_dir(root)
    end
  end,
}
