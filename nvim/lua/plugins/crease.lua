-- crease.nvim: folds that read like the code they hide.
-- https://github.com/MarcusSanchez/crease.nvim
-- Replaces nvim-origami. Kept from origami: `h` at the start of a line closes
-- the fold. `<CR>` toggles folds (see the Folding section of config/keymaps.lua).
return {
  -- LazyVim sets its own fold expressions; turn them off so folding is crease's
  { "nvim-treesitter/nvim-treesitter", opts = { folds = { enable = false } } },
  { "neovim/nvim-lspconfig", opts = { folds = { enabled = false } } },

  {
    "MarcusSanchez/crease.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      keys = {
        -- `h` is mapped below so it can also close folds, origami-style
        caret = { h = false },
      },
    },
    config = function(_, opts)
      require("crease").setup(opts)

      local caret = require("crease.caret")
      local crease_h = "<Cmd>lua require('crease.caret').motion('h')<CR>"

      -- `h` on a closed fold: crease moves along the fold line.
      -- `h` at or before the first character of an open line: close the fold.
      -- Anywhere else: a normal `h`.
      vim.keymap.set("n", "h", function()
        if vim.fn.foldclosed(".") ~= -1 then
          return crease_h
        end
        local first_char = vim.fn.match(vim.fn.getline("."), "\\S") -- -1 on a blank line
        local at_line_start = vim.fn.col(".") - 1 <= math.max(first_char, 0)
        if vim.v.count == 0 and at_line_start and vim.fn.foldlevel(".") > 0 then
          return "<Cmd>lua require('crease.ranges').close(1)<CR>"
        end
        return caret.plain() and "h" or crease_h
      end, { expr = true, replace_keycodes = true, desc = "[P]Left, or close fold at line start" })
    end,
  },
}
