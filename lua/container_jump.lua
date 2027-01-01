-- Jump to enclosing tree-sitter container nodes (block/function/class/struct).
-- Outward jumps to the next strict containing container start; inward pops the
-- per-window jump stack. Falls back to brace motions when no parser is present.

local TARGET_CAPTURES = {
  ["block.outer"] = true,
  ["function.outer"] = true,
  ["class.outer"] = true,
}

local stacks = {}

local function get_parser(bufnr)
  local ok, parser = pcall(vim.treesitter.get_parser, bufnr, nil, { error = false })
  return ok and parser or nil
end

local function legacy_motion(key, count)
  local prefix = count > 1 and tostring(count) or ""
  vim.cmd("normal! " .. prefix .. key)
end

local function contains(r, row, col)
  local sr, sc, er, ec = r[1], r[2], r[3], r[4]
  local after_start = sr < row or (sr == row and sc <= col)
  local before_end = row < er or (row == er and col < ec)
  return after_start and before_end
end

local function collect_containers(bufnr, parser, row, col)
  local ranges = {}
  local seen = {}

  parser:for_each_tree(function(tree, ltree)
    local query = vim.treesitter.query.get(ltree:lang(), "textobjects")
    if not query then return end

    local root = tree:root()
    local start_row, _, end_row, _ = root:range()
    for _, match in query:iter_matches(root, bufnr, start_row, end_row + 1) do
      for id, nodes in pairs(match) do
        if TARGET_CAPTURES[query.captures[id]] then
          local first, last
          if type(nodes) == "table" then
            first, last = nodes[1], nodes[#nodes]
          else
            first, last = nodes, nodes
          end
          if first and first:parent() ~= nil then
            local sr, sc = first:range()
            local _, _, er, ec = last:range()
            local r = { sr, sc, er, ec }
            if contains(r, row, col) then
              local key = string.format("%d:%d:%d:%d", sr, sc, er, ec)
              if not seen[key] then
                seen[key] = true
                ranges[#ranges + 1] = r
              end
            end
          end
        end
      end
    end
  end)

  return ranges
end

local function find_next_container(ranges, row, col)
  local best
  for _, r in ipairs(ranges) do
    local sr, sc, er, ec = r[1], r[2], r[3], r[4]
    -- Skip containers the cursor already starts on.
    if not (sr == row and sc == col) then
      local better = not best
        or sr > best[1]
        or (sr == best[1] and sc > best[2])
        or (sr == best[1] and sc == best[2] and (er < best[3] or (er == best[3] and ec < best[4])))
      if better then best = r end
    end
  end
  return best
end

local function outward()
  local count = vim.v.count1
  local win = vim.api.nvim_get_current_win()
  local bufnr = vim.api.nvim_get_current_buf()
  local parser = get_parser(bufnr)
  if not parser then
    legacy_motion("]}", count)
    return
  end

  parser:parse(true)
  for _ = 1, count do
    local cursor = vim.api.nvim_win_get_cursor(win)
    local row, col = cursor[1] - 1, cursor[2]
    local target = find_next_container(collect_containers(bufnr, parser, row, col), row, col)
    if not target then break end

    stacks[win] = stacks[win] or {}
    table.insert(stacks[win], { bufnr = bufnr, row = cursor[1], col = cursor[2] })
    vim.api.nvim_win_set_cursor(win, { target[1] + 1, target[2] })
  end
end

local function inward()
  local count = vim.v.count1
  local win = vim.api.nvim_get_current_win()
  local bufnr = vim.api.nvim_get_current_buf()
  if not get_parser(bufnr) then
    legacy_motion("[{", count)
    return
  end

  local stack = stacks[win]
  if not stack then return end

  for _ = 1, count do
    local entry
    while #stack > 0 do
      local candidate = table.remove(stack)
      if
        candidate.bufnr == bufnr
        and vim.api.nvim_buf_is_valid(candidate.bufnr)
        and candidate.row >= 1
        and candidate.row <= vim.api.nvim_buf_line_count(candidate.bufnr)
      then
        entry = candidate
        break
      end
    end
    if not entry then break end

    local line = vim.api.nvim_buf_get_lines(bufnr, entry.row - 1, entry.row, false)[1] or ""
    vim.api.nvim_win_set_cursor(win, { entry.row, math.min(entry.col, #line) })
  end

  if #stack == 0 then stacks[win] = nil end
end

return {
  outward = outward,
  inward = inward,
}
