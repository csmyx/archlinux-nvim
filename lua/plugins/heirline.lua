return {
  "rebelot/heirline.nvim",
  opts = function(_, opts)
    local status = require "astroui.status"

    -- NOTE: https://github.com/rebelot/heirline.nvim/blob/master/cookbook.md#working-directory
    -- Show the directory of the current buffer's file (falls back to cwd),
    -- so it follows go-to-definition jumps into dependency sources.
    -- When the path is too long, drop the leading directories and keep the
    -- trailing components readable ("~/.../parent/dir") instead of shortening
    -- every component to a single letter.
    local function shorten_path(path, max_width)
      if #vim.split(path, "/", { plain = true }) <= 2 or vim.fn.strdisplaywidth(path) <= max_width then
        return path
      end
      local parts = vim.split(path, "/", { plain = true })
      local prefix = parts[1] -- "~" or ""
      local tail, tail_width = {}, vim.fn.strdisplaywidth(prefix .. "/…/")
      for i = #parts, 2, -1 do
        local w = vim.fn.strdisplaywidth(parts[i]) + 1
        if tail_width + w > max_width then break end
        table.insert(tail, 1, parts[i])
        tail_width = tail_width + w
      end
      if #tail == 0 then
        return vim.fn.strcharpart(path, 0, math.max(1, max_width - 1)) .. "…"
      end
      return prefix .. "/…/" .. table.concat(tail, "/")
    end

    local WorkDir = {
      update = {
        "BufEnter",
        "DirChanged",
        callback = function() vim.schedule(vim.cmd.redrawstatus) end,
      },
      provider = function()
        local icon = " "
        local path = vim.api.nvim_buf_get_name(0)
        local cwd = (path ~= "" and vim.fn.fnamemodify(path, ":p:h")) or vim.fn.getcwd(0)
        cwd = vim.fn.fnamemodify(cwd, ":~")
        -- Keep the path verbatim when it fits roughly half of the window
        -- (clamped to 40..100 cells), otherwise shorten from the left.
        local budget = math.max(40, math.min(100, math.floor(vim.o.columns * 0.5)))
        cwd = shorten_path(cwd, budget)
        local trail = cwd:sub(-1) == "/" and "" or "/"
        return icon .. cwd .. trail
      end,
    }

    -- AI completion (Minuet) status: 单个白色图标，当前 buffer 自动补全开启/关闭两态
    local Minuet = {
      static = {
        enabled_icon = "󰚩 ",
        disabled_icon = "󱚧 ",
      },
      provider = function(self)
        return vim.b.minuet_virtual_text_auto_trigger and self.enabled_icon or self.disabled_icon
      end,
    }

    -- 右下角 LSP 与 AI 状态信息，默认隐藏，可通过 <Leader>uI 切换
    local LspAndAiInfo = {
      condition = function() return vim.g.show_statusline_lsp_ai == true end,
      status.component.lsp(),
      { provider = " " }, -- 与 LSP 文字之间留一个小间隔
      status.component.builder(Minuet),
    }

    -- Current tab indicator; only shown when multiple tabpages exist.
    local TabInfo = {
      condition = function() return vim.fn.tabpagenr("$") > 1 end,
      update = {
        "TabEnter",
        "TabNew",
        "TabClosed",
        callback = function() vim.schedule(vim.cmd.redrawstatus) end,
      },
      provider = function()
        return (" Tab %d/%d "):format(vim.fn.tabpagenr(), vim.fn.tabpagenr("$"))
      end,
    }

    opts.statusline = { -- statusline
      hl = { fg = "fg", bg = "bg" },
      status.component.mode(),
      status.component.git_branch(),
      status.component.file_info(),
      status.component.git_diff(),
      status.component.diagnostics(),
      status.component.builder(WorkDir),
      status.component.fill(),
      status.component.cmd_info(),
      status.component.fill(),
      -- 放在 LSP 右侧：LSP 进度信息出现/变长时不会把图标往左推
      LspAndAiInfo,
      status.component.builder(TabInfo),
      status.component.virtual_env(),
      -- status.component.treesitter(),
      -- 与 LSP/AI 信息共用开关：关闭时隐藏进度条，仅保留行列与百分比
      status.component.nav {
        update = { "CursorMoved", "CursorMovedI", "BufEnter", "User" },
        scrollbar = { condition = function() return vim.g.show_statusline_lsp_ai == true end },
      },
      status.component.mode { surround = { separator = "right" } },
    }

    -- NOTE: default config of winbar
    -- opts.winbar = { -- winbar
    --   init = function(self) self.bufnr = vim.api.nvim_get_current_buf() end,
    --   fallthrough = false,
    --   { -- inactive winbar
    --     condition = function() return not status.condition.is_active() end,
    --     status.component.separated_path(),
    --     status.component.file_info {
    --       file_icon = {
    --         hl = status.hl.file_icon "winbar",
    --         padding = { left = 0 },
    --       },
    --       filename = {},
    --       filetype = false,
    --       file_read_only = false,
    --       hl = status.hl.get_attributes("winbarnc", true),
    --       surround = false,
    --       update = "BufEnter",
    --     },
    --   },
    --   { -- active winbar
    --     status.component.breadcrumbs {
    --       hl = status.hl.get_attributes("winbar", true),
    --     },
    --   },
    -- }

    -- NOTE: set winbar to vscode style
    opts.winbar = { -- create custom winbar
      -- store the current buffer number
      init = function(self) self.bufnr = vim.api.nvim_get_current_buf() end,
      fallthrough = false, -- pick the correct winbar based on condition
      -- inactive winbar
      {
        condition = function() return not status.condition.is_active() end,
        -- show the path to the file relative to the working directory
        status.component.separated_path {
          path_func = status.provider.filename { modify = ":.:h" },
          separator = " › ",
        },
        -- add the file name and icon
        status.component.file_info {
          file_icon = {
            hl = status.hl.file_icon "winbar",
            padding = { left = 0 },
          },
          filename = {},
          filetype = false,
          file_modified = false,
          file_read_only = false,
          hl = status.hl.get_attributes("winbarnc", true),
          surround = false,
          update = "BufEnter",
        },
      },
      -- active winbar
      {
        -- -- show the path to the file relative to the working directory
        -- status.component.separated_path {
        --   path_func = status.provider.filename { modify = ":.:h" },
        -- },
        -- add the file name and icon
        status.component.file_info { -- add file_info to breadcrumbs
          file_icon = { hl = status.hl.filetype_color, padding = { left = 1 } },
          filename = {},
          filetype = false,
          file_modified = false,
          file_read_only = false,
          hl = status.hl.get_attributes("winbar", true),
          surround = false,
          update = "BufEnter",
        },
        -- show the breadcrumbs
        status.component.breadcrumbs {
          icon = { hl = true },
          hl = status.hl.get_attributes("winbar", true),
          prefix = true,
          padding = { left = 0 },
          separator = " › ",
        },
      },
    }

    opts.tabline = { -- tabline
      { -- file tree padding
        condition = function(self)
          self.winid = vim.api.nvim_tabpage_list_wins(0)[1]
          self.winwidth = vim.api.nvim_win_get_width(self.winid)
          return self.winwidth ~= vim.o.columns -- only apply to sidebars
            and not require("astrocore.buffer").is_valid(vim.api.nvim_win_get_buf(self.winid)) -- if buffer is not in tabline
        end,
        provider = function(self) return (" "):rep(self.winwidth + 1) end,
        hl = { bg = "tabline_bg" },
      },
      status.heirline.make_buflist(status.component.tabline_file_info()), -- component for each buffer tab
      status.component.fill { hl = { bg = "tabline_bg" } }, -- fill the rest of the tabline with background color
      { -- tab list
        condition = function() return #vim.api.nvim_list_tabpages() >= 2 end, -- only show tabs if there are more than one
        status.heirline.make_tablist { -- component for each tab
          provider = status.provider.tabnr(),
          hl = function(self) return status.hl.get_attributes(status.heirline.tab_type(self, "tab"), true) end,
        },
        { -- close button for current tab
          provider = status.provider.close_button {
            kind = "TabClose",
            padding = { left = 1, right = 1 },
          },
          hl = status.hl.get_attributes("tab_close", true),
          on_click = {
            callback = function() require("astrocore.buffer").close_tab() end,
            name = "heirline_tabline_close_tab_callback",
          },
        },
      },
    }

    opts.statuscolumn = { -- statuscolumn
      init = function(self) self.bufnr = vim.api.nvim_get_current_buf() end,
      status.component.foldcolumn(),
      status.component.numbercolumn(),
      status.component.signcolumn(),
    }
  end,
}
