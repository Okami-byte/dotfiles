-- Each plugin is its own spec. (A spec with a second positional entry is read
-- by lazy.nvim as a list of specs, which silently drops its opts.)
return {
  {
    "mason-org/mason.nvim",
    opts = {
      ui = {
        icons = {
          package_installed = "✓",
          package_pending = "󰇘",
          package_uninstalled = "✗",
        },
      },
    },
  },
  {
    "mason-org/mason-lspconfig.nvim",
    dependencies = { "mason-org/mason.nvim", "neovim/nvim-lspconfig" },
    opts = {
      -- language servers for mason to install (lspconfig names). LazyVim also
      -- installs every server declared in lsp.lua.
      ensure_installed = {
        "ts_ls",
        "html",
        "cssls",
        "tailwindcss",
        "svelte",
        "lua_ls",
        "emmet_ls",
        "biome",
        "marksman",
        -- python
        "ty", -- type checker
        "ruff", -- linter + formatter (ruff server)
      },
    },
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    opts = {
      -- tools that are not language servers
      ensure_installed = {
        "prettier", -- prettier formatter
        "stylua", -- lua formatter
        "uv", -- python package/project manager
      },
    },
  },
}
