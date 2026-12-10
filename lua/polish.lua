-- This will run last in the setup process.
-- This is just pure lua so anything that doesn't
-- fit in the normal config locations above can go here
-- vim.g.background = "dark"

-- Install the timeout-guarded clipboard provider before the first clipboard use.
require("clipboard_safe").setup {
  -- Clipboard backend: "auto" (win32yank > wayland > xclip), "win32yank", "wayland", or "xclip".
  -- On WSL, win32yank talks to the Windows clipboard directly and avoids the
  -- WSLg X11/Wayland bridge, which is slow for large clipboard reads and can hang.
  tool = "auto",
}

-- Quickfix/location list: jump to the entry under the cursor with <CR>
vim.api.nvim_create_autocmd("FileType", {
  pattern = "qf",
  callback = function()
    vim.keymap.set("n", "<CR>", function() vim.cmd("cc " .. vim.fn.line ".") end, {
      buffer = true,
      desc = "Jump to quickfix entry",
    })
  end,
})
