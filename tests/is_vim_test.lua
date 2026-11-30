-- Run with: rex do tests/is_vim_test.lua
local dir = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("[^/]*$", "")
local nav = dofile(dir .. "../rex/vim-rex-navigator.lua")

local yes = { "vim", "nvim", "vi", "view", "vimdiff", "nvimdiff", "gvim", "lvim",
  "vimx", "fzf", ".nvim-wrapped", "/opt/homebrew/bin/nvim", "-nvim", "NVIM" }
local no = { "zsh", "bash", "-zsh", "ssh", "node", "claude", "less", "vimtutor-x", "nv", "helix", "g" }

local failures = {}
for _, n in ipairs(yes) do
  if not nav._default_name_matches(n) then failures[#failures + 1] = "should match: " .. n end
end
for _, n in ipairs(no) do
  if nav._default_name_matches(n) then failures[#failures + 1] = "should not match: " .. n end
end

local is_vim = nav.make_is_vim({ programs = { "ssh" } })
if not is_vim({ name = "ssh" }) then failures[#failures + 1] = "programs option: ssh" end
if not is_vim({ name = "2.1.0", argv0 = "/usr/local/bin/nvim" }) then failures[#failures + 1] = "argv0 fallback" end
if nav.make_is_vim({})({ name = "ssh" }) then failures[#failures + 1] = "ssh without option" end

if #failures > 0 then error(table.concat(failures, "\n")) end
return "ok"
