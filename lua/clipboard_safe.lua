-- Clipboard provider with a bounded wait on reads.
-- xclip/wl-paste can block forever when the display server is unavailable
-- (for example a stale WSLg session), which freezes Neovim on paste.
-- Copy keeps the normal async tools; every read is capped at TIMEOUT_MS so a
-- dead display server degrades to an empty paste plus a warning instead of a hang.
-- Tool preference: win32yank.exe (Windows interop, independent of WSLg/X11),
-- then Wayland (wl-clipboard), then X11 (xclip).

local M = {}

-- Win32yank's first call takes ~250ms and multi-MB reads approach that as
-- well. Keep the guard high enough that a slow bridge is not mistaken for a
-- dead display server, while still bounding a genuinely hung tool.
local TIMEOUT_MS = 1000

local function resolve(name)
  local path = vim.fn.exepath(name)
  if path ~= "" then return path end
  return nil
end

local function win32yank()
  local path = resolve "win32yank.exe"
  if path then return path end
  local fallback = vim.fn.expand "~/.local/bin/win32yank.exe"
  if vim.fn.executable(fallback) == 1 then return fallback end
end

local function pick_tool(preferred)
  preferred = preferred or "auto"
  if preferred == "auto" or preferred == "win32yank" then
    local win = win32yank()
    if win then return "win32yank", win end
    if preferred == "win32yank" then return end
  end
  if preferred == "auto" or preferred == "wayland" then
    local wayland = vim.env.WAYLAND_DISPLAY
    if wayland ~= nil and wayland ~= "" then
      local copy = resolve "wl-copy"
      local paste = resolve "wl-paste"
      if copy and paste then return "wayland", copy, paste end
    end
    if preferred == "wayland" then return end
  end
  if preferred == "auto" or preferred == "xclip" then
    local display = vim.env.DISPLAY
    if display ~= nil and display ~= "" then
      local xclip = resolve "xclip"
      if xclip then return "xclip", xclip end
    end
  end
end

local function copy_cmd(kind, bin, reg)
  if kind == "win32yank" then return { bin, "-i" } end
  if kind == "wayland" then
    return reg == "+" and { bin, "--type", "text/plain" } or { bin, "--primary", "--type", "text/plain" }
  end
  return { bin, "-i", "-selection", reg == "+" and "clipboard" or "primary" }
end

local function paste_cmd(kind, bin, reg)
  if kind == "win32yank" then return { bin, "-o", "--lf" } end
  if kind == "wayland" then return reg == "+" and { bin, "--no-newline" } or { bin, "--no-newline", "--primary" } end
  return { bin, "-o", "-selection", reg == "+" and "clipboard" or "primary" }
end

--- Read the system clipboard with a hard time limit.
---@param kind "win32yank"|"wayland"|"xclip"
---@param bin string clipboard tool executable (wl-paste for wayland)
---@param reg "+"|"*"
---@return { string[], string } lines and register type
function M.paste(kind, bin, reg)
  local lines = {}
  local job = vim.fn.jobstart(paste_cmd(kind, bin, reg), {
    stdout_buffered = true,
    on_stdout = function(_, data) lines = data or {} end,
  })
  if job <= 0 then return { {}, "v" } end
  if vim.fn.jobwait({ job }, TIMEOUT_MS)[1] == -1 then
    vim.fn.jobstop(job)
    vim.notify("Clipboard read timed out; is the display server running?", vim.log.levels.WARN, { title = "clipboard" })
    return { {}, "v" }
  end
  -- stdout_buffered splits on newlines: a trailing empty element means the
  -- clipboard text ended with a newline, i.e. it should paste as linewise.
  local linewise = #lines > 0 and lines[#lines] == ""
  if linewise then table.remove(lines) end
  if #lines == 1 and lines[1] == "" then lines = {} end
  return { lines, linewise and "V" or "v" }
end

function M.setup(opts)
  opts = opts or {}
  local kind, copy_bin, paste_bin = pick_tool(opts.tool)
  if not kind then return end
  paste_bin = paste_bin or copy_bin
  vim.g.clipboard = {
    name = "safe-" .. kind,
    copy = {
      ["+"] = copy_cmd(kind, copy_bin, "+"),
      ["*"] = copy_cmd(kind, copy_bin, "*"),
    },
    paste = {
      ["+"] = function() return M.paste(kind, paste_bin, "+") end,
      ["*"] = function() return M.paste(kind, paste_bin, "*") end,
    },
    -- Async copy: without this nvim runs the copy tool synchronously and every
    -- yank blocks for the tool startup time (WSL interop ~200ms).
    cache_enabled = 1,
  }
end

return M
