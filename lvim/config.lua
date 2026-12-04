-- Read the docs: https://www.lunarvim.org/docs/configuration
-- Example configs: https://github.com/LunarVim/starter.lvim
-- Video Tutorials: https://www.youtube.com/watch?v=sFA9kX-Ud_c&list=PLhoH5vyxr6QqGu0i7tt_XoVK9v-KvZ3m6
-- Forum: https://www.reddit.com/r/lunarvim/
-- Discord: https://discord.com/invite/Xb9B4Ny

-- Neovim 0.11+ passes each predicate/directive capture as a LIST of nodes,
-- but the nvim-treesitter commit LunarVim pins still expects a single node,
-- which throws "attempt to call method 'parent'" from the highlighter on every
-- redraw. Wrap only nvim-treesitter's handlers so they receive single nodes.
do
  local q = vim.treesitter.query
  local function normalize(match)
    local m = {}
    for id, v in pairs(match) do
      m[id] = (type(v) == "table" and v[#v]) or v
    end
    return m
  end
  for _, name in ipairs({ "add_predicate", "add_directive" }) do
    local orig = q[name]
    q[name] = function(pname, handler, opts)
      local src = debug.getinfo(2, "S").source
      if src:find("nvim%-treesitter/query_predicates", 1) then
        local h = handler
        handler = function(match, ...) return h(normalize(match), ...) end
      end
      return orig(pname, handler, opts)
    end
  end
end

lvim.plugins = {
  {
    "catppuccin/nvim",
    name = "catppuccin",
  },

}
-- Default Copy Paste keybinds
vim.keymap.set({ "n", "v" }, "<D-c>", '"+y')
vim.keymap.set({ "n", "v" }, "<D-v>", '"+p')
vim.keymap.set("i", "<D-v>", '<Esc>"+pa')

-- Undo redo
vim.keymap.set("n", "<D-z>", "u")
vim.keymap.set("n", "<D-S-z>", "<C-r>")

-- Use system clipboard
vim.opt.clipboard = "unnamedplus"

-- Disable treesitter provider in vim-illuminate to avoid locals.lua error
lvim.builtin.illuminate.options = {
  providers = { "lsp", "regex" },
}

lvim.colorscheme = "catppuccin-mocha"
lvim.transparent_window = true

