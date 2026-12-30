return {
  "stevearc/aerial.nvim",
  opts = function(_, opts)
    local original_on_attach = opts.on_attach
    opts.on_attach = function(bufnr)
      if original_on_attach then original_on_attach(bufnr) end
      -- Remove AstroNvim's default aerial symbol mappings so only the global ]s/[s apply
      for _, lhs in ipairs { "[y", "]y", "[Y", "]Y" } do
        pcall(vim.keymap.del, "n", lhs, { buffer = bufnr })
      end
    end
    opts.keymaps = vim.tbl_extend("force", opts.keymaps or {}, {
      ["[y"] = false,
      ["]y"] = false,
      ["[Y"] = false,
      ["]Y"] = false,
    })
  end,
}
