-- A small Neovim: what 0.12 can do by itself, and a few plugins for the rest.
--   lua/plugins.lua    what is installed          lua/languages.lua   completion, errors, formatting, debugging
--   lua/keys.lua       every key                  lua/bar.lua         the lines at the top and the bottom
--   colors/dots.lua    the look                   keys.md             the list of keys (:Keys, or ? on the start screen)
--   lua/papers.lua     PDFs, a page at a time
--   pack/own           plugins made here: remote.nvim, for work on other computers
vim.loader.enable()
vim.g.mapleader = " "
-- Plugins written in these languages: there are none, and looking for them takes time.
for _, name in ipairs({ "python3", "ruby", "perl", "node" }) do vim.g["loaded_" .. name .. "_provider"] = 0 end

-- Your own programs, also when this wasn't started from a terminal
for _, folder in ipairs({ "/.cargo/bin", "/.local/bin" }) do
    if not (":" .. vim.env.PATH .. ":"):find(":" .. vim.env.HOME .. folder .. ":", 1, true) then vim.env.PATH = vim.env.HOME .. folder .. ":" .. vim.env.PATH end
end

local o = vim.o
o.number, o.relativenumber = true, true
o.signcolumn, o.cursorline = "yes", true
o.expandtab, o.shiftwidth, o.tabstop, o.shiftround = true, 4, 4, true
o.ignorecase, o.smartcase = true, true
o.wrap, o.linebreak, o.breakindent = false, true, true
o.scrolloff, o.sidescrolloff = 6, 8
o.splitright, o.splitbelow, o.splitkeep = true, true, "screen"
o.undofile, o.swapfile = true, false -- undo works after closing a file, too
o.updatetime, o.timeoutlen = 250, 400
o.confirm = true                     -- asks instead of refusing to close
o.mouse, o.mousemodel = "a", "extend"
o.termguicolors, o.winborder, o.pumheight = true, "rounded", 12
o.showmode, o.ruler, o.laststatus, o.showtabline = false, false, 3, 2
o.list, o.fillchars = true, "eob: ,fold: ,foldopen:⌄,foldclose:›,foldsep: ,diff:╱"
vim.opt.listchars = { tab = "  ", trail = "·", nbsp = "␣" }
o.foldmethod, o.foldexpr, o.foldtext, o.foldlevelstart = "expr", "v:lua.vim.treesitter.foldexpr()", "", 99
o.sessionoptions = "buffers,curdir,folds,help,tabpages,winsize,terminal"
o.guicursor = "n-v-c-sm:block-Cursor,i-ci-ve-t:ver25-Cursor,r-cr-o:hor20-Cursor"
vim.opt.shortmess:append("I")
vim.schedule(function() o.clipboard = "unnamedplus" end) -- copy and paste with every other app

vim.cmd.colorscheme("dots")
require("bar")
require("plugins")
require("keys")
require("languages")
if not vim.env.NVIM_REMOTE then require("papers") end

local on = function(events, run, more) vim.api.nvim_create_autocmd(events, vim.tbl_extend("force", { group = vim.api.nvim_create_augroup("own" .. vim.inspect(events), {}), callback = run }, more or {})) end
on("TextYankPost", function() vim.hl.on_yank({ timeout = 160 }) end)
-- A file opens where you left it.
on("BufReadPost", function(e)
    local at = vim.api.nvim_buf_get_mark(e.buf, '"')
    if vim.bo[e.buf].filetype ~= "gitcommit" and at[1] > 0 and at[1] <= vim.api.nvim_buf_line_count(e.buf) then pcall(vim.api.nvim_win_set_cursor, 0, at) end
end)
-- Something else changed the file, such as Claude or git.
on({ "FocusGained", "TermLeave", "CursorHold" }, function() if vim.fn.getcmdwintype() == "" then vim.cmd.checktime() end end)
on("FileType", function(e)
    vim.wo.wrap = true
    vim.keymap.set({ "n", "x" }, "j", "gj", { buffer = e.buf })
    vim.keymap.set({ "n", "x" }, "k", "gk", { buffer = e.buf })
end, { pattern = { "markdown", "text", "gitcommit", "tex" } })
on("FileType", function() vim.bo.shiftwidth, vim.bo.tabstop = 2, 2 end, { pattern = { "javascript", "javascriptreact", "typescript", "typescriptreact", "json", "jsonc", "css", "html", "yaml" } })
