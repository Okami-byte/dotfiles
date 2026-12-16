-- LSP features (completion, hover, diagnostics) inside fenced code blocks in
-- markdown. otter.nvim mirrors each embedded language into a hidden buffer,
-- attaches that language's server, and exposes the results to the markdown
-- buffer as an LSP, so blink.cmp's `lsp` source picks it up with no extra
-- completion source. Only languages with a configured server get completions.
--
-- otter.activate() only looks for code blocks once, when called: a note with no
-- code blocks yet never activates, and a block in a new language added later is
-- ignored. So re-run activate() whenever a fence names an otter-supported
-- language that otter isn't covering yet. activate() is safe to repeat: it
-- reuses the running otter-ls client and the existing hidden buffers.
--
-- otter also doesn't see a block until it has some code in it (an unclosed
-- block at the end of the file needs two lines), so while typing, keep retrying
-- for the block under the cursor until its language is active.

local FENCE = "^%s*[`~][`~][`~]+"

-- Treesitter language for a fence line's info string (```python, ~~~ lua,
-- ```{r}, ```.ts), or nil for a bare/closing fence. Uses the same alias
-- resolution as the markdown injection query (py -> python).
local function fence_lang(line)
  local name = line:match(FENCE .. "%s*{?%.?([%w_+#-]+)")
  if not name then
    return nil
  end
  local ft = vim.filetype.match({ filename = "x." .. name }) or name
  return vim.treesitter.language.get_lang(ft) or ft
end

-- Run activate() if any of `langs` is one otter supports but isn't covering yet.
-- Languages otter can't handle (mermaid, text, ...) are skipped so they don't
-- trigger a pointless activate() on every edit.
local function activate_if_missing(buf, langs)
  local otter = require("otter") -- also loads otter's global OtterConfig
  local raft = require("otter.keeper").rafts[buf]
  local active = raft and raft.languages or {}
  for _, lang in ipairs(langs) do
    if OtterConfig.extensions[lang] and not vim.tbl_contains(active, lang) then
      vim.api.nvim_buf_call(buf, function()
        otter.activate() -- no args = every language found in code blocks
      end)
      return
    end
  end
end

local function is_markdown(buf)
  return vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == "markdown"
end

-- Whole buffer: every language named on a fence line.
local function refresh_buffer(buf)
  if not is_markdown(buf) then
    return
  end
  local langs = {}
  for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    langs[#langs + 1] = fence_lang(line)
  end
  activate_if_missing(buf, langs)
end

-- Only the block the cursor is in: walk up to the nearest fence. Cheap enough to
-- run on every keystroke; does nothing outside a code block or once the
-- block's language is active.
local function refresh_cursor_block(buf)
  if not is_markdown(buf) then
    return
  end
  local row = vim.api.nvim_win_get_cursor(0)[1]
  local first = math.max(0, row - 1 - 300) -- don't scan further up than this
  local lines = vim.api.nvim_buf_get_lines(buf, first, row - 1, false)
  for i = #lines, 1, -1 do
    if lines[i]:match(FENCE) then
      local lang = fence_lang(lines[i]) -- nil: closing fence, we're outside a block
      if lang then
        activate_if_missing(buf, { lang })
      end
      return
    end
  end
end

return {
  "jmbuhr/otter.nvim",
  lazy = true,
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  config = function()
    -- Workaround for an otter bug: its completionItem/resolve handler does
    -- `ctx.params.data.uri = ...`, which errors when a server sends `data` as
    -- a string (pyrefly/ty do), so the docs popup for those items fails.
    -- Hide a non-table `data` from the handler, then put it back.
    local handlers = require("otter.lsp.handlers")
    local method = vim.lsp.protocol.Methods.completionItem_resolve
    local resolve = handlers[method]
    handlers[method] = function(err, response, ctx)
      local data = ctx.params and ctx.params.data
      if data == nil or type(data) == "table" then
        return resolve(err, response, ctx)
      end
      ctx.params.data = nil
      local e, r, c = resolve(err, response, ctx)
      ctx.params.data = data
      return e, r, c
    end
  end,
  -- Register the autocmds in `init` (runs at startup) rather than lazy-loading
  -- on `ft = "markdown"`: with ft-loading, the first markdown buffer's FileType
  -- event fires before these exist. require() loads the plugin on demand.
  init = function()
    local group = vim.api.nvim_create_augroup("otter_markdown", { clear = true })

    -- On open, and after normal-mode edits/pastes or leaving insert mode.
    vim.api.nvim_create_autocmd("FileType", {
      group = group,
      pattern = "markdown",
      callback = function(ev)
        refresh_buffer(ev.buf)
      end,
    })
    vim.api.nvim_create_autocmd({ "TextChanged", "InsertLeave" }, {
      group = group,
      callback = function(ev)
        refresh_buffer(ev.buf)
      end,
    })

    -- While typing inside a new block, so completion starts without leaving
    -- insert mode.
    vim.api.nvim_create_autocmd("TextChangedI", {
      group = group,
      callback = function(ev)
        refresh_cursor_block(ev.buf)
      end,
    })
  end,
}
