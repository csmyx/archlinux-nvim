-- Scoped Snacks pickers for tomasky/bookmarks.nvim. The plugin's own picker
-- always lists every known bookmark, so the helpers here add project-only and
-- current-file-only views on top of the same cache.
local M = {}

local function realpath(path)
  if not path or path == "" then return nil end
  return (vim.uv or vim.loop).fs_realpath(path) or path
end

local function filter(items, predicate)
  local result = {}
  for _, item in ipairs(items) do
    if predicate(item) then result[#result + 1] = item end
  end
  return result
end

--- All bookmarks, sorted by file and line.
function M.items()
  local bm = require "bookmarks"
  bm.sync_all()
  local data = require("bookmarks.config").config.cache.data
  local items = {}
  for file, marks in pairs(data) do
    for lnum, mark in pairs(marks) do
      local line = tonumber(lnum)
      items[#items + 1] = {
        text = mark.a and (mark.a .. " | " .. (mark.m or "")) or (mark.m or ""),
        file = file,
        pos = { line, 0 },
        value = { file = file, lnum = line },
      }
    end
  end
  table.sort(items, function(a, b)
    if a.file ~= b.file then return a.file < b.file end
    return a.pos[1] < b.pos[1]
  end)
  return items
end

function M.project_root()
  local markers = { ".git", ".hg", ".svn", "package.json", "Cargo.toml", "pyproject.toml", "Makefile" }
  return realpath(vim.fs.root(0, markers) or (vim.uv or vim.loop).cwd())
end

function M.project_items()
  local root = M.project_root()
  if not root then return M.items() end
  root = vim.fs.normalize(root)
  return filter(M.items(), function(item)
    local file = vim.fs.normalize(item.file)
    return file == root or vim.startswith(file, root .. "/")
  end)
end

function M.file_items()
  local current = realpath(vim.api.nvim_buf_get_name(0))
  if not current then return {} end
  return filter(M.items(), function(item) return item.file == current end)
end

local function delete_mark(picker, item)
  if not item then return end
  require("bookmarks").bookmark_del(item.value.file, item.value.lnum)
  picker:find()
end

function M.pick(items, scope)
  if #items == 0 then
    vim.notify("No bookmarks in the current " .. scope, vim.log.levels.INFO, { title = "bookmarks" })
    return
  end
  require("snacks").picker.pick {
    title = "Bookmarks (" .. scope .. ")",
    items = items,
    format = "file",
    preview = "file",
    confirm = function(picker, item)
      picker:close()
      if not item then return end
      vim.cmd.edit(vim.fn.fnameescape(item.file))
      vim.api.nvim_win_set_cursor(0, { item.pos[1], item.pos[2] or 0 })
    end,
    actions = { delete_mark = delete_mark },
    win = {
      input = {
        keys = {
          ["<C-d>"] = { "delete_mark", mode = { "n", "i" }, desc = "Delete bookmark" },
        },
      },
    },
  }
end

function M.pick_project() M.pick(M.project_items(), "project") end

function M.pick_file() M.pick(M.file_items(), "file") end

return M
