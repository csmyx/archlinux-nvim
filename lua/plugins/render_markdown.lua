---@type LazySpec
return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    opts = {
      code = {
        -- 语言图标已由 sign 列显示（紧邻代码块标题），关闭标题里的重复图标
        language_icon = false,
      },
    },
  },
}
