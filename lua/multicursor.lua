-- 逐个添加/移除相同文本的 multicursor（类似 VS Code Ctrl+D）。
-- 映射：Visual 模式 <C-n> 添加下一个匹配，<C-p> 移除最后一个已添加的匹配。
-- 依赖 Neovim 内置 multicursor（nvim.multicursor extmark 命名空间）。

local M = {}

local ns = vim.api.nvim_create_namespace "nvim.multicursor"
local states = {}

local function pos_key(row, col)
  return row .. ":" .. col
end

local function literal_pattern(text)
  -- \C 区分大小写，\V 其余字符全部按字面量匹配
  return "\\C\\V" .. text:gsub("\\", "\\\\")
end

local function current_selection()
  if vim.fn.mode() ~= "v" then return nil end
  local v = vim.fn.getpos "v"
  local c = vim.fn.getpos "."
  local lines = vim.fn.getregion(v, c, { type = "v" })
  if #lines ~= 1 then return nil end
  local text = lines[1]
  if text == "" then return nil end
  local start_row, start_col
  if v[2] < c[2] or (v[2] == c[2] and v[3] <= c[3]) then
    start_row, start_col = v[2], v[3]
  else
    start_row, start_col = c[2], c[3]
  end
  return {
    row = start_row - 1,
    col = start_col - 1,
    text = text,
    chars = vim.fn.strchars(text),
  }
end

local function next_unselected_match(bufnr, state)
  local wrap_candidate
  for _, m in ipairs(vim.fn.matchbufline(bufnr, state.pattern, 1, "$")) do
    local row, col = m.lnum - 1, m.byteidx
    if not state.selected[pos_key(row, col)] then
      local candidate = { row = row, col = col }
      if row > state.last.row or (row == state.last.row and col > state.last.col) then
        return candidate
      end
      wrap_candidate = wrap_candidate or candidate
    end
  end
  return wrap_candidate
end

local function clear_own_cursors(bufnr, state)
  for _, item in ipairs(state.added) do
    pcall(vim.api.nvim_buf_del_extmark, bufnr, ns, item.id)
  end
end

local function rearm_visual(sel, state)
  local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
  vim.cmd("normal! " .. esc)
  vim.api.nvim_win_set_cursor(0, { state.primary.row + 1, state.primary.col })
  -- 重新进入 Visual 模式，让接下来的 c/x 等操作按每个光标重放选区。
  -- 末尾的 o 把 cursor 留在选区起点，避免 cascade 重放选区时把其他 cursor 推到匹配末尾。
  local keys = sel.chars > 1 and ("v" .. (sel.chars - 1) .. "lo") or "v"
  vim.api.nvim_feedkeys(keys, "ni", false)
end

local function reset_last(state)
  local prev = state.added[#state.added]
  if prev then
    state.last = { row = prev.row, col = prev.col }
  else
    state.last = { row = state.primary.row, col = state.primary.col }
  end
end

function M.add_next()
  -- multicursor cascade 会在每个 cursor 上重放映射，drop-in helper 不是幂等操作，
  -- 只在主 cursor 的真实按键输入时执行。
  if vim.v.cascading then return end

  local buf = vim.api.nvim_get_current_buf()
  local sel = current_selection()
  if not sel then
    vim.notify("Select a single-line characterwise range first", vim.log.levels.WARN, { title = "Multicursor" })
    return
  end

  local primary_key = pos_key(sel.row, sel.col)
  local state = states[buf]
  local active = #vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, { limit = 1 }) > 0
  if not state or not active or state.text ~= sel.text or state.primary.key ~= primary_key then
    if state then clear_own_cursors(buf, state) end
    state = {
      text = sel.text,
      pattern = literal_pattern(sel.text),
      primary = { key = primary_key, row = sel.row, col = sel.col },
      last = { row = sel.row, col = sel.col },
      selected = { [primary_key] = true },
      added = {},
      no_more_notified = false,
    }
    states[buf] = state
  end

  local next_pos = next_unselected_match(buf, state)
  if not next_pos then
    if not state.no_more_notified then
      vim.notify("No more matches", vim.log.levels.INFO, { title = "Multicursor" })
      state.no_more_notified = true
    end
    return
  end

  local key = pos_key(next_pos.row, next_pos.col)
  local id = vim.api.nvim_buf_set_extmark(buf, ns, next_pos.row, next_pos.col, {})
  state.added[#state.added + 1] = { id = id, row = next_pos.row, col = next_pos.col, key = key }
  state.selected[key] = true
  state.last = next_pos
  state.no_more_notified = false
  rearm_visual(sel, state)
end

function M.remove_last()
  if vim.v.cascading then return end

  local buf = vim.api.nvim_get_current_buf()
  local state = states[buf]
  if not state or #state.added == 0 then return end
  local sel = current_selection()
  if not sel then return end
  local primary_key = pos_key(sel.row, sel.col)
  if state.primary.key ~= primary_key or state.text ~= sel.text then return end

  local item = table.remove(state.added)
  pcall(vim.api.nvim_buf_del_extmark, buf, ns, item.id)
  state.selected[item.key] = nil
  state.no_more_notified = false
  reset_last(state)
end

return M
