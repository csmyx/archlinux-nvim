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
    colorscheme = "astrodark",
    -- colorscheme = "catppuccin",
    -- colorscheme = "dracula",
    -- colorscheme = "tokyonight",
    -- AstroUI allows you to easily modify highlight groups easily for any and all colorschemes
    -- highlights = {
    --   init = { -- this table overrides highlights in all themes
    --     -- Normal = { bg = "#000000" },
    --   },
    --   astrodark = { -- a table of overrides/changes when applying the astrotheme theme
    --     -- Normal = { bg = "#000000" },
    --   },
    -- },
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
