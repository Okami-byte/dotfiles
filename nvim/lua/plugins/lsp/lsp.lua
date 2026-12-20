return {
  "neovim/nvim-lspconfig",
  lazy = true,
  event = { "BufReadPre", "BufNewFile" },
  opts_extend = { "servers.*.keys" },
  -- LazyVim owns nvim-lspconfig's `config`; do not define one here or it would
  -- replace LazyVim's setup. Declare servers in opts.servers instead and LazyVim
  -- configures and enables them (mason.lua installs the binaries).
  opts = {
    servers = {
      ["*"] = {
        -- Ensure dynamicRegistration is enabled. This lets the LS react to actions
        -- like the Create Unresolved File code action and resolve completions for
        -- unindexed code blocks. Merged with blink.cmp's capabilities by LazyVim.
        capabilities = {
          workspace = {
            didChangeWatchedFiles = {
              dynamicRegistration = true,
            },
          },
        },
        -- LazyVim's default here is `vim.lsp.buf.code_action` (buffer-local,
        -- always wins over a plain global keymap). Override it in place so
        -- <leader>ca drives tiny-code-action.nvim's picker/diff preview
        -- instead, while keeping the same key, mode, desc and capability
        -- guard as the default.
        keys = {
          {
            "<leader>ca",
            function()
              require("tiny-code-action").code_action()
            end,
            desc = "Code Action",
            mode = { "n", "x" },
            has = "codeAction",
          },
        },
      },
      -- python: ty for types/hover/completion, ruff for lint + formatting
      ty = {},
      ruff = {
        cmd_env = { RUFF_TRACE = "messages" },
        init_options = { settings = { logLevel = "error" } },
      },
      html = {},
      cssls = {},
      svelte = {},
      emmet_ls = {},
      -- typescript: vtsls only (ts_ls would duplicate completions/diagnostics)
      vtsls = {},
      ts_ls = { enabled = false },
      -- markdown: marksman for headings/links/wikilinks; obsidian.nvim covers
      -- the vault features (daily notes, backlinks, tags). Re-enable oxide
      -- if something from it turns out to be missing.
      marksman = {},
      markdown_oxide = { enabled = false },
      -- installed in Mason; listed so they are on by choice, not by accident
      bashls = {},
      jsonls = {},
      yamlls = {},
      dockerls = {},
      docker_compose_language_service = {},
      gh_actions_ls = {},
      terraformls = {},
      tflint = {},
    },
    setup = {
      -- hover comes from ty; ruff's would duplicate it
      ruff = function()
        Snacks.util.lsp.on({ name = "ruff" }, function(_, client)
          client.server_capabilities.hoverProvider = false
        end)
      end,
    },
  },
}
