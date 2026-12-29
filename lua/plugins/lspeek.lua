return {
  "r4ppz/lspeek.nvim",
  cmd = { "LSPeekDef", "LSPeekTypeDef" },
  keys = {
    {
      "<Leader>lp",
      function() require("lspeek").peek_definition() end,
      desc = "Peek definition",
    },
    {
      "<Leader>lP",
      function() require("lspeek").peek_type_definition() end,
      desc = "Peek type definition",
    },
  },
  opts = {},
}
