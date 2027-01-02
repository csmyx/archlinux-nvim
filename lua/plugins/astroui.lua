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
    colorscheme = "naysayer",
    -- colorscheme = "catppuccin",
    -- colorscheme = "dracula",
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
      -- 自定义深浅层次与柔和配色由 lua/dracula_skin.lua 统一管理；
      -- 注释其中的 `M.enabled = true` 即可恢复 Dracula 原始配色。
      dracula = vim.tbl_deep_extend("force", {
        -- Dracula 上游把 @variable.member (#FFB86C 橙) 和 @property/@lsp.type.property
        -- (#BD93F9 紫) 定义成不同颜色，导致 Aerial/Snacks/Blink 的 Field 符号与源码字段
        -- 不一致；统一成员/字段语义到 @property，插件会沿链接自动取到紫色。
        ["@variable.member"] = { link = "@property" },
      }, require("dracula_skin").highlight_overrides()),
      -- Naysayer 原生只定义了少量基础高亮，补齐浮层/Picker/WhichKey，
      -- 并把刺眼的纯蓝选区换成与米色前景协调的暖褐色。
      naysayer = {
        NormalFloat = { fg = "#D0B892", bg = "#0B3335" },
        FloatBorder = { fg = "#126367", bg = "#0B3335" },
        FloatTitle = { fg = "#87FFDE", bg = "#0B3335", bold = true },
        Title = { fg = "#87FFDE", bold = true },
        Pmenu = { fg = "#D0B892", bg = "#0B3335" },
        PmenuSel = { fg = "#FFFFFF", bg = "#4A3A28" },
        PmenuSbar = { bg = "#0B3335" },
        PmenuThumb = { bg = "#126367" },
        Visual = { bg = "#4A3A28" },
        MatchParen = { fg = "#FFFFFF", bg = "#4A3A28", bold = true },
        LineNr = { fg = "#126367" },
        CursorLineNr = { fg = "#FFFFFF", bold = true },
        SignColumn = { fg = "#126367" },
        FoldColumn = { fg = "#126367" },
        Folded = { fg = "#D0B892", bg = "#0B3335" },
        WinBarNC = { fg = "#53D549", bg = "#0B3335" },
        StatusLine = { fg = "#D0B892", bg = "#062625" },
        GitSignsAdd = { fg = "#75AD47" },
        GitSignsChange = { fg = "#EB8332" },
        GitSignsDelete = { fg = "#F8747E" },
        MiniIconsAzure = { fg = "#8CCFF5" },
        MiniIconsBlue = { fg = "#50A4E9" },
        MiniIconsCyan = { fg = "#00B298" },
        MiniIconsGreen = { fg = "#75AD47" },
        MiniIconsGrey = { fg = "#9B9FA9" },
        MiniIconsOrange = { fg = "#EB8332" },
        MiniIconsPurple = { fg = "#CC83E3" },
        MiniIconsRed = { fg = "#F8747E" },
        MiniIconsYellow = { fg = "#D09214" },
        WhichKey = { fg = "#87FFDE" },
        WhichKeyGroup = { fg = "#E6DB74", bold = true },
        WhichKeyDesc = { fg = "#D0B892" },
        WhichKeySeparator = { fg = "#126367" },
        WhichKeyValue = { fg = "#A1EFE4" },
        SnacksPickerTree = { fg = "#126367" },
        SnacksPickerPrompt = { fg = "#FD971F", bg = "#0B3335" },
        SnacksPickerInputSearch = { fg = "#FFFFFF", bg = "#0B3335" },
        BlinkCmpLabel = { fg = "#D0B892" },
        BlinkCmpLabelMatch = { fg = "#87FFDE", bold = true },
        BlinkCmpKind = { fg = "#87FFDE" },
      },
    },
    -- Naysayer 状态栏背景已经与主编辑区一致，文字统一使用默认前景色，
    -- 模式/百分比矩形沿用 AstroDark 的亮度与配色，避免在深色背景上过亮。
    status = {
      colors = function(colors)
        if vim.g.colors_name ~= "naysayer" then return colors end
        return vim.tbl_deep_extend("force", colors, {
          git_branch_fg = colors.fg,
          scrollbar = "#DFAB25",
          normal = "#50A4E9",
          insert = "#75AD47",
          visual = "#CC83E3",
          replace = "#F8747E",
          command = "#D09214",
          terminal = "#75AD47",
          inactive = "#494D56",
          diag_ERROR = "#F8747E",
          diag_WARN = "#D09214",
          diag_INFO = "#50A4E9",
          diag_HINT = "#00B298",
          git_added = "#75AD47",
          git_changed = "#EB8332",
          git_removed = "#F8747E",
          treesitter_fg = colors.fg,
          virtual_env_fg = colors.fg,
        })
      end,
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
