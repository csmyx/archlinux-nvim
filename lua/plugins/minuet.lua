---@type LazySpec
local key_file = vim.fn.expand("~/.config/opencode-go.key")

local opencode_go = {
  end_point = "https://opencode.ai/inference/go/openai/v1/chat/completions",
  model = "deepseek-v4.1-flash-fast",
}

local function get_api_key()
  local key = vim.env.OPENCODE_GO_API_KEY
  if key and key ~= "" then return key end
  local f = io.open(key_file, "r")
  if not f then return nil end
  key = vim.trim(f:read("*a") or "")
  f:close()
  return key ~= "" and key or nil
end

local warned = false
local function has_api_key()
  if get_api_key() then return true end
  if not warned then
    warned = true
    vim.notify(
      "OpenCode Go API key not found: set $OPENCODE_GO_API_KEY or create " .. key_file,
      vim.log.levels.WARN
    )
  end
  return false
end

local function next_or_prev(action)
  return function()
    if not has_api_key() then return end
    require("minuet.virtualtext").action[action]()
  end
end

local function make_transform(session_id)
  return {
    function(req)
      req.headers["User-Agent"] = "minuet-ai.nvim"
      req.headers["x-opencode-session"] = session_id
      return req
    end,
  }
end

return {
  {
    "milanglacier/minuet-ai.nvim",
    event = "VeryLazy",
    config = function()
      -- 每个 Neovim 会话一个稳定 ID，供 OpenCode Go 做路由与 prompt 缓存
      local session_id = string.format("ses_neovim_%d", vim.fn.getpid())

      require("minuet").setup({
        provider = "openai_compatible",
        request_timeout = 2.5,
        throttle = 1500,
        debounce = 600,
        n_completions = 1,
        context_window = 8000,
        -- 没有 API key 时不触发自动补全（避免 minuet 内部拼接 nil key 报错）
        enable_predicates = { has_api_key },
        virtualtext = {
          -- 默认关闭自动补全，用 <Leader>aa 在当前 buffer 切换
          auto_trigger_ft = {},
          -- blink.cmp 补全菜单弹出时也显示 AI 建议（否则手动触发会被隐藏）
          show_on_completion_menu = true,
        },
        provider_options = {
          openai_compatible = {
            api_key = function() return get_api_key() or "" end,
            end_point = opencode_go.end_point,
            model = opencode_go.model,
            name = "OpenCode Go",
            stream = true,
            optional = {
              max_tokens = 64,
              top_p = 0.9,
              -- 关闭思考以降低首 token 延迟
              thinking = { type = "disabled" },
            },
            transform = make_transform(session_id),
          },
        },
        -- Duet：实验性的 next-edit prediction（预测下一处编辑）
        duet = {
          provider = "openai_compatible",
          provider_options = {
            openai_compatible = {
              api_key = function() return get_api_key() or "" end,
              end_point = opencode_go.end_point,
              model = opencode_go.model,
              name = "OpenCode Go",
              optional = {
                thinking = { type = "disabled" },
              },
              transform = make_transform(session_id),
            },
          },
        },
      })
    end,
    -- insert 模式 AI 建议键位（首字母记忆法）
    keys = {
      { "<A-a>", function() require("minuet.virtualtext").action.accept() end, mode = "i", desc = "AI: Accept whole suggestion" },
      { "<A-l>", function() require("minuet.virtualtext").action.accept_line() end, mode = "i", desc = "AI: Accept line" },
      { "<A-w>", function() require("minuet.virtualtext").action.accept_word() end, mode = "i", desc = "AI: Accept word" },
      { "<A-m>", function() require("minuet.virtualtext").action.accept_n_lines() end, mode = "i", desc = "AI: Accept n lines" },
      { "<A-n>", next_or_prev("next"), mode = "i", desc = "AI: Next suggestion / trigger" },
      { "<A-p>", next_or_prev("prev"), mode = "i", desc = "AI: Previous suggestion" },
      { "<A-d>", function() require("minuet.virtualtext").action.dismiss() end, mode = "i", desc = "AI: Dismiss suggestion" },
    },
  },
}
