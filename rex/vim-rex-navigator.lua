-- vim-rex-navigator: the Rex half.
--
-- Binds ctrl+h/j/k/l so that, when the focused pane is running Vim or Neovim,
-- the key goes through to it, and otherwise Rex moves focus to the pane in that
-- direction. The Vim half (plugin/rex_navigator.vim) moves between Vim splits
-- and hands off to Rex with `rex focus` at the edge of the Vim layout.
--
-- In ~/.config/rex/init.lua:
--
--   require("vim-rex-navigator").setup()
--
-- See README.md for installing it and for every option.

local M = {}

local TERMINAL = "com.superlogical.terminal"

M.defaults = {
  -- One key or a list of keys for each direction. Use false to bind nothing.
  keys = {
    left = "ctrl+h",
    down = "ctrl+j",
    up = "ctrl+k",
    right = "ctrl+l",
  },
  -- Continue from the other side at the edge of the layout, as tmux does.
  -- Set it to false here and g:rex_navigator_no_wrap = 1 in Vim to stop at
  -- the edge instead.
  wrap = true,
  -- Extra program names that should receive the keys, for example
  -- { "ssh", "mosh" } when every pane you SSH from runs Vim on the far side.
  programs = {},
  -- Replace the whole check. Called with the pane's foreground process, as
  -- com.superlogical.terminal.process reports it; return true to send the key
  -- to the program.
  is_vim = nil,
}

-- The program names vim-tmux-navigator's default pattern matches:
-- (\S+/)?g?\.?(view|l?n?vim?x?|fzf)(diff)?(-wrapped)?
local function default_name_matches(name)
  name = name:lower():gsub("^.*/", ""):gsub("^%-", "")
  name = name:gsub("%-wrapped$", ""):gsub("diff$", "")
  for _, candidate in ipairs({ name, (name:gsub("^g", "", 1)) }) do
    candidate = candidate:gsub("^%.", "", 1)
    if candidate == "view" or candidate == "fzf" or candidate:match("^l?n?vim?x?$") then
      return true
    end
  end
  return false
end

local function process_names(proc)
  local names = {}
  for _, field in ipairs({ "name", "argv0", "invoked_path", "path" }) do
    if type(proc[field]) == "string" and proc[field] ~= "" then
      names[#names + 1] = proc[field]
    end
  end
  return names
end

function M.make_is_vim(opts)
  if opts.is_vim then
    return opts.is_vim
  end
  local extra = {}
  for _, program in ipairs(opts.programs or {}) do
    extra[program:lower()] = true
  end
  return function(proc)
    for _, name in ipairs(process_names(proc)) do
      local base = name:lower():gsub("^.*/", ""):gsub("^%-", "")
      if extra[base] or default_name_matches(name) then
        return true
      end
    end
    return false
  end
end

-- Whether the focused pane's foreground program should get the key itself.
local function pane_wants_key(is_vim)
  local info = rex.block.call(TERMINAL, "process", {})
  if type(info) ~= "table" or type(info.foreground) ~= "table" then
    -- Not a terminal, or nothing is running: let Rex move focus.
    return false
  end
  return is_vim(info.foreground) == true
end

local function as_list(value)
  if value == nil or value == false then
    return {}
  end
  if type(value) == "table" then
    return value
  end
  return { value }
end

function M.setup(user_opts)
  user_opts = user_opts or {}
  local opts = {}
  for k, v in pairs(M.defaults) do
    opts[k] = v
  end
  for k, v in pairs(user_opts) do
    opts[k] = v
  end
  local keys = {}
  for direction, key in pairs(M.defaults.keys) do
    keys[direction] = key
  end
  for direction, key in pairs(user_opts.keys or {}) do
    keys[direction] = key
  end

  local is_vim = M.make_is_vim(opts)

  for _, direction in ipairs({ "left", "down", "up", "right" }) do
    for _, key in ipairs(as_list(keys[direction])) do
      rex.bind(key, function()
        -- Returning false leaves the key unhandled, so Rex sends it on to the
        -- program in the pane.
        return M.navigate(direction, is_vim, opts.wrap)
      end)
    end
  end
end

-- Move focus in direction unless the focused pane runs Vim. Returns true when
-- it moved focus, false when the key belongs to the program.
function M.navigate(direction, is_vim, wrap)
  if pane_wants_key(is_vim) then
    return false
  end
  rex.session.focus_direction({ direction = direction, wrap = wrap })
  return true
end

-- Exposed for tests.
M._default_name_matches = default_name_matches

return M
