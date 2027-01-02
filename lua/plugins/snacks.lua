local function is_zig_item(item)
  if item.ft == "zig" then return true end
  if item.file and item.file ~= "" and vim.filetype.match { filename = item.file } == "zig" then return true end
  return item.buf ~= nil and vim.api.nvim_buf_is_valid(item.buf) and vim.bo[item.buf].filetype == "zig"
end

-- LSP symbol 列表保留种类图标着色，但名称不跑 Treesitter 着色，统一使用窗口前景色。
local function plain_lsp_symbol(item, picker)
  local line = require("snacks.picker.format").lsp_symbol(item, picker)
  local zig = is_zig_item(item)
  for i = #line, 1, -1 do
    local part = line[i]
    if type(part) == "table" and part.hl_group and part.col ~= nil then
      table.remove(line, i)
    elseif zig and type(part) == "table" and part[1] and part[2] == "SnacksPickerIconConstant" then
      part[2] = "@type"
    end
  end
  return line
end

return {
  -- {
  --   "folke/snacks.nvim",
  --   opts = function(_, opts)
  --     -- 安全兜底，防止 nil
  --     opts.picker = opts.picker or {}
  --     opts.picker.sources = opts.picker.sources or {}
  --
  --     -- 只改写 keymaps 来源，其他全部保留
  --     opts.picker.sources.keymaps = {
  --       confirm = function(picker, item)
  --         picker:close()
  --         if not (item.file and item.pos) then return end
  --         -- 安全打开文件
  --         vim.cmd("silent edit " .. vim.fn.fnameescape(item.file))
  --         -- 安全跳转光标，出错不弹窗
  --         pcall(vim.api.nvim_win_set_cursor, 0, {
  --           item.pos[1],
  --           item.pos[2] or 0,
  --         })
  --       end,
  --     }
  --   end,
  -- },
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    ---@type snacks.Config
    opts = {
      -- your configuration comes here
      -- or leave it empty to use the default settings
      -- refer to the configuration section below
      bigfile = { enabled = true },
      dashboard = { enabled = true },
      explorer = { enabled = false },
      indent = {
        enabled = true,
        indent = { only_current = true },
        scope = { only_current = true },
      },
      input = { enabled = true },
      picker = {
        enabled = true,
        sources = {
          lsp_symbols = { format = plain_lsp_symbol },
          lsp_workspace_symbols = { format = plain_lsp_symbol },
          lsp_incoming_calls = { format = plain_lsp_symbol },
          lsp_outgoing_calls = { format = plain_lsp_symbol },
          tags = { format = plain_lsp_symbol },
          treesitter = { format = plain_lsp_symbol },
        },
        icons = {
          diagnostics = {
            Error = "",
            Warn = "",
            Hint = "󱠁",
            Info = "",
          },
          kinds = {
            Function = "󰊕 ",
            Method = "󰡱 ",
            Namespace = " ",
            Null = " ",
            Object = "󰅩 ",
            Struct = " ",
          },
        },
      },
      notifier = { enabled = true },
      quickfile = { enabled = true },
      scope = { enabled = true },
      -- 关闭平滑滚动动画，跳转直接到位
      scroll = { enabled = false },
      statuscolumn = { enabled = true },
      -- 关闭光标移动时自动触发 LSP documentHighlight 的默认行为
      words = { enabled = false },
    },
  },
}
