-- 把 tracegraph 面板里当前可见的调用树导出到 quickfix list，顺序与面板中一致
local function tracegraph_to_quickfix()
  local buf = vim.api.nvim_get_current_buf()
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local items = {}
  local icons = require("tracegraph").config.icons

  -- 跳过前两行标题/帮助栏；节点行格式：<indent>name [×N]  path:line
  for i = 3, #lines do
    local line = lines[i]
    -- 用贪婪前缀取最后一个 2+ 空白作为节点文本与路径的分隔符，避免误吃缩进
    local prefix, path, lnum = line:match("^(.*)%s%s+(.-):(%d+)%s*$")
    if prefix then
      local text = vim.trim(prefix)
      for _, icon in pairs(icons) do
        if icon ~= "" then
          text = text:gsub(vim.pesc(icon), "")
        end
      end
      local file = path
      if not vim.startswith(path, "/") then
        file = vim.fn.fnamemodify(path, ":p")
      end
      if vim.fn.filereadable(file) == 0 then
        file = path
      end
      table.insert(items, {
        filename = file,
        lnum = tonumber(lnum),
        col = 1,
        text = vim.trim(text),
      })
    end
  end

  if #items == 0 then
    vim.notify("No call hierarchy entries to export", vim.log.levels.WARN, { title = "Tracegraph" })
    return
  end

  local title = vim.trim(lines[1] or "Tracegraph call hierarchy")
  vim.fn.setqflist({}, "r", { title = title, items = items })
  require("tracegraph").close()
  vim.cmd("copen")
end

return {
  "jeff-tw-dev/tracegraph.nvim",
  lazy = false,
  opts = {
    panel = {
      width = 56,
      position = "right", -- 右侧真实 vsplit（botright vsplit）
    },
  },
  config = function(_, opts)
    require("tracegraph").setup(opts)
    local group = vim.api.nvim_create_augroup("tracegraph_quickfix", { clear = true })
    vim.api.nvim_create_autocmd("FileType", {
      group = group,
      pattern = "tracegraph",
      callback = function(args)
        vim.keymap.set("n", "<C-q>", tracegraph_to_quickfix, {
          buffer = args.buf,
          nowait = true,
          silent = true,
          desc = "Send visible call tree to quickfix list",
        })
      end,
    })
  end,
}
