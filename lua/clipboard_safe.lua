-- Clipboard provider with a bounded wait on reads.
-- xclip/wl-paste can block forever when the display server is unavailable
-- (for example a stale WSLg session), which freezes Neovim on paste.
-- Copy keeps the normal async tools; every read is capped at TIMEOUT_MS so a
-- dead display server degrades to an empty paste plus a warning instead of a hang.

local M = {}

local TIMEOUT_MS = 500

local function pick_tool()
  local wayland = vim.env.WAYLAND_DISPLAY
  if wayland ~= nil and wayland ~= "" and vim.fn.executable "wl-copy" == 1 and vim.fn.executable "wl-paste" == 1 then
    return "wayland"
  end
  local display = vim.env.DISPLAY
  if display ~= nil and display ~= "" and vim.fn.executable "xclip" == 1 then return "xclip" end
end

local function copy_cmd(kind, reg)
  if kind == "wayland" then
    return reg == "+" and { "wl-copy", "--type", "text/plain" }
      or { "wl-copy", "--primary", "--type", "text/plain" }
  end
  return { "xclip", "-i", "-selection", reg == "+" and "clipboard" or "primary" }
end

local function paste_cmd(kind, reg)
  if kind == "wayland" then
    return reg == "+" and { "wl-paste", "--no-newline" } or { "wl-paste", "--no-newline", "--primary" }
  end
  return { "xclip", "-o", "-selection", reg == "+" and "clipboard" or "primary" }
end

--- Read the system clipboard with a hard time limit.
---@param kind "wayland"|"xclip"
---@param reg "+"|"*"
---@return { string[], string } lines and register type
function M.paste(kind, reg)
  local lines = {}
  local job = vim.fn.jobstart(paste_cmd(kind, reg), {
    stdout_buffered = true,
    on_stdout = function(_, data) lines = data or {} end,
  })
  if job <= 0 then return { {}, "v" } end
  if vim.fn.jobwait({ job }, TIMEOUT_MS)[1] == -1 then
    vim.fn.jobstop(job)
    vim.notify(
      "Clipboard read timed out; is the display server running?",
      vim.log.levels.WARN,
      { title = "clipboard" }
    )
    return { {}, "v" }
  end
  -- stdout_buffered splits on newlines: a trailing empty element means the
  -- clipboard text ended with a newline, i.e. it should paste as linewise.
  local linewise = #lines > 0 and lines[#lines] == ""
  if linewise then table.remove(lines) end
  if #lines == 1 and lines[1] == "" then lines = {} end
  return { lines, linewise and "V" or "v" }
end

function M.setup()
  local kind = pick_tool()
  if not kind then return end
  vim.g.clipboard = {
    name = "safe-" .. kind,
    copy = {
      ["+"] = copy_cmd(kind, "+"),
      ["*"] = copy_cmd(kind, "*"),
    },
    paste = {
      ["+"] = function() return M.paste(kind, "+") end,
      ["*"] = function() return M.paste(kind, "*") end,
    },
  }
end

return M
