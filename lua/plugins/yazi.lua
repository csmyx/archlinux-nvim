return {
  "mikavilpas/yazi.nvim",
  lazy = false,
  opts = {
    open_for_directories = true,
  },
  specs = {
    {
      "AstroNvim/astrocore",
      ---@param opts AstroCoreOpts
      opts = function(_, opts)
        local maps = opts.mappings.n
        maps["<Leader>-"] = false
        opts.mappings.v["<Leader>-"] = false
        maps["<Leader>Yc"] = false
        maps["<Leader>Yt"] = false
        maps["<Leader>y"] = { desc = "Yazi" }
        maps["<Leader>yc"] = { "<Cmd>Yazi cwd<CR>", desc = "Open yazi in nvim's working directory" }
        maps["<Leader>yt"] = { "<Cmd>Yazi toggle<CR>", desc = "Resume the last yazi session" }
      end,
    },
  },
  init = function()
    -- Prevent netrw from loading; lazy_setup.lua also disables netrwPlugin.
    vim.g.loaded_netrwPlugin = 1
  end,
}
