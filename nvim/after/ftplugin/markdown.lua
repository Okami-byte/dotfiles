-- Prose: no hard wrapping. 'textwidth' 80 (options.lua) plus the "t" in
-- 'formatoptions' broke lines while typing, and Obsidian shows each break as a
-- new line. 'wrap' + 'linebreak' still wrap long lines on screen at word ends.
--
-- An ftplugin, not an autocmd in config/autocmds.lua: LazyVim loads that file
-- late (on VeryLazy) when Nvim starts without file arguments, so buffers
-- restored by :restart or a session got their filetype before the autocmd
-- existed and kept textwidth 80.
vim.bo.textwidth = 0

-- Spell check. LazyVim turns it on for markdown with an autocmd, which misses
-- these same early buffers (the skhd daily-note window had it off).
vim.opt_local.spell = true
