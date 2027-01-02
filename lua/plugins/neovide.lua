if not vim.g.neovide then
  return {} -- do nothing if not in a Neovide session
end

return {
  "AstroNvim/astrocore",
  ---@type AstroCoreOpts
  opts = {
    -- Neovide forwards Ctrl-V to Neovim (visual block mode) instead of doing a
    -- system paste, so bind Ctrl-Shift-V to paste from the system clipboard.
    mappings = {
      n = {
        ["<C-S-v>"] = { '"+p', desc = "Paste from system clipboard" },
      },
      v = {
        ["<C-S-v>"] = { '"+p', desc = "Paste from system clipboard" },
      },
      i = {
        ["<C-S-v>"] = { "<C-r><C-p>+", desc = "Paste from system clipboard" },
      },
      c = {
        ["<C-S-v>"] = { "<C-r>+", desc = "Paste from system clipboard" },
      },
      t = {
        -- Terminal-mode mappings live in a separate namespace; leave terminal
        -- mode, paste the clipboard register, then re-enter terminal mode.
        ["<C-S-v>"] = { '<C-\\><C-N>"+pi', desc = "Paste from system clipboard" },
      },
    },
    options = {
      o = {
        -- configure font
        --
        -- these two are non-mono icons:
        -- guifont = "Maple Mono NF" .. ":h16",
        guifont = "JetBrains Maple Mono" .. ":h18",
        --
        -- this one is mono icons:
        -- guifont = "JetBrainsMono Nerd Font Mono" .. ",Maple Mono NF" .. ":h17",
      },
      opt = { -- configure vim.opt options
        -- line spacing
        linespace = 0,
      },
      g = { -- configure vim.g variables
        -- configure scaling
        neovide_scale_factor = 0.8,
        -- configure padding
        neovide_padding_top = 0,
        neovide_padding_bottom = 0,
        neovide_padding_right = 0,
        neovide_padding_left = 0,
        neovide_fullscreen = true,
        -- neovide_opacity = 0.8,
        -- neovide_normal_opacity = 0.8,

        -- NOTE: `neovide_theme` only controls the window/title-bar theme; it does not
        -- stop Neovide >= 0.16 from setting `background` to the OS theme. Setting it
        -- here (AstroCore `opts.g`) is also too late. Pin both in `init.lua` instead.
        -- neovide_theme = "dark"
      },
    },
  },
}
