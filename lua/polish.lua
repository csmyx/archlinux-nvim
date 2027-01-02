-- This will run last in the setup process.
-- This is just pure lua so anything that doesn't
-- fit in the normal config locations above can go here

-- Install the timeout-guarded clipboard provider before the first clipboard use.
-- Native Windows uses Neovim's built-in `clip`/`powershell` provider; the
-- win32yank/wayland/xclip logic below is only needed inside WSL/Linux.
if vim.fn.has "win32" == 0 then
  require("clipboard_safe").setup {
    -- Clipboard backend: "auto" (win32yank > wayland > xclip), "win32yank", "wayland", or "xclip".
    -- On WSL, win32yank talks to the Windows clipboard directly and avoids the
    -- WSLg X11/Wayland bridge, which is slow for large clipboard reads and can hang.
    tool = "auto",
  }
end

-- Copy the output of an Ex command (e.g. `:CopyCmd pwd`) to the clipboard.
vim.api.nvim_create_user_command("CopyCmd", function(opts)
  local output = vim.trim(vim.fn.execute(opts.args))
  vim.fn.setreg("+", output)
  vim.notify("Copied: " .. output)
end, { nargs = "+", complete = "command" })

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
