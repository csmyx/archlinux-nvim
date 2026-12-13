-- 当前文件内搜索：把全部匹配写入 quickfix，并在底部打开列表。
-- 焦点保持在编辑窗口并落到真实匹配位置，而不是停在 quickfix 分屏里。
--
-- 使用内置的 matchbufline()，不依赖 ripgrep/fff/snacks，因此不会产生
-- 额外的分屏或浮动窗口。模式按 Vim 正则解析，大小写跟随
-- 'ignorecase' / 'smartcase'。每行出现的所有匹配都会被收集。

local M = {}

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "Search in file" })
end

-- matchbufline() 只遵循 'ignorecase'，不处理 'smartcase'。
-- 这里按 Vim 的搜索习惯补一个 \C：模式里出现大写字母时强制区分大小写。
local function apply_smartcase(pattern)
  if not (vim.o.ignorecase and vim.o.smartcase) then return pattern end
  if pattern:find "\\[cC]" then return pattern end -- 用户已显式指定大小写
  if pattern:find "%u" then return "\\C" .. pattern end
  return pattern
end

--- 在指定缓冲区中搜索并把结果放进 quickfix
---@param bufnr integer 目标缓冲区
---@param pattern string Vim 正则
---@param win integer 编辑窗口，搜索结束后焦点回到这里
function M.search(bufnr, pattern, win)
  -- 空模式在 Vim 里表示“上一次搜索”，这里不沿用，直接忽略。
  if pattern == "" then return end

  local ok, matches = pcall(vim.fn.matchbufline, bufnr, apply_smartcase(pattern), 1, "$")
  if not ok then
    notify(("Invalid pattern: %s"):format(pattern), vim.log.levels.ERROR)
    return
  end
  if #matches == 0 then
    notify(("No matches for /%s/"):format(pattern), vim.log.levels.WARN)
    return
  end

  local items = {}
  for _, m in ipairs(matches) do
    items[#items + 1] = {
      bufnr = bufnr,
      lnum = m.lnum, -- 1-based
      col = m.byteidx + 1, -- matchbufline 给的是 0-based 字节偏移
      -- matchbufline 的 text 只是匹配到的子串，这里改成整行内容，
      -- 便于在 quickfix 里直接看清上下文。
      text = vim.fn.getbufline(bufnr, m.lnum)[1] or m.text,
    }
  end

  local filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":t")
  vim.fn.setqflist({}, " ", {
    title = ("Search /%s/ in %s"):format(pattern, filename),
    items = items,
  })

  -- 从光标之后的第一个匹配开始；后面没有匹配就回到开头（类似 / 的行为）
  local start_idx = 1
  if win and vim.api.nvim_win_is_valid(win) then
    local cur = vim.api.nvim_win_get_cursor(win)
    for i, it in ipairs(items) do
      if it.lnum > cur[1] or (it.lnum == cur[1] and it.col - 1 >= cur[2]) then
        start_idx = i
        break
      end
    end
  end

  -- 放在屏幕底部，避免覆盖当前编辑窗口的布局
  vim.cmd "botright copen"

  -- copen 会把焦点切到 quickfix 窗口，这里交还给编辑窗口，
  -- 再用 cc 跳到匹配的真实位置（:cc 在当前窗口内定位）。
  if win and vim.api.nvim_win_is_valid(win) then vim.api.nvim_set_current_win(win) end
  vim.cmd("cc " .. start_idx)
  vim.cmd "normal! zz"
end

--- 弹出输入框，对当前文件进行搜索
function M.run()
  local bufnr = vim.api.nvim_get_current_buf()
  if vim.bo[bufnr].buftype == "quickfix" then return end

  local win = vim.api.nvim_get_current_win()
  vim.ui.input({ prompt = "Search in file: " }, function(input)
    if input and input ~= "" then M.search(bufnr, input, win) end
  end)
end

return M
