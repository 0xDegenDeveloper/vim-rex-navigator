Vim Rex Navigator
=================

Move between Vim splits and [Rex](https://www.superlogical.com/rex) panes
seamlessly with one set of hotkeys. This is the Rex counterpart of
[vim-tmux-navigator][], and it works the same way, so the keys, commands and
options will be familiar if you have used that plugin.

Usage
-----

- `<ctrl-h>` => Left
- `<ctrl-j>` => Down
- `<ctrl-k>` => Up
- `<ctrl-l>` => Right

You don't need a prefix key first.

How it works
------------

There are two halves, as with vim-tmux-navigator:

- **Rex** binds ctrl+h/j/k/l to a Lua function. If the focused pane is running
  Vim (or Neovim, fzf and friends), the function leaves the key unhandled, so
  Rex sends it on to the program. Otherwise it moves Rex focus that way.
- **Vim** maps ctrl+h/j/k/l to `wincmd`. When there is no Vim split in that
  direction, it runs `rex focus <direction>` so Rex moves to the next pane.

Vim knows it is inside Rex because Rex sets `REX_BLOCK` in every pane. Outside
Rex the mappings just move between Vim splits.

Installation
------------

### Vim

With [vim-plug][]:

``` vim
Plug '0xDegenDeveloper/vim-rex-navigator'
```

Or with Vim 8+ packages:

```
git clone https://github.com/0xDegenDeveloper/vim-rex-navigator ~/.vim/pack/plugins/start/vim-rex-navigator
```

### lazy.nvim

``` lua
{
  "0xDegenDeveloper/vim-rex-navigator",
  cmd = {
    "RexNavigateLeft",
    "RexNavigateDown",
    "RexNavigateUp",
    "RexNavigateRight",
    "RexNavigatorProcessList",
  },
  keys = {
    { "<c-h>", "<cmd><C-U>RexNavigateLeft<cr>" },
    { "<c-j>", "<cmd><C-U>RexNavigateDown<cr>" },
    { "<c-k>", "<cmd><C-U>RexNavigateUp<cr>" },
    { "<c-l>", "<cmd><C-U>RexNavigateRight<cr>" },
  },
}
```

LazyVim maps ctrl+h/j/k/l to window moves by default. It skips its own
mappings for keys a plugin spec declares in `keys`, so the spec above wins.

### Using it alongside vim-tmux-navigator

If you also use tmux, you probably map ctrl+h/j/k/l to `:TmuxNavigate*`
somewhere, such as LazyVim's `lua/config/keymaps.lua`. That file loads last, so
its mappings win, and inside Rex ctrl+h then only moves between Vim splits.
Load both plugins at startup (`lazy = false`, no `keys`) and choose by where
Vim is running:

``` lua
local nav = (vim.env.TMUX == nil and vim.env.REX_BLOCK ~= nil) and "Rex" or "Tmux"
vim.keymap.set("n", "<c-h>", "<cmd>" .. nav .. "NavigateLeft<CR>", { silent = true })
vim.keymap.set("n", "<c-j>", "<cmd>" .. nav .. "NavigateDown<CR>", { silent = true })
vim.keymap.set("n", "<c-k>", "<cmd>" .. nav .. "NavigateUp<CR>", { silent = true })
vim.keymap.set("n", "<c-l>", "<cmd>" .. nav .. "NavigateRight<CR>", { silent = true })
```

tmux wins when you run tmux inside Rex, since tmux is then the inner layer.

### Rex

Rex has no plugin manager, but it doesn't need one: the Vim install above
already put the Rex half on disk. Add this to `~/.config/rex/init.lua` to load
it from there:

``` lua
-- vim-rex-navigator: load the copy your Vim plugin manager installed.
local home = os.getenv("HOME")
local data = os.getenv("XDG_DATA_HOME") or (home .. "/.local/share")
for _, dir in ipairs({
  data .. "/nvim/lazy/vim-rex-navigator",                   -- lazy.nvim
  data .. "/nvim/plugged/vim-rex-navigator",                -- vim-plug, Neovim
  home .. "/.vim/plugged/vim-rex-navigator",                -- vim-plug, Vim
  home .. "/.vim/pack/plugins/start/vim-rex-navigator",     -- Vim packages
}) do
  package.path = dir .. "/rex/?.lua;" .. package.path
end
local ok, navigator = pcall(require, "vim-rex-navigator")
if ok then
  navigator.setup()
end
```

If your plugin manager keeps plugins somewhere else, add that directory to the
list. The `pcall` keeps the rest of your Rex config working on a machine where
the plugin isn't installed yet.

Then reload Rex's config (Reload Config in Rex, or `rex config reload`) and
check that ctrl+h is bound:

```
rex keymap | grep ctrl+h
```

The Rex config is read by the Rex server, so on a remote host put this in that
host's `~/.config/rex/init.lua`, with the Vim plugin installed there too.

The Vim half calls the `rex` command, so it must be on your `PATH` (or see
`g:rex_navigator_executable` below).

Configuration
-------------

### Rex

Pass options to `setup`:

``` lua
require("vim-rex-navigator").setup({
  -- One key or a list of keys per direction; false binds nothing.
  keys = {
    left = { "ctrl+h", "ctrl+left" },
    down = "ctrl+j",
    up = "ctrl+k",
    right = "ctrl+l",
  },
  -- Stop at the edge of the layout instead of wrapping (default true).
  wrap = false,
  -- Extra programs that should receive the keys.
  programs = { "ssh" },
})
```

Change the Vim mappings to match when you change the keys.

#### Detecting Vim

By default the keys go to any program whose name vim-tmux-navigator's default
pattern matches: `vi`, `vim`, `nvim`, `lvim`, `gvim`, `view`, `vimdiff`,
`fzf`, and the same names with `-wrapped` (Nix). Add names with `programs`, or
replace the check with your own function:

``` lua
require("vim-rex-navigator").setup({
  is_vim = function(proc)
    -- proc is the pane's foreground process: name, argv0, path, pid, ...
    return proc.name == "nvim" or proc.name == "hx"
  end,
})
```

`:RexNavigatorProcessList` in Vim shows what Rex reports for the pane.

### Vim

#### Custom key bindings

``` vim
let g:rex_navigator_no_mappings = 1

nnoremap <silent> {Left-Mapping} :<C-U>RexNavigateLeft<cr>
nnoremap <silent> {Down-Mapping} :<C-U>RexNavigateDown<cr>
nnoremap <silent> {Up-Mapping} :<C-U>RexNavigateUp<cr>
nnoremap <silent> {Right-Mapping} :<C-U>RexNavigateRight<cr>
```

#### Autosave on leave

Value  | Behavior
------ | ------
1      | `:update` (write the current buffer, but only if changed)
2      | `:wall` (write all buffers)

``` vim
let g:rex_navigator_save_on_switch = 2
```

#### Disable wrapping

Rex wraps around at the edge by default, like tmux. To stop at the edge, set
`wrap = false` in Rex and this in Vim:

``` vim
let g:rex_navigator_no_wrap = 1
```

#### rex executable

``` vim
let g:rex_navigator_executable = '/path/to/rex'
```

SSH and remote machines
-----------------------

Rex sees the program its pane started. If you `ssh` from a Rex pane and run Vim
on the far side, Rex sees `ssh`, not Vim. This is the same limitation
vim-tmux-navigator has with nested tmux. Two ways round it:

- Connect Rex itself to the other machine (`rex hosts`), so its panes run Vim
  directly. The Rex config there needs this plugin, and `rex` must be on the
  `PATH` there.
- Add `programs = { "ssh", "mosh" }` if Vim is what you run over SSH. You then
  can't leave that pane with ctrl+h/j/k/l.

Not yet supported
-----------------

These vim-tmux-navigator features don't have a Rex version yet:
`<ctrl-\>` (previous pane), the zoom options, and terminal-mode mappings.

Testing
-------

```
rex do tests/is_vim_test.lua
```

[vim-tmux-navigator]: https://github.com/christoomey/vim-tmux-navigator
[vim-plug]: https://github.com/junegunn/vim-plug
