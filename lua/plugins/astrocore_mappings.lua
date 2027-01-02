-- 全局（跨文件）循环引用跳转：首次按键将 LSP references 收集进 quickfix，之后在列表内循环
local refs_pending = false

local ref_hl_ns = vim.api.nvim_create_namespace "lsp_reference_highlights"
local ref_hl_augroup = vim.api.nvim_create_augroup("lsp_reference_highlights", { clear = true })

local function clear_ref_highlights()
  vim.api.nvim_clear_autocmds { group = ref_hl_augroup }
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_valid(buf) then vim.api.nvim_buf_clear_namespace(buf, ref_hl_ns, 0, -1) end
  end
end

local function highlight_ref_items(items)
  for _, item in ipairs(items) do
    local bufnr = item.filename and vim.fn.bufnr(item.filename) or -1
    if bufnr ~= -1 and vim.api.nvim_buf_is_loaded(bufnr) and item.lnum and item.col then
      pcall(vim.api.nvim_buf_set_extmark, bufnr, ref_hl_ns, item.lnum - 1, item.col - 1, {
        end_row = (item.end_lnum or item.lnum) - 1,
        end_col = (item.end_col or item.col + 1) - 1,
        hl_group = "LspReferenceRead",
        priority = 200,
      })
    end
  end
  local qfwin = vim.api.nvim_get_current_win()
  if vim.bo[vim.api.nvim_win_get_buf(qfwin)].filetype == "qf" then
    vim.api.nvim_create_autocmd("WinClosed", {
      group = ref_hl_augroup,
      pattern = tostring(qfwin),
      once = true,
      callback = clear_ref_highlights,
    })
  end
end

local function lsp_references_highlight()
  clear_ref_highlights()
  vim.lsp.buf.references(nil, {
    on_list = function(list)
      vim.fn.setqflist({}, " ", list)
      vim.cmd "botright copen"
      highlight_ref_items(list.items)
    end,
  })
end

local function global_ref_jump(dir)
  local count = vim.v.count1
  local win = vim.api.nvim_get_current_win()
  local function jump_to(idx)
    vim.api.nvim_set_current_win(win)
    vim.cmd("cc" .. idx)
  end
  local qf = vim.fn.getqflist { idx = 0, size = 0, title = 0 }
  local is_refs = qf.title and qf.title:find("References", 1, true)
  if is_refs and qf.size > 0 then
    local cur = qf.idx or 0
    jump_to((((cur + dir * count - 1) % qf.size) + 1))
  elseif not refs_pending then
    refs_pending = true
    vim.lsp.buf.references(nil, {
      on_list = function(list)
        refs_pending = false
        vim.fn.setqflist({}, " ", list)
        vim.cmd "botright copen"
        highlight_ref_items(list.items)
        local size = #list.items
        local idx = dir > 0 and math.min(count, size) or math.max(size - count + 1, 1)
        jump_to(idx)
      end,
    })
  end
end

-- 当前文件内循环引用跳转：按键时按需查询 LSP documentHighlight，不依赖 snacks.words 的自动高亮
local function buffer_ref_jump(dir)
  local count = vim.v.count1
  local win = vim.api.nvim_get_current_win()
  local bufnr = vim.api.nvim_win_get_buf(win)
  local clients = vim.lsp.get_clients { bufnr = bufnr, method = "textDocument/documentHighlight" }
  if #clients == 0 then return end
  vim.lsp.buf_request_all(bufnr, "textDocument/documentHighlight", function(client)
    return vim.lsp.util.make_position_params(win, client.offset_encoding)
  end, function(results)
    if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= bufnr then return end
    local ranges = {}
    for client_id, res in pairs(results) do
      local client = vim.lsp.get_client_by_id(client_id)
      if client and vim.islist(res.result) then
        for _, highlight in ipairs(res.result) do
          local r = vim.range.lsp(bufnr, highlight.range, client.offset_encoding)
          ranges[#ranges + 1] = { r.start_row + 1, r.start_col, r.end_row + 1, r.end_col }
        end
      end
    end
    if #ranges == 0 then return end
    table.sort(ranges, function(a, b)
      if a[1] ~= b[1] then return a[1] < b[1] end
      return a[2] < b[2]
    end)
    local cursor = vim.api.nvim_win_get_cursor(win)
    local idx
    for i, r in ipairs(ranges) do
      local row, col = cursor[1], cursor[2]
      local after_start = row > r[1] or (row == r[1] and col >= r[2])
      local before_end = row < r[3] or (row == r[3] and col < r[4])
      if after_start and before_end then
        idx = i
        break
      end
    end
    if not idx then return end
    local target = ranges[((idx - 1 + dir * count) % #ranges) + 1]
    vim.api.nvim_win_set_cursor(win, { target[1], target[2] })
  end)
end

-- quickfix 循环跳转（覆盖 nvim 内置 ]q/[q 到末尾报 E553 的行为）
local function quickfix_jump(dir)
  local qf = vim.fn.getqflist { idx = 0, size = 0 }
  if not qf or qf.size == 0 then
    vim.notify("Quickfix list is empty", vim.log.levels.WARN, { title = "Quickfix" })
    return
  end
  vim.cmd("cc" .. (((qf.idx or 0) + dir * vim.v.count1 - 1) % qf.size + 1))
end

local function multicursor_to_quickfix()
  local bufnr = vim.api.nvim_get_current_buf()
  local ns = vim.api.nvim_create_namespace "nvim.multicursor"
  local marks = vim.api.nvim_buf_get_extmarks(bufnr, ns, 0, -1, {})
  if #marks == 0 then
    vim.notify("No multicursor positions", vim.log.levels.WARN, { title = "Quickfix" })
    return
  end
  local items = {}
  for _, mark in ipairs(marks) do
    local lnum = mark[2] + 1
    items[#items + 1] = {
      bufnr = bufnr,
      lnum = lnum,
      col = mark[3] + 1,
      text = vim.api.nvim_buf_get_lines(bufnr, lnum - 1, lnum, false)[1],
    }
  end
  local win = vim.api.nvim_get_current_win()
  vim.fn.setqflist({}, " ", { title = "Multicursor positions", items = items })
  vim.cmd "botright copen"
  if vim.api.nvim_win_is_valid(win) then vim.api.nvim_set_current_win(win) end
end

-- 查找本机 Chrome 可执行文件：WSL 下 vim.ui.open 会退回 explorer.exe，把 URL 当文件路径打开
local function chrome_cmd()
  local candidates
  if vim.fn.has "win32" == 1 then
    candidates = {
      vim.fn.exepath "chrome.exe",
      "C:/Program Files/Google/Chrome/Application/chrome.exe",
      "C:/Program Files (x86)/Google/Chrome/Application/chrome.exe",
      (vim.env.LOCALAPPDATA or "") .. "/Google/Chrome/Application/chrome.exe",
    }
  elseif vim.fn.has "wsl" == 1 then
    candidates = { "/mnt/c/Program Files/Google/Chrome/Application/chrome.exe" }
  else
    candidates = { "google-chrome", "google-chrome-stable", "chromium", "chromium-browser" }
  end
  for _, candidate in ipairs(candidates) do
    if candidate ~= "" and vim.fn.executable(candidate) == 1 then return { candidate } end
  end
end

local function open_gx_target(target)
  if target == "" then return end
  if target:match "^https?://" then
    local cmd = chrome_cmd()
    if cmd then
      vim.ui.open(target, { cmd = cmd })
      return
    end
  end
  vim.ui.open(target)
end

local function open_gx_normal()
  for _, target in ipairs(require("vim.ui")._get_urls()) do
    open_gx_target(target)
  end
end

local function open_gx_visual()
  local lines = vim.fn.getregion(vim.fn.getpos ".", vim.fn.getpos "v", { type = vim.fn.mode() })
  open_gx_target(table.concat(vim.iter(lines):map(vim.trim):totable()))
end

local function has_diff_on_line(lnum)
  if vim.fn.diff_filler(lnum) > 0 then return true end
  local line = vim.fn.getline(lnum)
  for col = 1, #line do
    if vim.fn.diff_hlID(lnum, col) ~= 0 then return true end
  end
  return false
end

local function diff_chunk_step(dir)
  local before = vim.api.nvim_win_get_cursor(0)[1]
  vim.cmd("normal! " .. (dir > 0 and "]c" or "[c"))
  if vim.api.nvim_win_get_cursor(0)[1] ~= before then return end
  if dir > 0 then
    if has_diff_on_line(1) then
      vim.cmd "normal! gg"
    else
      vim.cmd "normal! gg]c"
    end
  else
    local last = vim.api.nvim_buf_line_count(0)
    if has_diff_on_line(last) then
      vim.cmd "normal! G"
    else
      vim.cmd "normal! G[c"
    end
  end
end

local function jump_chunk(dir)
  if vim.wo.diff then
    for _ = 1, vim.v.count1 do
      diff_chunk_step(dir)
    end
  else
    require("gitsigns").nav_hunk(dir > 0 and "next" or "prev", { wrap = true })
  end
end

if vim.g.jump_quiet == nil then vim.g.jump_quiet = false end

local function show_vim_error(err)
  local msg = tostring(err):match "(E%d+:[^\n]*)" or tostring(err)
  vim.api.nvim_echo({ { msg, "ErrorMsg" } }, true, {})
end

local function jump_quiet_motion(key)
  return function()
    local count = vim.v.count
    local motion = (count > 0 and tostring(count) or "") .. key
    local cmd = (vim.g.jump_quiet and "keepjumps normal! " or "normal! ") .. motion
    local ok, err = pcall(vim.cmd, cmd)
    if not ok then show_vim_error(err) end
  end
end

local function toggle_jump_quiet()
  vim.g.jump_quiet = not vim.g.jump_quiet
  vim.notify(
    "Jumplist quiet mode: " .. (vim.g.jump_quiet and "ON" or "OFF"),
    vim.log.levels.INFO,
    { title = "Jumplist" }
  )
end

local jump_marks = {}

local function jump_entry_eq(a, b)
  return a.bufnr == b.bufnr and a.lnum == b.lnum and (a.col or 0) == (b.col or 0)
end

local function mark_jumplist()
  local win = vim.api.nvim_get_current_win()
  local jumps = vim.fn.getjumplist(win)
  local list, idx = jumps[1], jumps[2]
  local base = {}
  for i = 1, idx do
    local entry = list[i]
    base[#base + 1] = {
      bufnr = entry.bufnr,
      lnum = entry.lnum,
      col = entry.col or 0,
    }
  end
  local cursor = vim.api.nvim_win_get_cursor(win)
  local mark = {
    bufnr = vim.api.nvim_get_current_buf(),
    lnum = cursor[1],
    col = cursor[2],
  }
  base[#base + 1] = mark
  jump_marks[win] = { base = base, mark = mark }
  vim.cmd "normal! m'"
  vim.notify("Jumplist mark set", vim.log.levels.INFO, { title = "Jumplist" })
end

local function drop_forward_jumps()
  if not vim.o.jumpoptions:find("stack", 1, true) then
    vim.notify(
      "Dropping forward jumps requires jumpoptions to include 'stack'",
      vim.log.levels.WARN,
      { title = "Jumplist" }
    )
    return
  end
  local win = vim.api.nvim_get_current_win()
  jump_marks[win] = nil
  local cursor = vim.api.nvim_win_get_cursor(win)
  local ok, err = pcall(function()
    vim.cmd("silent noautocmd normal! " .. cursor[1] .. "G")
    vim.api.nvim_win_set_cursor(win, cursor)
  end)
  if not ok then
    vim.notify("Failed to drop forward jumps: " .. tostring(err), vim.log.levels.ERROR, { title = "Jumplist" })
  end
end

local function clear_all_jumps()
  jump_marks[vim.api.nvim_get_current_win()] = nil
  vim.cmd "clearjumps"
end

local function reduce_to_mark()
  local win = vim.api.nvim_get_current_win()
  local data = jump_marks[win]
  jump_marks[win] = nil

  local function jump_to_mark_pos(mark)
    if not mark or not vim.api.nvim_buf_is_valid(mark.bufnr) then return false end
    if vim.api.nvim_win_get_buf(win) ~= mark.bufnr then
      vim.api.nvim_win_set_buf(win, mark.bufnr)
    end
    if mark.lnum < 1 or mark.lnum > vim.api.nvim_buf_line_count(mark.bufnr) then return false end
    vim.api.nvim_win_set_cursor(win, { mark.lnum, mark.col })
    return true
  end

  local function fallback(msg)
    vim.cmd "clearjumps"
    if data then jump_to_mark_pos(data.mark) end
    vim.notify(msg, vim.log.levels.WARN, { title = "Jumplist" })
  end

  if not data then return fallback("No jump mark; cleared entire jumplist") end
  local mark = data.mark
  if not vim.o.jumpoptions:find("stack", 1, true) then
    return fallback("jumpoptions must include 'stack'; cleared entire jumplist")
  end

  local jumps = vim.fn.getjumplist(win)
  local list, idx = jumps[1], jumps[2]
  local base = data.base
  local prefix = {}
  for i = 1, #base - 1 do prefix[i] = base[i] end
  local prefix_len = #prefix

  local function prefix_matches(entries, want, count)
    if #entries < count then return false end
    for i = 1, count do
      if not jump_entry_eq(entries[i], want[i]) then return false end
    end
    return true
  end

  -- 1) mark 之后还没有新跳转：list 就是 mark 之前的记录
  if #list == prefix_len and prefix_matches(list, prefix, prefix_len) then
    jump_to_mark_pos(mark)
    vim.notify("Reduced to mark (no jumps after mark)", vim.log.levels.INFO, { title = "Jumplist" })
    return
  end

  local ctrl_o = vim.api.nvim_replace_termcodes("<C-o>", true, false, true)
  local ok, err

  -- 2) mark 已被记录进 jumplist（list 以 base = prefix + mark 开头）
  if prefix_matches(list, base, #base) then
    local target_idx = #base - 1
    local steps = idx - target_idx
    if steps < 0 then return fallback("Jump mark is ahead of current position; cleared entire jumplist") end
    ok, err = pcall(function()
      for _ = 1, steps do
        vim.cmd("silent noautocmd normal! " .. ctrl_o)
      end
      if not jump_to_mark_pos(mark) then error "mark buffer is no longer valid" end
      vim.cmd("silent noautocmd normal! " .. mark.lnum .. "G")
      vim.api.nvim_win_set_cursor(win, { mark.lnum, mark.col })
    end)
  else
    -- 3) mark 之后先移动再跳转：mark 未作为 entry 出现，list 以 prefix 开头
    if prefix_len == 0 then
      vim.cmd "clearjumps"
      jump_to_mark_pos(mark)
      vim.notify("Reduced jumplist to mark", vim.log.levels.INFO, { title = "Jumplist" })
      return
    end
    if not prefix_matches(list, prefix, prefix_len) then
      return fallback("Jump mark expired; cleared entire jumplist")
    end
    local target_idx = prefix_len - 1
    local steps = idx - target_idx
    if steps < 0 then return fallback("Jump mark is ahead of current position; cleared entire jumplist") end
    ok, err = pcall(function()
      for _ = 1, steps do
        vim.cmd("silent noautocmd normal! " .. ctrl_o)
      end
      if vim.api.nvim_get_current_buf() ~= mark.bufnr then
        if not vim.api.nvim_buf_is_valid(mark.bufnr) then error "mark buffer is no longer valid" end
        vim.cmd("silent noautocmd buffer " .. mark.bufnr)
      else
        vim.cmd("silent noautocmd normal! " .. mark.lnum .. "G")
      end
      vim.api.nvim_win_set_cursor(win, { mark.lnum, mark.col })
    end)
  end

  if not ok then return fallback("Failed to reduce jumplist: " .. tostring(err)) end
  local final_list = vim.fn.getjumplist(win)[1]
  if #final_list ~= prefix_len or not prefix_matches(final_list, prefix, prefix_len) then
    return fallback("Jumplist changed unexpectedly; cleared entire jumplist")
  end
  vim.notify("Reduced jumplist to mark", vim.log.levels.INFO, { title = "Jumplist" })
end

local function jumps_item(entry, label, target)
  local buf = entry.bufnr
  if buf and not vim.api.nvim_buf_is_valid(buf) then buf = nil end
  local file = entry.filename or (buf and vim.api.nvim_buf_get_name(buf)) or ""
  if not buf and file == "" then return nil end
  local line
  if buf and vim.api.nvim_buf_is_loaded(buf) then
    line = vim.api.nvim_buf_get_lines(buf, entry.lnum - 1, entry.lnum, false)[1]
  end
  return {
    label = label,
    buf = buf,
    file = file,
    line = line,
    text = table.concat({ label, file, line or "" }, " "),
    pos = entry.lnum and entry.lnum > 0 and { entry.lnum, entry.col or 0 } or nil,
    target = target,
  }
end

local function jumplist_label(num, is_current, is_mark)
  local markers = ""
  if is_current then markers = markers .. "●" end
  if is_mark then markers = markers .. "◆" end
  local text = type(num) == "number" and ("%2d"):format(num) or tostring(num)
  if markers == "" then return text end
  return markers .. " " .. text
end

local function jumplist_confirm(picker, item)
  local win = picker.main
  picker:close()
  if not item or not item.target then return end
  if not win or not vim.api.nvim_win_is_valid(win) then return end
  vim.api.nvim_set_current_win(win)

  local target = item.target
  if target.kind == "mark" then
    reduce_to_mark()
    return
  end
  if target.kind == "current" then return end

  local jumps = vim.fn.getjumplist(win)
  local list, idx = jumps[1], jumps[2]
  local target_idx = target.index
  if target_idx < 0 or target_idx >= #list then return end
  local diff = idx - target_idx
  if diff == 0 then return end
  local ok, err = pcall(function()
    if diff > 0 then
      local ctrl_o = vim.api.nvim_replace_termcodes("<C-o>", true, false, true)
      for _ = 1, diff do
        vim.cmd("silent noautocmd normal! " .. ctrl_o)
      end
    else
      local ctrl_i = vim.api.nvim_replace_termcodes("<C-i>", true, false, true)
      for _ = 1, -diff do
        vim.api.nvim_feedkeys(ctrl_i, "nx", false)
      end
    end
  end)
  if not ok then
    vim.notify("Failed to move in jumplist: " .. tostring(err), vim.log.levels.ERROR, { title = "Jumplist" })
  end
end

local function jumplist_picker()
  require("snacks").picker.pick {
    source = "jumplist",
    title = "Jumplist  ● current  ◆ mark",
    format = "file",
    main = { current = true },
    confirm = jumplist_confirm,
    finder = function()
      local win = vim.api.nvim_get_current_win()
      local jumps = vim.fn.getjumplist(win)
      local list, idx = jumps[1], jumps[2]
      local data = jump_marks[win]
      local mark = data and data.mark
      local prefix_len = data and (#data.base - 1) or nil
      local items = {}
      local current_entry

      if idx >= #list then
        local cursor = vim.api.nvim_win_get_cursor(win)
        current_entry = {
          bufnr = vim.api.nvim_get_current_buf(),
          lnum = cursor[1],
          col = cursor[2],
        }
        local is_mark = mark ~= nil and jump_entry_eq(current_entry, mark)
        local item = jumps_item(current_entry, jumplist_label(0, true, is_mark), { kind = "current" })
        if item then items[#items + 1] = item end
      end

      local mark_in_list = false
      if mark then
        if idx >= #list and current_entry and jump_entry_eq(current_entry, mark) then
          mark_in_list = true
        else
          for i = 1, #list do
            if jump_entry_eq(list[i], mark) then
              mark_in_list = true
              break
            end
          end
        end
      end

      local mark_inserted = false
      local function add_mark_item()
        if mark_inserted or not mark then return end
        local item = jumps_item(mark, jumplist_label("M", false, true), { kind = "mark" })
        if item then items[#items + 1] = item end
        mark_inserted = true
      end

      for i = #list, 1, -1 do
        if mark and not mark_in_list and prefix_len and i == prefix_len and not mark_inserted then
          add_mark_item()
        end
        local entry = list[i]
        local is_current = idx < #list and i == idx + 1
        local is_mark = mark ~= nil and jump_entry_eq(entry, mark)
        local item = jumps_item(
          entry,
          jumplist_label(#list - i + 1, is_current, is_mark),
          { kind = "entry", index = i - 1 }
        )
        if item then items[#items + 1] = item end
      end
      if mark and not mark_in_list and not mark_inserted then add_mark_item() end
      return items
    end,
  }
end

local ts_sibling_targets = {
  next = true,
  prev = true,
  extend_next = true,
  extend_prev = true,
}

local function ts_selection_step(target)
  local count = vim.v.count1
  local parser = vim.treesitter.get_parser(nil, nil, { error = false })
  local mode = vim.fn.mode()
  local in_visual = mode == "v" or mode == "V" or mode == "\22"

  if ts_sibling_targets[target] then
    if not parser then return end
    if not in_visual then
      vim.cmd "normal! v"
      vim.treesitter.select "parent"
    end
    vim.treesitter.select(target, count)
    return
  end

  if not in_visual then
    if target == "child" then return end
    vim.cmd "normal! v"
  end
  if parser then
    vim.treesitter.select(target, count)
  elseif target == "parent" then
    vim.lsp.buf.selection_range(count)
  elseif target == "child" then
    vim.lsp.buf.selection_range(-count)
  end
end

local function changelist_picker()
  require("snacks").picker.pick {
    source = "changelist",
    title = "Change list",
    format = "file",
    main = { current = true },
    finder = function()
      local buf = vim.api.nvim_get_current_buf()
      local file = vim.api.nvim_buf_get_name(buf)
      local changes = vim.fn.getchangelist(buf)[1] or {}
      local items = {}
      for i = #changes, 1, -1 do
        local change = changes[i]
        local line = vim.api.nvim_buf_get_lines(buf, change.lnum - 1, change.lnum, false)[1]
        items[#items + 1] = {
          label = tostring(i),
          buf = buf,
          file = file,
          line = line,
          text = table.concat({ tostring(i), file, line or "" }, " "),
          pos = { change.lnum, change.col },
        }
      end
      return items
    end,
  }
end

return {
  {
    "AstroNvim/astrocore",
    ---@type AstroCoreOpts
    opts = {
      -- NOTE: keycodes follow the casing in the vimdocs. For example, `<Leader>` must be capitalized
      mappings = {
        -- first key is the mode
        n = {
          -- second key is the lefthand side of the map
          -- 禁用 AstroNvim 默认的 Ctrl+Q 强制退出，防止误触
          ["<C-Q>"] = false,

          ["<Leader>m"] = { desc = "Bookmarks" },

          -- 当前文件内搜索：匹配项进 quickfix（底部打开），焦点留在真实匹配处
          ["<Leader>f/"] = {
            function() require("current_file_search").run() end,
            desc = "Search in current file (quickfix)",
          },
          ["<Leader>fj"] = {
            function() jumplist_picker() end,
            desc = "Search jumplist",
          },
          ["<Leader>fe"] = {
            function() changelist_picker() end,
            desc = "Find change list",
          },
          -- jumplist：o=older, i=newer, l=list, c=clear, r=reduce/drop forward, m=mark, M=reduce to mark
          ["<Leader>j"] = { desc = "Jumplist" },
          ["<Leader>jo"] = { "<C-o>", desc = "Jump to Older history" },
          ["<Leader>ji"] = { "<C-i>", desc = "Jump to newer history" },
          ["<Leader>jl"] = {
            function() jumplist_picker() end,
            desc = "List jumplist",
          },
          ["<Leader>jc"] = {
            function() clear_all_jumps() end,
            desc = "Clear entire jumplist",
          },
          ["<Leader>jr"] = {
            function() drop_forward_jumps() end,
            desc = "Reduce jumplist to current checkpoint",
          },
          ["<Leader>jm"] = {
            function() mark_jumplist() end,
            desc = "Mark jumplist checkpoint",
          },
          ["<Leader>jM"] = {
            function() reduce_to_mark() end,
            desc = "Reduce jumplist to Mark checkpoint",
          },
          ["<Leader>jt"] = {
            function() toggle_jump_quiet() end,
            desc = "Toggle jumplist quiet mode",
          },
          -- quiet mode (默认关闭)：开启后以下高频噪声键不写入 jumplist
          ["n"] = { jump_quiet_motion "n", desc = "Next search match" },
          ["N"] = { jump_quiet_motion "N", desc = "Previous search match" },
          ["*"] = { jump_quiet_motion "*", desc = "Search word under cursor" },
          ["#"] = { jump_quiet_motion "#", desc = "Search word under cursor backward" },
          ["gg"] = { jump_quiet_motion "gg", desc = "Go to first line" },
          ["G"] = { jump_quiet_motion "G", desc = "Go to last line" },
          ["H"] = { jump_quiet_motion "H", desc = "Go to top of screen" },
          ["M"] = { jump_quiet_motion "M", desc = "Go to middle of screen" },
          ["L"] = { jump_quiet_motion "L", desc = "Go to bottom of screen" },
          ["<Leader>xm"] = {
            function() multicursor_to_quickfix() end,
            desc = "Multicursor positions to quickfix",
          },
          -- 跳到库文件后，以该文件目录为根重新打开目录树（临时浏览库代码）
          ["<Leader>E"] = {
            "<Cmd>Neotree reveal_force_cwd<CR>",
            desc = "Reveal force cwd in explorer",
          },

          ["<Leader>k"] = { desc = "More Keymaps" },
          -- 禁用单按 q 开始宏录制，宏操作改到 qm/qM 前缀；
          -- 显式恢复 q=、q:、q/、q? 这些 q 开头的内置命令，
          -- 录制中按 q 仍然用于结束录制。
          ["q"] = {
            function() return vim.fn.reg_recording() ~= "" and "q" or "" end,
            expr = true,
            desc = "Stop macro recording (disabled otherwise)",
          },
          ["q="] = { "q=", desc = "Toggle multicursor follow mode" },
          ["q:"] = { "q:", desc = "Command-line window" },
          ["q/"] = { "q/", desc = "Search history" },
          ["q?"] = { "q?", desc = "Search history (backward)" },
          ["qm"] = { "q", desc = "Record macro (then register)" },
          ["qM"] = { "@", desc = "Execute macro (then register)" },
          ["<Leader>kr"] = { ":%s///gcI<Left><Left><Left><Left><Left>", desc = "vim replace pattern shortcut" },
          -- 当前屏幕每一行直接显示跳转标签，无需输入搜索字符
          ["<Leader>kl"] = {
            function()
              require("flash").jump({
                search = { mode = "search", max_length = 0 },
                label = { after = { 0, 0 } },
                pattern = "^",
              })
            end,
            desc = "Jump to visible line (flash labels)",
          },

          -- navigate buffer tabs
          ["]b"] = { function() require("astrocore.buffer").nav(vim.v.count1) end, desc = "Next buffer" },
          ["[b"] = { function() require("astrocore.buffer").nav(-vim.v.count1) end, desc = "Previous buffer" },

          -- Lowercase c always jumps multicursors; uppercase C always jumps chunks
          -- (Git hunks in normal buffers, diff hunks in diff views).
          ["]c"] = { "]C", desc = "Next multicursor" },
          ["[c"] = { "[C", desc = "Previous multicursor" },
          ["]C"] = { function() jump_chunk(1) end, desc = "Next chunk" },
          ["[C"] = { function() jump_chunk(-1) end, desc = "Previous chunk" },

          -- mappings seen under group name "Buffer"
          ["<Leader>bd"] = {
            function()
              require("astroui.status.heirline").buffer_picker(
                function(bufnr) require("astrocore.buffer").close(bufnr) end
              )
            end,
            desc = "Close buffer from tabline",
          },

          ["gh"] = { "^", desc = "go to head of line" },
          ["gl"] = { "$", desc = "go to tail of line" },
          ["gm"] = { "%", desc = "Jump to matching bracket" },
          ["<C-e>"] = { "4<C-e>", desc = "Scroll up 4 lines" },
          ["<C-y>"] = { "4<C-y>", desc = "Scroll down 4 lines" },
          ["zl"] = { "4zl", desc = "Scroll right 4 columns" },
          ["zh"] = { "4zh", desc = "Scroll left 4 columns" },
          ["<C-S-L>"] = { "4zl", desc = "Scroll right 4 columns" },
          ["<C-S-H>"] = { "4zh", desc = "Scroll left 4 columns" },
          ["<A-l>"] = { function() require("astrocore.buffer").nav(vim.v.count1) end, desc = "Next buffer" },
          ["<A-h>"] = { function() require("astrocore.buffer").nav(-vim.v.count1) end, desc = "Previous buffer" },

          -- 符号与预览：gr 前缀直接跳转，<Leader>l 前缀走 picker/peek 预览
          -- implementation 对应 gri / <Leader>li（与 grr / <Leader>lr 同构）
          ["gO"] = { "<Nop>", desc = "disabled (document symbols: use grs)" },
          ["<Leader>li"] = {
            function() require("snacks").picker.lsp_implementations() end,
            desc = "Search implementations",
          },
          ["<Leader>lI"] = {
            function() vim.cmd.checkhealth "vim.lsp" end,
            desc = "Lsp Information",
          },
          ["<Leader>ld"] = {
            function() require("lspeek").peek_definition() end,
            desc = "Peek definition",
          },
          ["<Leader>lt"] = {
            function() require("lspeek").peek_type_definition() end,
            desc = "Peek type definition",
          },
          -- <Leader>ld 改用 peek definition 后，诊断浮窗挪到 le
          ["<Leader>le"] = {
            function() vim.diagnostic.open_float() end,
            desc = "Hover diagnostics",
          },
          ["<Leader>ls"] = {
            function() require("snacks").picker.lsp_symbols() end,
            desc = "Search symbols",
          },
          ["<Leader>lS"] = {
            function() require("snacks").picker.lsp_workspace_symbols { live = true } end,
            desc = "Search workspace symbols",
          },
          ["<Leader>lo"] = { function() require("aerial").toggle() end, desc = "Symbols outline" },
          -- 调用链：incoming 查谁调用当前函数，outgoing 查当前函数调用了谁
          ["<Leader>lc"] = {
            function() require("tracegraph").open "incoming" end,
            desc = "Incoming calls (callers)",
          },
          ["<Leader>lC"] = {
            function() require("tracegraph").open "outgoing" end,
            desc = "Outgoing calls (callees)",
          },
          ["<Leader>o"] = false,

          -- 与 AstroNvim 默认互换：uz 切 zen mode，uZ 切颜色高亮
          ["<Leader>uz"] = {
            function() require("snacks").toggle.zen():toggle() end,
            desc = "Toggle zen mode",
          },
          ["<Leader>uZ"] = {
            function() vim.cmd.HighlightColors "Toggle" end,
            desc = "Toggle color highlight",
          },
          ["<Leader>uI"] = {
            function()
              vim.g.show_statusline_lsp_ai = not (vim.g.show_statusline_lsp_ai == true)
              vim.api.nvim_exec_autocmds("User", { pattern = "StatuslineToggle" })
              vim.cmd.redrawstatus()
            end,
            desc = "Toggle extra statusline info",
          },

          -- Save without triggering auto-format (one-shot, keeps the global/buffer auto-format toggles untouched)
          ["<Leader>W"] = {
            function()
              local prev_astrolsp, prev_conform = vim.b.autoformat, vim.b.disable_autoformat
              vim.b.autoformat = false
              vim.b.disable_autoformat = true
              vim.cmd.write()
              vim.b.autoformat = prev_astrolsp
              vim.b.disable_autoformat = prev_conform
            end,
            desc = "Save without format",
          },
          -- 禁用内置 K 键（keyword lookup，默认调 man），防止误触；改到 <Leader>kh
          ["K"] = { "<Nop>", desc = "disabled (was: keyword lookup/man)" },
          ["<Leader>kh"] = { "K", desc = "Man help for word under cursor" },
          -- LSP 引用：手动触发时在代码区高亮所有匹配项，并打开 quickfix
          ["grr"] = { function() lsp_references_highlight() end, desc = "LSP references (highlight)" },
          -- 当前文件内引用跳转（按需查询 documentHighlight，不再自动高亮）
          ["]r"] = { function() buffer_ref_jump(1) end, desc = "Next reference" },
          ["[r"] = { function() buffer_ref_jump(-1) end, desc = "Previous reference" },
          -- quickfix 循环跳转（覆盖 nvim 内置 ]q/[q 到末尾报 E553 的行为）
          ["]q"] = { function() quickfix_jump(1) end, desc = "Next quickfix" },
          ["[q"] = { function() quickfix_jump(-1) end, desc = "Previous quickfix" },
          -- Alt+]/Alt+[ 同 ]q/[q 的循环 quickfix 跳转
          ["<A-]>"] = { function() quickfix_jump(1) end, desc = "Next quickfix" },
          ["<A-[>"] = { function() quickfix_jump(-1) end, desc = "Previous quickfix" },
          -- Alt+n/p 同 ]r/[r 的循环引用跳转
          ["<A-n>"] = { function() buffer_ref_jump(1) end, desc = "Next reference" },
          ["<A-p>"] = { function() buffer_ref_jump(-1) end, desc = "Previous reference" },
          -- Alt+Left/Right 同 Ctrl-O/Ctrl-I（jumplist 后退/前进），便于映射鼠标侧键
          ["<A-Left>"] = { "<C-o>", desc = "Jump back (jumplist)" },
          ["<A-Right>"] = { "<C-i>", desc = "Jump forward (jumplist)" },
          -- 全局（跨文件）循环引用跳转
          ["]R"] = { function() global_ref_jump(1) end, desc = "Next reference (global)" },
          ["[R"] = { function() global_ref_jump(-1) end, desc = "Previous reference (global)" },
          ["<A-N>"] = { function() global_ref_jump(1) end, desc = "Next reference (global)" },
          ["<A-P>"] = { function() global_ref_jump(-1) end, desc = "Previous reference (global)" },
          -- 符号跳转使用 ]s/[s（覆盖内置的拼写错误跳转）
          ["]s"] = { function() require("aerial").next(vim.v.count1) end, desc = "Next symbol" },
          ["[s"] = { function() require("aerial").prev(vim.v.count1) end, desc = "Previous symbol" },
          -- 保留当前窗口，关闭其他所有窗口（:only）
          ["<A-q>"] = { "<C-w>o", desc = "Close all other windows" },
          -- URL 用 Chrome 打开，其他路径仍交给系统默认处理器
          ["gx"] = { function() open_gx_normal() end, desc = "Open URL in Chrome or path with system handler" },
          -- Alt+m/M 在 AST 容器节点（块/函数/类/结构体）间逐层向外/向内跳转，
          -- 无 tree-sitter parser 时回退到 vim 内置 ]}/[{ 括号跳转
          -- NOTE: never map <C-m>: it is the same keycode as <CR> (Enter)
          ["<A-m>"] = {
            function() require("container_jump").outward() end,
            desc = "Jump to enclosing container start",
          },
          ["<A-M>"] = {
            function() require("container_jump").inward() end,
            desc = "Jump inward (previous container position)",
          },
          -- Helix 风格 AST 选区扩展：Alt+o 向外扩一层
          ["<A-o>"] = {
            function() ts_selection_step "parent" end,
            desc = "Expand selection to parent node",
          },
          -- Alt+j/k 在兄弟节点间切换选区，Alt+J/K 把兄弟节点纳入选区
          ["<A-j>"] = {
            function() ts_selection_step "next" end,
            desc = "Select next sibling node",
          },
          ["<A-k>"] = {
            function() ts_selection_step "prev" end,
            desc = "Select previous sibling node",
          },
          ["<A-J>"] = {
            function() ts_selection_step "extend_next" end,
            desc = "Extend selection to next sibling node",
          },
          ["<A-K>"] = {
            function() ts_selection_step "extend_prev" end,
            desc = "Extend selection to previous sibling node",
          },
        },
        v = {
          ["gh"] = { "^", desc = "go to head of line" },
          ["gl"] = { "$", desc = "go to tail of line" },
          ["gm"] = { "%", desc = "Jump to matching bracket" },
          ["<C-e>"] = { "4<C-e>", desc = "Scroll up 4 lines" },
          ["<C-y>"] = { "4<C-y>", desc = "Scroll down 4 lines" },
          ["zl"] = { "4zl", desc = "Scroll right 4 columns" },
          ["zh"] = { "4zh", desc = "Scroll left 4 columns" },
          ["<C-S-L>"] = { "4zl", desc = "Scroll right 4 columns" },
          ["<C-S-H>"] = { "4zh", desc = "Scroll left 4 columns" },
          ["<A-l>"] = { function() require("astrocore.buffer").nav(vim.v.count1) end, desc = "Next buffer" },
          ["<A-h>"] = { function() require("astrocore.buffer").nav(-vim.v.count1) end, desc = "Previous buffer" },

          -- Swapped: <Leader>lS searches workspace symbols, <Leader>lo toggles the symbols outline
          ["<Leader>lS"] = {
            function() require("snacks").picker.lsp_workspace_symbols { live = true } end,
            desc = "Search workspace symbols",
          },
          ["<Leader>lo"] = { function() require("aerial").toggle() end, desc = "Symbols outline" },
          ["<Leader>o"] = false,
          ["K"] = { "<Nop>", desc = "disabled (was: keyword lookup/man)" },
          ["<Leader>k"] = { desc = "More Keymaps" },
          ["<Leader>kh"] = { "K", desc = "Man help for selected text" },
          ["<Leader>l"] = { desc = "Language Tools" },
        },
        x = {
          ["<C-n>"] = {
            function() require("multicursor").add_next() end,
            desc = "Add cursor at next matching occurrence",
          },
          ["<C-p>"] = {
            function() require("multicursor").remove_last() end,
            desc = "Remove last added matching cursor",
          },
          ["<Leader>g"] = { desc = "Git" },
          -- 选区替换：vim 进入命令行时会自动补上 '<,'> 范围，只需输入 s/a/b/g
          ["<Leader>r"] = { ":s///gcI<Left><Left><Left><Left><Left>", desc = "vim replace pattern shortcut" },
          -- grug-far 在选中行范围内查找关键词（选中文本不作为关键词，范围限定为选区行区间）
          ["<Leader>s"] = { ":GrugFarWithin<CR>", desc = "ripgrep in selection range" },
          -- 视觉模式同样禁用 K（keyword lookup），见上方 v 模式的 K / <Leader>kh
          -- 选区 gx 同样 URL 用 Chrome 打开
          ["gx"] = { function() open_gx_visual() end, desc = "Open selected URL in Chrome or path with system handler" },
          -- Helix 风格 AST 选区扩展/收缩
          ["<A-o>"] = {
            function() ts_selection_step "parent" end,
            desc = "Expand selection to parent node",
          },
          ["<A-i>"] = {
            function() ts_selection_step "child" end,
            desc = "Shrink selection to child node",
          },
          ["<A-j>"] = {
            function() ts_selection_step "next" end,
            desc = "Select next sibling node",
          },
          ["<A-k>"] = {
            function() ts_selection_step "prev" end,
            desc = "Select previous sibling node",
          },
          ["<A-J>"] = {
            function() ts_selection_step "extend_next" end,
            desc = "Extend selection to next sibling node",
          },
          ["<A-K>"] = {
            function() ts_selection_step "extend_prev" end,
            desc = "Extend selection to previous sibling node",
          },
        },
        i = {},
        t = {
          ["<A-n>"] = { "<C-\\><C-n>", desc = "Return to normal mode in terminal" },
        },
        c = {
          ["<A-b>"] = { "<C-Left>" },
          ["<A-f>"] = { "<C-Right>" },
        },
      },
      -- 覆盖 astrocommunity cpp pack 的 clangd_extensions 映射：
      -- 原 <Leader>lw 和符号大纲冲突，改用 <Leader>lH（Header）
      autocmds = {
        clangd_extension_mappings = {
          {
            event = "LspAttach",
            desc = "Map clangd source/header switch without shadowing outline",
            callback = function(args)
              local client = vim.lsp.get_client_by_id(args.data.client_id)
              if not client or client.name ~= "clangd" then return end
              require "clangd_extensions"
              vim.schedule(function()
                if not vim.api.nvim_buf_is_valid(args.buf) then return end
                pcall(vim.keymap.del, "n", "<Leader>lw", { buffer = args.buf })
                require("astrocore").set_mappings({
                  n = {
                    ["<Leader>lH"] = { "<Cmd>ClangdSwitchSourceHeader<CR>", desc = "Switch source/header file" },
                  },
                }, { buffer = args.buf })
              end)
            end,
          },
        },
      },
    },
  },
  {
    "AstroNvim/astrocore",
    ---@param opts AstroCoreOpts
    opts = function(_, opts)
      -- AI（Minuet）相关映射：<Leader>a = AI
      opts.mappings.n["<Leader>a"] = { desc = "AI" }
      opts.mappings.n["<Leader>aa"] = {
        function()
          require("minuet.virtualtext").action.toggle_auto_trigger()
          vim.cmd.redrawstatus()
        end,
        desc = "AI: Toggle auto completion (buffer)",
      }
      opts.mappings.n["<Leader>ap"] = {
        function() require("minuet.duet").action.predict() end,
        desc = "AI: Predict next edit (Duet)",
      }
      opts.mappings.n["<Leader>ay"] = {
        function() require("minuet.duet").action.apply() end,
        desc = "AI: Apply predicted edit",
      }
      opts.mappings.n["<Leader>ad"] = {
        function() require("minuet.duet").action.dismiss() end,
        desc = "AI: Dismiss predicted edit",
      }
    end,
  },
  {
    "AstroNvim/astrolsp",
    ---@type AstroLSPOpts
    opts = {
      mappings = {
        n = {
          -- Disable the default workspace diagnostics mapping so <Leader>lw stays
          -- free (symbols outline is <Leader>lo)
          ["<Leader>lw"] = false,
          -- <Leader>lG 与 <Leader>lS 都是工作区符号，统一只用 <Leader>lS
          ["<Leader>lG"] = false,
          -- -- swap the two mappings below
          -- ["<Leader>lr"] = {
          --   function() vim.lsp.buf.references() end,
          --   desc = "Search references",
          --   cond = "textDocument/references",
          -- },
          -- ["<Leader>lR"] = {
          --   function() vim.lsp.buf.rename() end,
          --   desc = "Rename current symbol",
          --   cond = "textDocument/rename",
          -- },
        },
      },
    },
  },
}
