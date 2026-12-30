local function set_nav_maps(bufnr)
  local map = vim.keymap.set
  map("n", "]M", function() require("bookmarks").bookmark_next() end, {
    buffer = bufnr,
    desc = "Next bookmark (file)",
  })
  map("n", "[M", function() require("bookmarks").bookmark_prev() end, {
    buffer = bufnr,
    desc = "Previous bookmark (file)",
  })
  map("n", "]m", function() require("bookmarks_picker").project_next() end, {
    buffer = bufnr,
    desc = "Next bookmark (project)",
  })
  map("n", "[m", function() require("bookmarks_picker").project_prev() end, {
    buffer = bufnr,
    desc = "Previous bookmark (project)",
  })
end

return {
  "tomasky/bookmarks.nvim",
  lazy = false,
  init = function()
    -- Built-in ]m/[m/]M/[M method motions are buffer-local ftplugin mappings
    -- in a few filetypes (Python, Ruby, Eiffel, GDScript), so override them per buffer.
    vim.api.nvim_create_autocmd("FileType", {
      desc = "Map ]m/[m and ]M/[M to bookmark navigation",
      callback = function(args) set_nav_maps(args.buf) end,
    })
  end,
  opts = {
    -- Keep the store in the data directory instead of the plugin's ~/.bookmarks default.
    save_file = vim.fn.stdpath "data" .. "/bookmarks.json",
    save_on_exit = true,
    virt_text = false,
  },
  keys = {
    { "<leader>mm", function() require("bookmarks").bookmark_toggle() end, desc = "Toggle bookmark" },
    -- { "<leader>m]", function() require("bookmarks").bookmark_next() end, desc = "Next bookmark (file)" },
    -- { "<leader>m[", function() require("bookmarks").bookmark_prev() end, desc = "Previous bookmark (file)" },
    { "]M", function() require("bookmarks").bookmark_next() end, desc = "Next bookmark (file)" },
    { "[M", function() require("bookmarks").bookmark_prev() end, desc = "Previous bookmark (file)" },
    { "]m", function() require("bookmarks_picker").project_next() end, desc = "Next bookmark (project)" },
    { "[m", function() require("bookmarks_picker").project_prev() end, desc = "Previous bookmark (project)" },
    { "<leader>ma", function() require("bookmarks").bookmark_ann() end, desc = "Annotate bookmark" },
    { "<leader>mL", function() require("bookmarks_picker").pick_file() end, desc = "Bookmarks (current file)" },
    { "<leader>ml", function() require("bookmarks_picker").pick_project() end, desc = "Bookmarks (project)" },
    { "<leader>ms", function() require("bookmarks").toggle_scope() end, desc = "Toggle project bookmark scope" },
    { "<leader>mc", function() require("bookmarks").bookmark_clean() end, desc = "Clear buffer bookmarks" },
    { "<leader>mC", function() require("bookmarks").bookmark_clear_all() end, desc = "Clear all bookmarks" },
  },
}
