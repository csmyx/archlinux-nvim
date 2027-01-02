-- This file simply bootstraps the installation of Lazy.nvim and then calls other files for execution
-- This file doesn't necessarily need to be touched, BE CAUTIOUS editing this file and proceed at your own risk.

-- Neovide >= 0.16 derives `background` from the OS theme at startup, so a light
-- Windows theme makes AstroTheme flip `astrodark` to its light variant. Pin both
-- here, before lazy.nvim and the colorscheme load.
if vim.g.neovide then
  vim.g.neovide_theme = "dark"
  vim.o.background = "dark"
end

-- tree-sitter-cli defaults to MSVC (cl.exe) on Windows. Use the Scoop MinGW
-- toolchain so parsers can be compiled without Visual Studio Build Tools.
if vim.fn.has "win32" == 1 then
  vim.env.CC = "gcc"
  vim.env.CXX = "g++"
end

-- Use PowerShell 7 for :!, :terminal, and ToggleTerm instead of cmd.exe.
if vim.fn.has "win32" == 1 then
  vim.o.shell = "pwsh"
  vim.o.shellcmdflag = "-NoLogo -NoProfile -Command"
  vim.o.shellquote = ""
  vim.o.shellredir = ">%s 2>&1"
  vim.o.shellpipe = "2>&1 | tee"
  vim.o.shellxquote = ""
end

-- WSL adds Windows PATH entries under /mnt/*. Looking up missing or Mason-installed
-- executables scans those slow 9p paths, adding 100ms+ per vim.fn.executable() call.
if vim.fn.has "wsl" == 1 then
  vim.env.PATH = table.concat(
    vim.tbl_filter(
      function(path) return not vim.startswith(path, "/mnt/") end,
      vim.split(vim.env.PATH, ":", { plain = true })
    ),
    ":"
  )
end

local lazypath = vim.env.LAZY or vim.fn.stdpath "data" .. "/lazy/lazy.nvim"

if not (vim.env.LAZY or (vim.uv or vim.loop).fs_stat(lazypath)) then
  -- stylua: ignore
  local result = vim.fn.system({ "git", "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", "--branch=stable", lazypath })
  if vim.v.shell_error ~= 0 then
    -- stylua: ignore
    vim.api.nvim_echo({ { ("Error cloning lazy.nvim:\n%s\n"):format(result), "ErrorMsg" }, { "Press any key to exit...", "MoreMsg" } }, true, {})
    vim.fn.getchar()
    vim.cmd.quit()
  end
end

vim.opt.rtp:prepend(lazypath)

-- validate that lazy is available
if not pcall(require, "lazy") then
  -- stylua: ignore
  vim.api.nvim_echo({ { ("Unable to load lazy from: %s\n"):format(lazypath), "ErrorMsg" }, { "Press any key to exit...", "MoreMsg" } }, true, {})
  vim.fn.getchar()
  vim.cmd.quit()
end

-- Snapshot Neovim's built-in highlight defaults before any colorscheme loads.
-- Theme fallbacks compare against these to detect groups left at defaults.
require("theme_fallbacks").snapshot_defaults()

require "lazy_setup"
require "polish"
