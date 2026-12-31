return {
  "esmuellert/codediff.nvim",
  opts = {
    diff = {
      cycle_next_hunk = true,
      cycle_next_file = true,
    },
    keymaps = {
      view = {
        next_hunk = "]C",
        prev_hunk = "[C",
      },
    },
  },
}
