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

    -- Attach source buffer filetype to symbol items so get_highlight can make
    -- language-specific choices (Zig Constant icon).
    local original_post_add_all_symbols = opts.post_add_all_symbols
    opts.post_add_all_symbols = function(bufnr, items, ctx)
      if original_post_add_all_symbols then items = original_post_add_all_symbols(bufnr, items, ctx) or items end
      local ft = vim.bo[bufnr].filetype
      local function annotate(symbols)
        for _, symbol in ipairs(symbols) do
          symbol.ft = ft
          if symbol.children then annotate(symbol.children) end
        end
      end
      annotate(items)
      return items
    end

    local original_get_highlight = opts.get_highlight
    opts.get_highlight = function(symbol, is_icon, is_collapsed)
      if original_get_highlight then
        local hl = original_get_highlight(symbol, is_icon, is_collapsed)
        if hl then return hl end
      end
      if is_icon and symbol.kind == "Constant" and symbol.ft == "zig" then return "@type" end
      return nil
    end
  end,
}
