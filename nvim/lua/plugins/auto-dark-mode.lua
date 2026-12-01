-- Follow the macOS light/dark appearance by toggling 'background'.
-- rose-pine is set to variant = "auto", so changing 'background' reloads it
-- as dawn (light) or main (dark).
return {
  "f-person/auto-dark-mode.nvim",
  lazy = false,
  priority = 999,
  opts = {
    update_interval = 3000, -- ms between appearance checks
    set_dark_mode = function()
      vim.o.background = "dark"
    end,
    set_light_mode = function()
      vim.o.background = "light"
    end,
  },
}
