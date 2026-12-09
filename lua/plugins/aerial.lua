return {
  "stevearc/aerial.nvim",
  opts = function(_, opts)
    local original = opts.on_attach
    opts.on_attach = function(bufnr)
      if original then original(bufnr) end
      -- Aerial installs ]y/]Y as buffer-local mappings, which would shadow the
      -- global ]y/]s/]S definitions in astrocore_mappings.lua. Remove them so
      -- the global mappings apply.
      pcall(vim.keymap.del, "n", "]y", { buffer = bufnr })
      pcall(vim.keymap.del, "n", "]Y", { buffer = bufnr })
    end
  end,
}
