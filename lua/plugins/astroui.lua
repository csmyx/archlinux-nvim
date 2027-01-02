-- AstroUI provides the basis for configuring the AstroNvim User Interface
-- Configuration documentation can be found with `:h astroui`
-- NOTE: We highly recommend setting up the Lua Language Server (`:LspInstall lua_ls`)
--       as this provides autocomplete and documentation while editing

---@type LazySpec
return {
  "AstroNvim/astroui",
  ---@type AstroUIOpts
  opts = {
    -- change colorscheme
    -- colorscheme = "astrodark",
    -- colorscheme = "catppuccin",
    colorscheme = "dracula",
    -- colorscheme = "tokyonight",
    -- 通用兜底：补齐主题未定义或被切换清空的 WinBar/WhichKey/Aerial/Blink 高亮，
    -- 已由主题显式定义的组保持不变。每个 ColorScheme 事件都会执行。
    highlights = {
      init = function() return require("theme_fallbacks").highlights() end,
      -- 只针对 astrodark 做高对比度配色覆盖，其它主题保持各自默认值。
      astrodark = {
        -- 搜索匹配项（*、/、n/N 等非当前匹配）：用主题强调蓝底深字，
        -- 与当前匹配 CurSearch/IncSearch 的粉紫底区分开。
        Search = { fg = "#1A1D23", bg = "#50A4E9" },
        -- LSP 引用高亮：用主题黄色底深字，避免原背景 #23272F 与代码背景太接近。
        LspReferenceRead = { fg = "#1A1D23", bg = "#D09214" },
        LspReferenceText = { fg = "#1A1D23", bg = "#D09214" },
        LspReferenceWrite = { fg = "#1A1D23", bg = "#D09214" },
      },
      -- Dracula 默认 StatusLine 使用 selection (#44475A)，相对正文背景 (#282A36)
      -- 过亮；改用同主题 menu 色 (#21222C)，略深于正文，保留层次又不抢注意力。
      -- 如需与正文完全一致，把 bg 改成 "#282A36"。
      dracula = {
        StatusLine = { fg = "#ABB2BF", bg = "#282A36" },
        -- Dracula 上游把 @variable.member (#FFB86C 橙) 和 @property/@lsp.type.property
        -- (#BD93F9 紫) 定义成不同颜色，导致 Aerial/Snacks/Blink 的 Field 符号与源码字段
        -- 不一致；统一成员/字段语义到 @property，插件会沿链接自动取到紫色。
        ["@variable.member"] = { link = "@property" },
      },
    },
  },
  -- AstroUI 的 lazygit 主题集成会把 `<lazygit 配置目录>/config.yml` 写进
  -- `LG_CONFIG_FILE`。lazygit 对显式列出的配置文件要求必须存在，缺失时直接
  -- 以 exit 1 退出，导致 toggleterm 里 `<Leader>gg` 一闪而过。这里在 AstroUI
  -- 初始化后补齐该文件（空文件即全部使用默认值）。
  config = function(plugin, opts)
    require("astroui").setup(opts)

    local lg_config_file = vim.env.LG_CONFIG_FILE
    if not lg_config_file then return end
    local user_config = vim.split(lg_config_file, ",", { plain = true })[1]
    if not user_config or user_config == "" then return end

    local uv = vim.uv or vim.loop
    if not uv.fs_stat(user_config) then
      vim.fn.mkdir(vim.fs.dirname(user_config), "p")
      vim.fn.writefile({
        "# lazygit 用户配置（为空即全部使用默认值）。",
        "# AstroNvim/AstroUI 会把这个文件写进 LG_CONFIG_FILE，lazygit 要求",
        "# 显式指定的配置文件必须存在，缺失时会直接以 exit 1 退出，请勿删除。",
      }, user_config)
    end
  end,
}
