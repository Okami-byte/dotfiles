-- vim ui2 (see :h ui2 and :h 'messagesopt')
-- timeout (ms a message stays in the msg window) and the cmdline max height
-- (percentage of 'lines') moved out of the ui2 table into 'messagesopt' in 0.13.
-- pager:<CR> = press Enter right after a : command to open a collapsed [+x] message in full.
vim.opt.messagesopt:append({ "timeout:4500", "maxheight:50", "pager:<CR>" })

-- noice-style: hide the cmdline row; it only appears while typing a command.
-- Must be set before ui2 is required, since ui2 reads 'cmdheight' when it loads.
vim.o.cmdheight = 0

require("vim._core.ui2").enable({
  enable = true,
  msg = {
    -- options: cmd(classic), msg(similar to noice), pager
    -- "default" covers every message kind not listed (see :h ui-messages).
    targets = {
      default = "msg",
      -- long-form output goes to the pager split, like noice's long-message route
      shell_cmd = "pager",
      shell_out = "pager",
      shell_err = "pager",
      shell_ret = "pager",
      verbose = "pager",
    },
    pager = { height = 1 },
    msg = { height = 0.5 },
    dialog = { height = 0.5 },
  },
})

-- nvim-treesitter (main) builds parsers with `tree-sitter build`, which calls
-- plain `cc` unless $CC is set. Hosts like the Synology NAS only have
-- Homebrew's `gcc`/`zig` and no `cc`, so point CC at whichever exists.
if vim.env.CC == nil and vim.fn.executable("cc") == 0 then
  for _, c in ipairs({ "gcc", "clang" }) do
    if vim.fn.executable(c) == 1 then
      vim.env.CC = c
      break
    end
  end
end

-- bootstrap lazy.nvim, LazyVim and your plugins
require("config.lazy")
require("current-theme")
