-- Theme-independent highlight fallbacks for groups that AstroNvim/plugins rely on.
-- Only fills groups that are missing, cleared by a colorscheme switch, or left at
-- Neovim's built-in default, so themes with explicit definitions keep their look.
local M = {}

-- 仅在列出的主题下把状态栏背景同步为主编辑区背景；移除主题名即可关闭对应主题的适配。
local statusline_bg_themes = {
  astrodark = true,
  dracula = true,
  naysayer = true,
}

local default_highlights = {}

local hl_compare_keys = {
  "fg",
  "bg",
  "sp",
  "blend",
  "bold",
  "italic",
  "underline",
  "undercurl",
  "underdouble",
  "underdotted",
  "underdashed",
  "strikethrough",
  "reverse",
  "altfont",
  "standout",
  "nocombine",
}

local hl_copy_keys = {
  "fg",
  "sp",
  "blend",
  "bold",
  "italic",
  "underline",
  "undercurl",
  "underdouble",
  "underdotted",
  "underdashed",
  "strikethrough",
  "reverse",
  "altfont",
  "standout",
  "nocombine",
  "ctermfg",
  "ctermbg",
}

local whichkey_links = {
  WhichKey = "Function",
  WhichKeySeparator = "Comment",
  WhichKeyGroup = "Keyword",
  WhichKeyDesc = "Identifier",
  WhichKeyNormal = "NormalFloat",
  WhichKeyFloat = "NormalFloat",
  WhichKeyTitle = "FloatTitle",
  WhichKeyBorder = "FloatBorder",
  WhichKeyValue = "Comment",
  WhichKeyIcon = "@markup.link",
  WhichKeyIconAzure = "Function",
  WhichKeyIconBlue = "DiagnosticInfo",
  WhichKeyIconCyan = "DiagnosticHint",
  WhichKeyIconGreen = "DiagnosticOk",
  WhichKeyIconGrey = "Normal",
  WhichKeyIconOrange = "DiagnosticWarn",
  WhichKeyIconPurple = "Constant",
  WhichKeyIconRed = "DiagnosticError",
  WhichKeyIconYellow = "DiagnosticWarn",
}

local aerial_symbol_kinds = {
  "Array",
  "Boolean",
  "Class",
  "Constant",
  "Constructor",
  "Enum",
  "EnumMember",
  "Event",
  "Field",
  "File",
  "Function",
  "Interface",
  "Key",
  "Method",
  "Module",
  "Namespace",
  "Null",
  "Number",
  "Object",
  "Operator",
  "Package",
  "Property",
  "String",
  "Struct",
  "TypeParameter",
  "Variable",
}

local aerial_links = {
  AerialNormal = "Normal",
  AerialNormalFloat = "NormalFloat",
  AerialLine = "Visual",
  AerialLineNC = "AerialLine",
  AerialGuide = "Comment",
  AerialPrivate = "Comment",
  AerialProtected = "Comment",
  AerialArrayIcon = "@constant",
  AerialBooleanIcon = "@boolean",
  AerialClassIcon = "@type",
  AerialConstantIcon = "@constant",
  AerialConstructorIcon = "@constructor",
  AerialEnumIcon = "@type",
  AerialEnumMemberIcon = "@variable.member",
  AerialEventIcon = "@type",
  AerialFieldIcon = "@variable.member",
  AerialFileIcon = "Directory",
  AerialFunctionIcon = "@function",
  AerialInterfaceIcon = "@type",
  AerialKeyIcon = "@type",
  AerialMethodIcon = "@function",
  AerialModuleIcon = "@module",
  AerialNamespaceIcon = "@module",
  AerialNullIcon = "@type",
  AerialNumberIcon = "@number",
  AerialObjectIcon = "@type",
  AerialOperatorIcon = "@operator",
  AerialPackageIcon = "@module",
  AerialPropertyIcon = "@property",
  AerialStringIcon = "@string",
  AerialStructIcon = "@type",
  AerialTypeIcon = "@type",
  AerialTypeParameterIcon = "@type",
  AerialVariableIcon = "@variable",
}

for _, kind in ipairs(aerial_symbol_kinds) do
  aerial_links["Aerial" .. kind] = "AerialNormal"
end
for i = 1, 9 do
  aerial_links["AerialGuide" .. i] = "AerialGuide"
end

local blink_groups = {
  { "BlinkCmpLabel", { "CmpItemAbbr", "Pmenu" } },
  { "BlinkCmpLabelDeprecated", { "CmpItemAbbrDeprecated", "PmenuExtra", "Pmenu" } },
  { "BlinkCmpLabelMatch", { "CmpItemAbbrMatch", "PmenuExtra", "Pmenu" } },
  { "BlinkCmpLabelDetail", { "CmpItemMenu", "PmenuExtra", "Pmenu" } },
  { "BlinkCmpLabelDescription", { "CmpItemMenu", "PmenuExtra", "Pmenu" } },
  { "BlinkCmpSource", { "CmpItemMenu", "PmenuExtra", "Pmenu" } },
  { "BlinkCmpKind", { "CmpItemKind", "PmenuKind", "Pmenu" } },
}

local function resolved(name) return vim.api.nvim_get_hl(0, { name = name, link = false }) end

local function has_visual(hl)
  for k in pairs(hl) do
    if k ~= "default" then return true end
  end
  return false
end

local function same_hl(a, b)
  for _, k in ipairs(hl_compare_keys) do
    if a[k] ~= b[k] then return false end
  end
  return true
end

local function without_bg(hl)
  local spec = {}
  for _, k in ipairs(hl_copy_keys) do
    if hl[k] ~= nil then spec[k] = hl[k] end
  end
  return spec
end

local function with_bg(hl, bg)
  local spec = without_bg(hl)
  if bg ~= nil then spec.bg = bg end
  return spec
end

local function add_missing_link(specs, group, target)
  if specs[group] ~= nil then return end
  if has_visual(resolved(group)) then return end
  specs[group] = { link = target }
end

local function add_blink_fallbacks(specs)
  local normal_float = resolved "NormalFloat"
  if not has_visual(normal_float) then normal_float = resolved "Normal" end
  local normal_float_bg = normal_float.bg

  for _, entry in ipairs(blink_groups) do
    local group, sources = entry[1], entry[2]
    local current = resolved(group)
    local hl = current
    if not has_visual(hl) then
      for _, source in ipairs(sources) do
        local candidate = resolved(source)
        if has_visual(candidate) then
          hl = candidate
          break
        end
      end
    end
    if has_visual(hl) and hl.bg ~= nil and hl.bg ~= normal_float_bg then specs[group] = without_bg(hl) end
  end
end

--- Capture Neovim's built-in defaults before any colorscheme is loaded.
function M.snapshot_defaults()
  for _, name in ipairs { "WinBar", "WinBarNC" } do
    default_highlights[name] = vim.deepcopy(resolved(name))
  end
end

--- Called from AstroUI's `highlights.init` on every ColorScheme event.
function M.highlights()
  local specs = {}
  local match_statusline_bg = statusline_bg_themes[vim.g.colors_name or ""] == true

  if match_statusline_bg then
    local normal = resolved "Normal"
    local statusline = resolved "StatusLine"
    if has_visual(statusline) then
      if statusline.bg ~= normal.bg then specs.StatusLine = with_bg(statusline, normal.bg) end
    elseif normal.bg ~= nil then
      specs.StatusLine = { fg = normal.fg, bg = normal.bg }
    end
  end

  for _, name in ipairs { "WinBar", "WinBarNC" } do
    local default = default_highlights[name]
    if default and same_hl(resolved(name), default) then specs[name] = { link = "Comment" } end
  end

  for group, target in pairs(whichkey_links) do
    add_missing_link(specs, group, target)
  end

  for group, target in pairs(aerial_links) do
    add_missing_link(specs, group, target)
  end

  add_blink_fallbacks(specs)
  return specs
end

return M
