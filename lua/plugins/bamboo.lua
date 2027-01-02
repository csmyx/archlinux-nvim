return {
  "ribru17/bamboo.nvim",
  -- bamboo-multiplex 的 colors 脚本会直接调用 set_options，但不会先调用 setup；
  -- 提供空 opts 让 lazy 在加载模块时执行默认 setup，避免 vim.g.bamboo_config 为 nil。
  opts = {},
}
