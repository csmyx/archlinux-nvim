# AstroNvim Template

**NOTE:** This is for AstroNvim v6+

A template for getting started with [AstroNvim](https://github.com/AstroNvim/AstroNvim)

## ⌨️ 自定义快捷键

> `Leader` 为空格键（Space），`LocalLeader` 为逗号（`,`）。  
> 以下汇总当前配置中自定义或改写过的快捷键，重点覆盖近期新增功能；未列出的按键保持 AstroNvim 默认行为。

### 多光标（Multicursor）

| 模式 | 快捷键 | 说明 |
| --- | --- | --- |
| Visual | `<C-n>` | 将下一个相同文本加入 multicursor；可连续按逐个添加，匹配到末尾后回绕 |
| Visual | `<C-p>` | 移除最后一个由 `<C-n>` 添加的匹配光标 |
| Normal | `Q` | 在当前 cursor 位置切换一个 multicursor（原生） |
| Normal | `zq{motion}` | 按 motion 在所有匹配处放置 cursor，如 `zq/foo<CR>`、`zqgn`、`zq*`（原生） |
| Normal | `q=` | 切换 multicursor follow mode |
| Normal | `]c` / `[c` | 跳到下一个 / 上一个 multicursor |
| Normal | `]C` / `[C` | 跳到下一个 / 上一个 chunk（Git hunk 或 diff hunk） |
| Normal | `<Leader>xm` | 将当前 buffer 的 multicursor 位置导出到 quickfix |
| Normal | `gQ` | 恢复上一次 multicursor 会话（原生） |

### Jumplist / Changelist 与历史跳转

| 模式 | 快捷键 | 说明 |
| --- | --- | --- |
| Normal | `<Leader>jo` | 跳到更旧的历史位置（`<C-o>`） |
| Normal | `<Leader>ji` | 跳到更新的历史位置（`<C-i>`） |
| Normal | `<Leader>jl` / `<Leader>fj` | 打开 jumplist picker |
| Normal | `<Leader>fe` | 打开 changelist picker |
| Normal | `<Leader>jm` | 标记当前 jumplist checkpoint |
| Normal | `<Leader>jM` | 将 jumplist 缩减到 mark checkpoint |
| Normal | `<Leader>jr` | 将 jumplist 缩减到当前 checkpoint，丢弃 forward jumps |
| Normal | `<Leader>jc` | 清空整个 jumplist |
| Normal | `<Leader>jt` | 切换 jumplist quiet mode（默认关闭） |
| Normal | `<A-Left>` / `<A-Right>` | jumplist 后退 / 前进（等价 `<C-o>` / `<C-i>`） |

Quiet mode 默认关闭；开启后以下高频噪声键不会写入 jumplist：`n`、`N`、`*`、`#`、`gg`、`G`、`H`、`M`、`L`。

### Quickfix 与引用跳转

| 模式 | 快捷键 | 说明 |
| --- | --- | --- |
| Normal | `<Leader>f/` | 在当前文件内搜索，匹配项写入 quickfix，焦点保持在编辑窗口 |
| Normal | `]q` / `[q` | 下一个 / 上一个 quickfix 项（循环跳转） |
| Normal | `<A-]>` / `<A-[>` | 同上，quickfix 循环跳转 |
| Quickfix | `<CR>` | 跳到光标所在的 quickfix 条目 |
| Normal | `grr` | 高亮当前符号的所有 LSP references，并打开 quickfix |
| Normal | `]r` / `[r` | 当前文件内下一个 / 上一个引用 |
| Normal | `<A-n>` / `<A-p>` | 同上，当前文件内引用跳转 |
| Normal | `]R` / `[R` | 全局（跨文件）下一个 / 上一个引用 |
| Normal | `<A-N>` / `<A-P>` | 同上，全局引用跳转 |

### LSP、符号与调用链

| 模式 | 快捷键 | 说明 |
| --- | --- | --- |
| Normal（LSP） | `K` | 显示当前符号 hover 信息；无 LSP 时 `K` 被禁用 |
| Normal / Visual | `<Leader>kh` | 查看光标下单词 / 选中文本的 man 帮助 |
| Normal | `grd` | 跳转定义（definition） |
| Normal | `grt` | 跳转类型定义（type definition） |
| Normal | `grD` | 跳转声明（declaration） |
| Normal | `gri` | 跳转实现（implementation） |
| Normal | `grs` | 查看当前 buffer 的 document symbols |
| Normal | `grr` | 高亮 LSP references 并打开 quickfix |
| Normal | `<Leader>ld` / `<Leader>lt` | 预览定义 / 预览类型定义 |
| Normal | `<Leader>le` | 打开当前行的诊断浮窗 |
| Normal | `<Leader>li` | 搜索 implementations |
| Normal | `<Leader>ls` | 搜索 document symbols |
| Normal | `<Leader>lS` | 搜索 workspace symbols（实时） |
| Normal | `<Leader>lo` | 切换 symbols outline（Aerial） |
| Normal | `<Leader>lr` | 搜索当前符号的 references |
| Normal | `<Leader>ln` | 重命名当前符号 |
| Normal | `<Leader>lI` | 打开 `:checkhealth vim.lsp` |
| Normal | `<Leader>lN` | 查看 Null-ls 信息 |
| Normal | `<Leader>uY` | 切换当前 buffer 的 LSP semantic highlight |
| Normal | `<Leader>lc` / `<Leader>lC` | 调用链：查调用者（incoming）/ 查被调用者（outgoing） |
| Tracegraph | `<C-q>` | 将当前可见调用树导出到 quickfix |
| Normal（clangd） | `<Leader>lH` | 在源文件与头文件之间切换 |

### Tree-sitter 选区与容器跳转

| 模式 | 快捷键 | 说明 |
| --- | --- | --- |
| Normal / Visual | `<A-o>` | 将选区扩展到父节点（Helix 风格） |
| Visual | `<A-i>` | 将选区收缩到子节点 |
| Normal / Visual | `<A-j>` / `<A-k>` | 选择下一个 / 上一个兄弟节点 |
| Normal / Visual | `<A-J>` / `<A-K>` | 将下一个 / 上一个兄弟节点纳入选区 |
| Normal | `<A-m>` | 跳到外层 AST 容器节点（块 / 函数 / 类 / 结构体） |
| Normal | `<A-M>` | 向内跳回上一个容器位置 |

`<A-m>` / `<A-M>` 在没有 tree-sitter parser 时会回退到 Vim 内置的 `]}` / `[{` 括号跳转。

### 搜索、替换与文件操作

| 模式 | 快捷键 | 说明 |
| --- | --- | --- |
| Normal | `<Leader>kf` | 使用 fff 查找文件 |
| Normal | `<Leader>kg` | 使用 fff 实时 grep |
| Normal | `<Leader>kz` | 使用 fff 实时模糊搜索（fuzzy / plain） |
| Normal | `<Leader>kc` | 使用 fff 搜索当前光标下单词 |
| Normal | `<Leader>kl` | 使用 Flash 标签跳转到当前屏幕可见行 |
| Normal | `<Leader>kr` | 进入 Vim 替换命令快捷输入（`:%s///gcI`） |
| Visual | `<Leader>r` | 在选中范围内替换（`:s///gcI`） |
| Visual | `<Leader>s` | 在选中行范围内打开 GrugFar 搜索替换 |
| Normal | `<Leader>W` | 保存但不触发自动格式化（单次） |
| Normal / Visual | `gx` | 用 Chrome 打开 URL；其他路径交给系统默认处理器 |
| Normal / Visual | `<Leader>ky` | 复制当前行（Visual 模式下为选区最后一行）的绝对路径与行号（`/abs/path:line`），可在 Neovim 中用 `gF` 跳转；支持 `"{register}` 前缀指定寄存器 |
| Normal / Visual | `<Leader>ke` | 读取寄存器中的 `path[:line]` 并打开跳转；默认读取系统剪贴板 `+`，支持 `"{register}` 前缀指定寄存器（如 `"a<Leader>ke`） |
| Normal / Visual | `<Leader>kY` | 复制当前选区 / 当前行的上下文信息 |
| Normal | `<Leader>E` | 在 Neo-tree 中显示当前文件，并以文件目录为临时 cwd |
| Normal | `<Leader>yc` | 在 Neovim 当前工作目录打开 Yazi |
| Normal | `<Leader>yt` | 恢复上一次 Yazi 会话 / 切换 Yazi |

### 书签（Bookmarks）

| 模式 | 快捷键 | 说明 |
| --- | --- | --- |
| Normal | `<Leader>mm` | 切换当前行书签 |
| Normal | `<Leader>ma` | 为当前书签添加注释 |
| Normal | `<Leader>ml` | 打开项目书签 picker |
| Normal | `<Leader>mL` | 打开当前文件书签 picker |
| Normal | `<Leader>ms` | 切换项目书签作用域 |
| Normal | `<Leader>mc` | 清除当前 buffer 的书签 |
| Normal | `<Leader>mC` | 清除所有书签 |
| Normal | `]M` / `[M` | 下一个 / 上一个文件书签（当前文件） |
| Normal | `]m` / `[m` | 下一个 / 上一个项目书签 |

### 窗口、Buffer、滚动与终端

| 模式 | 快捷键 | 说明 |
| --- | --- | --- |
| Normal | `]b` / `[b` | 下一个 / 上一个 buffer |
| Normal / Visual | `<A-l>` / `<A-h>` | 下一个 / 上一个 buffer |
| Normal | `<Leader>bd` | 从 tabline / buffer picker 关闭 buffer |
| Normal | `<A-q>` | 关闭其他所有窗口（`:only`） |
| Normal / Visual | `gh` / `gl` | 跳到行首 / 行尾 |
| Normal / Visual | `gm` | 跳到匹配的括号 |
| Normal / Visual | `<C-e>` / `<C-y>` | 向上 / 向下滚动 4 行 |
| Normal / Visual | `zl` / `zh` | 向右 / 向左滚动 4 列 |
| Normal / Visual | `<C-S-L>` / `<C-S-H>` | 向右 / 向左滚动 4 列 |
| Normal | `<Leader>tt` | 切换 ToggleTerm 标签页终端 |
| Normal | `<Leader>tl` | 在标签页中打开 lazygit |
| Normal | `<Leader>tb` | 在标签页中打开 btop（需已安装） |
| Normal | `<Leader>to` | 在标签页中打开 opencode（需已安装） |
| Normal | `<C-\>` | 切换右侧垂直终端（宽 80 列） |
| Normal | `<Leader>uz` | 切换 Zen 模式 |
| Normal | `<Leader>uZ` | 切换颜色高亮（color highlight） |
| Normal | `<Leader>uI` | 切换状态栏多余信息显示（LSP/AI 与进度条，默认关闭） |
| Terminal | `<A-n>` | 从终端模式返回 Normal 模式 |
| Command-line | `<A-b>` / `<A-f>` | 命令行光标左移 / 右移 |

### 代码折叠（nvim-origami）

| 模式 | 快捷键 | 说明 |
| --- | --- | --- |
| Normal | `zc` / `zo` / `za` | 原生折叠 / 展开 / 切换当前折叠 |
| Normal | `zM` / `zR` | 原生关闭所有折叠 / 打开所有折叠 |

> 打开文件时会通过 LSP 自动折叠注释与 import 块；折叠行末尾显示行数、诊断和 git 改动数量。`nvim-origami` 的 `h`/`l`/`^`/`$` 折叠映射已关闭，保持原生水平移动行为。

### 剪贴板（Neovide）

| 模式 | 快捷键 | 说明 |
| --- | --- | --- |
| Normal / Visual | `<C-S-v>` | 粘贴系统剪贴板内容 |
| Insert | `<C-S-v>` | 插入系统剪贴板内容（不触发自动缩进） |
| Command-line | `<C-S-v>` | 在命令行插入系统剪贴板内容 |
| Terminal | `<C-S-v>` | 向终端粘贴系统剪贴板内容 |

### AI（Minuet）

| 模式 | 快捷键 | 说明 |
| --- | --- | --- |
| Normal | `<Leader>aa` | 切换当前 buffer 的 AI 自动补全 |
| Normal | `<Leader>ap` | 预测下一处编辑（Duet） |
| Normal | `<Leader>ay` | 应用预测的编辑 |
| Normal | `<Leader>ad` | 忽略预测的编辑 |
| Insert | `<A-a>` | 接受完整 AI 建议 |
| Insert | `<A-l>` | 接受当前行建议 |
| Insert | `<A-w>` | 接受一个单词建议 |
| Insert | `<A-m>` | 接受 n 行建议 |
| Insert | `<A-n>` | 下一个建议 / 触发建议 |
| Insert | `<A-p>` | 上一个建议 |
| Insert | `<A-d>` | 关闭 AI 建议 |

### Dashboard 启动页

| 按键 | 说明 |
| --- | --- |
| `n` | 新建文件（`<Leader>n`） |
| `f` | 查找文件（`<Leader>ff`） |
| `r` | 最近文件（`<Leader>fo`） |
| `p` | 项目（`<Leader>fp`） |
| `b` | 书签（`<Leader>f'`） |
| `s` | 上一次会话（`<Leader>Sl`） |

### 宏与其他约定

| 模式 | 快捷键 | 说明 |
| --- | --- | --- |
| Normal | `qm{寄存器}` | 开始录制宏（替代原来的 `q{寄存器}`） |
| Normal | `qM{寄存器}` | 执行宏（替代原来的 `@{寄存器}`） |
| Normal | `q` | 录制中用于停止录制；非录制状态下单按 `q` 被禁用 |
| Normal | `q:` / `q/` / `q?` | 命令历史窗口 / 搜索历史 / 反向搜索历史 |

> 已禁用 `<C-Q>` 防止误触强制退出；`gO`、`gy`、`gD`、`gI` 被禁用，相关操作统一使用 `gr*` 前缀（文档符号使用 `grs`）。

## 🧰 自定义命令

| 命令 | 说明 |
| --- | --- |
| `:CopyCmd {command}` | 执行 Ex 命令并将其输出复制到系统剪贴板，例如 `:CopyCmd pwd`、`:CopyCmd version`、`:CopyCmd messages` |

## 🎨 主题与界面适配

### 状态栏背景与主编辑区一致

`lua/theme_fallbacks.lua` 中的 `statusline_bg_themes` 控制哪些主题会把 `StatusLine` 背景同步为当前 `Normal` 背景：

```lua
local statusline_bg_themes = {
  astrodark = true,
  dracula = true,
}
```

- 当前仅有 `astrodark` 和 `dracula` 启用该适配；其它主题保留主题自带的 `StatusLine` 背景。
- 需要给新主题启用时，添加一行 `主题名 = true` 即可；主题名以 `:echo vim.g.colors_name` 为准。
- 移除对应行即可关闭该主题的状态栏背景适配。

同一个通用兜底层还会补齐主题遗漏或被 `hi clear` 清空的 `WinBar`/`WinBarNC`、`WhichKey*`、`Aerial*`、`BlinkCmp*` 高亮组；主题自己显式定义的高亮组不会被覆盖。

### Dracula 柔和深色方案

Dracula 的深色背景层次、柔和前景/语法色以及状态栏配色由 `lua/dracula_skin.lua` 统一控制：

```lua
M.enabled = true
```

- `M.enabled = true`：启用自定义柔和深色方案（更深背景、失焦窗口更暗、语法色去饱和）。
- `M.enabled = false` 或注释该行：恢复 Dracula 原始配色。
- 该开关只控制配色皮肤；`@variable.member -> @property` 的字段颜色修复、Zig 常量图标适配等语义修复仍然保留。

### LSP 符号列表

- Snacks picker 的 LSP symbols 名称统一使用窗口前景色，不再按 Treesitter 语法染成多种颜色；种类图标仍保留各自颜色。
- Aerial 与 Snacks picker 中 Zig 的 `Constant` 符号图标使用 `@type` 颜色，以匹配 zls 在编辑器中给 `const ServerError = error{...}` 的浅蓝色类型高亮；其它语言的 `Constant` 图标保持 `@constant`。

## 🛠️ Installation

#### Make a backup of your current nvim and shared folder

```shell
mv ~/.config/nvim ~/.config/nvim.bak
mv ~/.local/share/nvim ~/.local/share/nvim.bak
mv ~/.local/state/nvim ~/.local/state/nvim.bak
mv ~/.cache/nvim ~/.cache/nvim.bak
```

#### Create a new user repository from this template

Press the "Use this template" button above to create a new repository to store your user configuration.

You can also just clone this repository directly if you do not want to track your user configuration in GitHub.

#### Clone the repository

```shell
git clone https://github.com/<your_user>/<your_repository> ~/.config/nvim
```

#### Start Neovim

```shell
nvim
```
