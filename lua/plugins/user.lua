-- You can also add or configure plugins by creating files in this `plugins/` folder
-- PLEASE REMOVE THE EXAMPLES YOU HAVE NO INTEREST IN BEFORE ENABLING THIS FILE
-- Here are some examples:

---@type LazySpec
return {

  -- == Examples of Adding Plugins ==

  "andweeb/presence.nvim",

  -- 签名提示统一交给 blink.cmp 自带功能（见 lua/plugins/blink.lua）
  { "ray-x/lsp_signature.nvim", enabled = false },

  -- You can disable default plugins as follows:
  { "max397574/better-escape.nvim", enabled = false },

  -- You can also easily customize additional setup of plugins that is outside of the plugin's setup call
  {
    "L3MON4D3/LuaSnip",
    config = function(plugin, opts)
      -- add more custom luasnip configuration such as filetype extend or custom snippets
      local luasnip = require "luasnip"
      luasnip.filetype_extend("javascript", { "javascriptreact" })

      -- include the default astronvim config that calls the setup call
      require "astronvim.plugins.configs.luasnip"(plugin, opts)

      local s = luasnip.snippet
      local t = luasnip.text_node
      local i = luasnip.insert_node
      local f = luasnip.function_node

      luasnip.add_snippets("zig", {
        -- 插入当前本地时间，例如 2026-12-22 12:34:56
        s("now", {
          f(function() return os.date "%Y-%m-%d %H:%M:%S" end),
        }),
        -- 获取单调时钟的当前时间点，可用于 Timeout.deadline
        s("mono", {
          t "std.Io.Clock.Timestamp.now(io, .awake)",
        }),
        -- obj.waitTimeout(io, .{ .duration = .{ .raw = .fromMilliseconds(100), .clock = .awake } })
        s("wto", {
          i(1, "event"),
          t ".waitTimeout(io, .{ .duration = .{ .raw = .fromMilliseconds(",
          i(2, "100"),
          t "), .clock = .awake } })",
        }),
      })
    end,
  },

  {
    "windwp/nvim-autopairs",
    opts = {
      -- fast_wrap 默认占用 <M-e>（buffer 级映射会覆盖 minuet 的手动触发键）
      fast_wrap = { map = false },
    },
    config = function(plugin, opts)
      require "astronvim.plugins.configs.nvim-autopairs"(plugin, opts) -- include the default astronvim config that calls the setup call
      -- add more custom autopairs configuration such as custom rules
      local npairs = require "nvim-autopairs"
      local Rule = require "nvim-autopairs.rule"
      local cond = require "nvim-autopairs.conds"
      npairs.add_rules(
        {
          Rule("$", "$", { "tex", "latex" })
            -- don't add a pair if the next character is %
            :with_pair(cond.not_after_regex "%%")
            -- don't add a pair if  the previous character is xxx
            :with_pair(
              cond.not_before_regex("xxx", 3)
            )
            -- don't move right when repeat character
            :with_move(cond.none())
            -- don't delete if the next character is xx
            :with_del(cond.not_after_regex "xx")
            -- disable adding a newline when you press <cr>
            :with_cr(cond.none()),
        },
        -- disable for .vim files, but it work for another filetypes
        Rule("a", "a", "-vim")
      )
    end,
  },

  {
    "mpiannucci/copy-context",
    opts = {
      disable_default_keymap = true,
    },
    keys = {
      { "<leader>kY", "<cmd>CopyLineContext<cr>", mode = { "n", "v" }, desc = "Copy selection/line context" },
      {
        "<leader>ky",
        function()
          local path = vim.fn.expand "%:p"
          if path == "" then
            vim.notify("Current buffer has no file name", vim.log.levels.WARN)
            return
          end
          local mode = vim.fn.mode()
          local line
          if mode == "v" or mode == "V" or mode == "\22" then
            line = math.max(vim.fn.getpos("v")[2], vim.fn.getpos(".")[2])
          else
            line = vim.fn.line "."
          end
          local location = path .. ":" .. line
          local reg = vim.v.register
          if reg == '"' then
            reg = "+"
            vim.fn.setreg('"', location)
          end
          vim.fn.setreg(reg, location)
          vim.notify("Copied: " .. location, vim.log.levels.INFO)
        end,
        mode = { "n", "v" },
        desc = "Copy absolute path:line",
      },
      {
        "<leader>ke",
        function()
          local reg = vim.v.register
          if reg == '"' then reg = "+" end
          local location = vim.trim(vim.fn.getreg(reg))
          if location == "" then
            vim.notify("Register " .. reg .. " is empty", vim.log.levels.WARN)
            return
          end
          local path, line = location:match "^(.-):(%d+)$"
          path = path or location
          if vim.fn.filereadable(path) == 0 then
            vim.notify("File is not readable: " .. path, vim.log.levels.WARN)
            return
          end
          vim.cmd.edit(vim.fn.fnameescape(path))
          if line then
            local lnum = math.max(1, math.min(tonumber(line), vim.api.nvim_buf_line_count(0)))
            vim.api.nvim_win_set_cursor(0, { lnum, 0 })
          end
        end,
        mode = { "n", "v" },
        desc = "Edit path:line from register",
      },
    },
  },
}
