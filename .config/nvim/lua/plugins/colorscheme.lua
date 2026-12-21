-- tokyonight recolored with the wallpaper palette (lua/matugen_colors.lua).
-- No own background: Neovim shows the terminal's, so the window padding
-- does not look like a thick border.

-- Fill tokyonight's color table with the generated palette
local function apply(c)
  -- dofile, not require: the module cache would miss a new or changed file
  local ok, m = pcall(dofile, vim.fn.stdpath("config") .. "/lua/matugen_colors.lua")
  if not ok then
    return
  end

  c.fg, c.fg_dark, c.fg_sidebar, c.fg_float = m.fg, m.fg_dim, m.fg_dim, m.fg
  c.fg_gutter, c.comment, c.dark3, c.dark5 = m.outline_variant, m.outline, m.outline_variant, m.outline
  c.bg_dark, c.bg_dark1, c.bg_float, c.bg_popup = m.surface_low, m.surface_low, m.surface_low, m.surface_low
  c.bg_statusline, c.bg_highlight, c.terminal_black = m.surface_mid, m.surface_high, m.surface_highest
  c.bg_visual, c.bg_search = m.primary_container, m.primary_container
  c.black, c.border, c.border_highlight = m.surface, m.outline_variant, m.primary

  -- "blue" is tokyonight's main accent (functions, status line)
  c.blue, c.orange, c.purple, c.magenta = m.primary, m.tertiary, m.magenta, m.secondary
  c.blue0, c.blue1, c.blue2, c.blue5 = m.primary_container, m.blue, m.blue, m.cyan
  c.blue6, c.blue7, c.cyan, c.teal = m.cyan, m.surface_highest, m.cyan, m.cyan
  c.green, c.green1, c.green2, c.yellow = m.green, m.cyan, m.green, m.yellow
  c.red, c.red1, c.magenta2 = m.red, m.error, m.magenta
  c.error, c.warning, c.info, c.hint, c.todo = m.error, m.yellow, m.blue, m.cyan, m.primary
end

return {
  {
    "folke/tokyonight.nvim",
    opts = {
      transparent = true,
      styles = { sidebars = "transparent" },
      cache = false,
      on_colors = apply,
    },
    init = function()
      -- matugen sends SIGUSR1 when the wallpaper changes
      vim.api.nvim_create_autocmd("Signal", {
        pattern = "SIGUSR1",
        callback = vim.schedule_wrap(function()
          vim.cmd.colorscheme("tokyonight")
          vim.cmd.redraw({ bang = true })
        end),
      })
    end,
  },
}
