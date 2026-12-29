return {
  "folke/which-key.nvim",
  opts = {
    -- Single-character prefixes like [ and ] are not auto-triggered by which-key.
    triggers = {
      { "<auto>", mode = "nixsotc" },
      { "[", mode = { "n", "x" } },
      { "]", mode = { "n", "x" } },
    },
    spec = {
      { "[", group = "Previous" },
      { "]", group = "Next" },
    },
  },
}
