return {
  "mikavilpas/yazi.nvim",
  lazy = false,
  opts = {
    open_for_directories = true,
  },
  init = function()
    -- Prevent netrw from loading; lazy_setup.lua also disables netrwPlugin.
    vim.g.loaded_netrwPlugin = 1
  end,
}
