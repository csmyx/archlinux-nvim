return {
  "tomasky/bookmarks.nvim",
  lazy = false,
  opts = {
    -- Keep the store in the data directory instead of the plugin's ~/.bookmarks default.
    save_file = vim.fn.stdpath "data" .. "/bookmarks.json",
    save_on_exit = true,
    virt_text = false,
  },
  keys = {
    { "<leader>mm", function() require("bookmarks").bookmark_toggle() end, desc = "Toggle bookmark" },
    { "<leader>m]", function() require("bookmarks").bookmark_next() end, desc = "Next bookmark (file)" },
    { "<leader>m[", function() require("bookmarks").bookmark_prev() end, desc = "Previous bookmark (file)" },
    { "<leader>ma", function() require("bookmarks").bookmark_ann() end, desc = "Annotate bookmark" },
    { "<leader>ml", function() require("bookmarks_picker").pick_project() end, desc = "Bookmarks (project)" },
    { "<leader>mL", function() require("bookmarks_picker").pick_file() end, desc = "Bookmarks (current file)" },
    { "<leader>ms", function() require("bookmarks").toggle_scope() end, desc = "Toggle project bookmark scope" },
    { "<leader>mc", function() require("bookmarks").bookmark_clean() end, desc = "Clear buffer bookmarks" },
    { "<leader>mC", function() require("bookmarks").bookmark_clear_all() end, desc = "Clear all bookmarks" },
  },
}
