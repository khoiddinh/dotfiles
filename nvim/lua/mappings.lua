require "nvchad.mappings"

-- add yours here

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")

-- map({ "n", "i", "v" }, "<C-s>", "<cmd> w <cr>")

-- Default Copy Paste keybinds
map({ "n", "v" }, "<D-c>", '"+y')
map({ "n", "v" }, "<D-v>", '"+p')
map("i", "<D-v>", '<Esc>"+pa')

-- Undo redo
map("n", "<D-z>", "u")
map("n", "<D-S-z>", "<C-r>")
