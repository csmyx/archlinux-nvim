-- Dracula 自定义配色开关：注释下面这一行即可禁用所有自定义配色，恢复 Dracula 原始方案。
local M = {}

M.enabled = false

M.colors = {
  bg = "#191A21",
  menu = "#13141A",
  fg = "#D8DAE4",
  comment = "#7A8DBB",
  red = "#D96B6B",
  orange = "#D19B6E",
  yellow = "#C8CA86",
  green = "#6DCB8A",
  purple = "#AA91DB",
  cyan = "#79C7D4",
  pink = "#D985BC",
  bright_red = "#DB7C7C",
  bright_green = "#80D69A",
  bright_yellow = "#D5D79C",
  bright_blue = "#B9A8E4",
  bright_magenta = "#DC9BC8",
  bright_cyan = "#93CFD8",
  bright_white = "#E4E6EE",
}

M.highlights = {
  -- 参照 AstroDark 的层次策略：聚焦窗口 #191A21，失焦窗口 / 侧栏 #14151B，浮层 #13141A。
  Normal = { fg = "#D8DAE4", bg = "#191A21" },
  NormalNC = { fg = "#D8DAE4", bg = "#14151B" },
  NormalFloat = { fg = "#D8DAE4", bg = "#13141A" },
  FloatBorder = { fg = "#ABB2BF", bg = "#13141A" },
  Pmenu = { fg = "#ABB2BF", bg = "#13141A" },
  SignColumn = { bg = "NONE" },
  EndOfBuffer = { fg = "#3B4048" },
  CursorLine = { bg = "#1D1F28" },
  WinBarNC = { fg = "#7A8DBB", bg = "#14151B" },
  WinSeparator = { fg = "#111218" },
  NeoTreeNormal = { fg = "#D8DAE4", bg = "#14151B" },
  NeoTreeNormalNC = { fg = "#D8DAE4", bg = "#14151B" },
  AerialNormal = { fg = "#D8DAE4" },
  AerialNormalFloat = { fg = "#D8DAE4" },
  TabLineFill = { bg = "#14151B" },
  -- 状态栏保持与聚焦窗口正文背景一致。
  StatusLine = { fg = "#ABB2BF", bg = "#191A21" },
}

function M.palette_opts()
  if not M.enabled then return {} end
  return { colors = M.colors }
end

function M.highlight_overrides()
  if not M.enabled then return {} end
  return M.highlights
end

return M
