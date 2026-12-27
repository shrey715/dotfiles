-- Every key. Space is the leader: press it and wait, and the choices show up.
local map = function(modes, keys, run, about, more) vim.keymap.set(modes, keys, run, vim.tbl_extend("force", { desc = about }, more or {})) end
local pick = function(what, options) return function() Snacks.picker[what](options) end end
local sessions = require("sessions")

-- As in VS Code
map({ "n", "i", "x" }, "<C-s>", "<Cmd>write<CR><Esc>", "Save")
map("n", "<C-p>", pick("files"), "Find a file")
map({ "n", "t" }, "<C-`>", function() Snacks.terminal() end, "Terminal")
map("n", "<F2>", vim.lsp.buf.rename, "Rename everywhere")
map("n", "<F12>", pick("lsp_definitions"), "Go to definition")
map("n", "<S-F12>", pick("lsp_references"), "Find references")
map("n", "<F5>", function() debugging().continue() end, "Start debugging, or go on")
map("n", "<F9>", function() debugging().toggle_breakpoint() end, "Breakpoint")
map("n", "<F10>", function() debugging().step_over() end, "Step over")
map("n", "<F11>", function() debugging().step_into() end, "Step into")

-- Moving around
map("n", "<Esc>", "<Cmd>nohlsearch<CR><Esc>", "Clear the search")
for key, way in pairs({ h = "left", j = "below", k = "above", l = "right" }) do
    map({ "n", "i", "t" }, "<A-" .. key .. ">", "<Cmd>wincmd " .. key .. "<CR>", "Window " .. way)
end
map({ "n", "x", "o" }, "s", function() require("flash").jump() end, "Jump: type two letters, then the red one")
map({ "n", "x", "o" }, "S", function() require("flash").treesitter() end, "Select a piece of the code")
map("n", "gC", function() require("treesitter-context").go_to_context(vim.v.count1) end, "Up to the function you are in")
map("n", "H", "<Cmd>bprevious<CR>", "Previous file")
map("n", "L", "<Cmd>bnext<CR>", "Next file")
map("x", "<", "<gv")
map("x", ">", ">gv")
map("x", "p", "P", "Paste, and keep what was copied")

-- Find
map("n", "<leader><leader>", pick("smart"), "Find a file")
map("n", "<leader>/", pick("grep"), "Search in all files")
map("n", "<leader>e", function() Snacks.explorer() end, "File tree")
map("n", "<leader>ff", pick("files"), "Files")
map("n", "<leader>fr", pick("recent"), "Recent files")
map("n", "<leader>fb", pick("buffers"), "Open files")
map("n", "<leader>fs", pick("lsp_symbols"), "Symbols in this file")
map("n", "<leader>fS", pick("lsp_workspace_symbols"), "Symbols in the project")
map({ "n", "x" }, "<leader>fw", pick("grep_word"), "This word in all files")
map({ "n", "x" }, "<leader>fR", function()
    -- Straight to what it should become, when there is a word to look for
    local normal = vim.fn.mode() == "n"
    local word = normal and vim.fn.expand("<cword>") or nil
    require("grug-far").open({ transient = true, startCursorRow = word ~= "" and 2 or 1, prefills = { search = word } })
end, "Replace in all files")
map("n", "<leader>fd", pick("diagnostics"), "Problems")
map("n", "<leader>fc", pick("commands"), "Commands")
map("n", "<leader>fk", pick("keymaps"), "Keys")
map("n", "<leader>fh", pick("help"), "Help")
map("n", "<leader>fu", pick("undo"), "Undo history")
map("n", "<leader>fp", pick("projects"), "Projects")
map("n", "<leader>w", function() Snacks.bufdelete() end, "Close this file")
map("n", "<leader>t", function() Snacks.terminal() end, "Terminal")

-- Code
map({ "n", "x" }, "<leader>cf", function() require("conform").format({ async = true, lsp_format = "fallback" }) end, "Format")
map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, "Quick fix")
map("n", "<leader>cr", vim.lsp.buf.rename, "Rename everywhere")
map("n", "<leader>cd", vim.diagnostic.open_float, "What is wrong here")
map("n", "<leader>cm", "<Cmd>Mason<CR>", "Language tools")
map("n", "gd", pick("lsp_definitions"), "Go to definition")

-- Git
map("n", "<leader>gg", function() if vim.fn.executable("lazygit") == 1 then Snacks.lazygit() else Snacks.picker.git_status() end end, "Everything")
map("n", "<leader>gs", pick("git_status"), "Changed files")
map("n", "<leader>gl", pick("git_log_file"), "History of this file")
map("n", "<leader>gB", pick("git_branches"), "Branches")
map("n", "<leader>gb", "<Cmd>Gitsigns blame_line<CR>", "Who wrote this line")
map("n", "<leader>gp", "<Cmd>Gitsigns preview_hunk_inline<CR>", "Show this change")
map({ "n", "x" }, "<leader>ga", ":Gitsigns stage_hunk<CR>", "Stage this change", { silent = true })
map({ "n", "x" }, "<leader>gr", ":Gitsigns reset_hunk<CR>", "Undo this change", { silent = true })
map("n", "<leader>gd", "<Cmd>Gitsigns diffthis<CR>", "Compare side by side")
map("n", "]c", function() if vim.wo.diff then vim.cmd.normal({ "]c", bang = true }) else require("gitsigns").nav_hunk("next") end end, "Next change")
map("n", "[c", function() if vim.wo.diff then vim.cmd.normal({ "[c", bang = true }) else require("gitsigns").nav_hunk("prev") end end, "Previous change")

-- Claude Code. In its window everything you type goes to Claude; Alt + H brings you back.
map({ "n", "t" }, "<A-a>", "<Cmd>ClaudeCodeFocus<CR>", "Claude")
map("n", "<leader>aa", "<Cmd>ClaudeCode<CR>", "Open or hide")
map("n", "<leader>ac", "<Cmd>ClaudeCode --continue<CR>", "Go on with the last talk")
map("n", "<leader>ar", "<Cmd>ClaudeCode --resume<CR>", "Choose an earlier talk")
map("n", "<leader>am", "<Cmd>ClaudeCodeSelectModel<CR>", "Model")
map("n", "<leader>af", "<Cmd>ClaudeCodeAdd %<CR>", "Give it this file")
map("x", "<leader>as", "<Cmd>ClaudeCodeSend<CR>", "Give it the selection")
map("n", "<leader>ay", "<Cmd>ClaudeCodeDiffAccept<CR>", "Accept the change")
map("n", "<leader>an", "<Cmd>ClaudeCodeDiffDeny<CR>", "Refuse the change")
vim.api.nvim_create_autocmd("FileType", { pattern = "snacks_picker_list", callback = function(e) map("n", "<leader>af", "<Cmd>ClaudeCodeTreeAdd<CR>", "Give Claude this file", { buffer = e.buf }) end })

-- Several cursors
local many = require("multicursor-nvim")
map({ "n", "x" }, "<C-n>", function() many.matchAddCursor(1) end, "Cursor at the next match")
map({ "n", "x" }, "<leader>n", many.matchAllAddCursors, "Cursor at every match")
map({ "n", "x" }, "<C-Up>", function() many.lineAddCursor(-1) end, "Cursor above")
map({ "n", "x" }, "<C-Down>", function() many.lineAddCursor(1) end, "Cursor below")
map("n", "<C-LeftMouse>", many.handleMouse, "Cursor here")
many.addKeymapLayer(function(set) set("n", "<Esc>", function() if many.cursorsEnabled() then many.clearCursors() else many.enableCursors() end end) end)

-- Debugging
map("n", "<leader>dv", function() debugging(); require("dap-view").toggle() end, "Variables and output")
map("n", "<leader>dc", function() debugging(); vim.ui.input({ prompt = "Stop when" }, function(when) if when then debugging().set_breakpoint(when) end end) end, "Breakpoint with a condition")
map("n", "<leader>dq", function() debugging().terminate(); require("dap-view").close(true) end, "Stop")
map({ "n", "x" }, "<leader>de", function() debugging(); require("dap.ui.widgets").hover() end, "Value under the cursor")

-- Sessions, and switches
map("n", "<leader>qs", sessions.back, "Last session here")
map("n", "<leader>qq", "<Cmd>qa<CR>", "Quit")
Snacks.toggle.option("wrap", { name = "line wrap" }):map("<leader>uw")
Snacks.toggle.option("relativenumber", { name = "relative numbers" }):map("<leader>ur")
Snacks.toggle.option("spell", { name = "spelling" }):map("<leader>us")
Snacks.toggle.inlay_hints():map("<leader>uh")
Snacks.toggle.diagnostics():map("<leader>ud")
Snacks.toggle({ name = "Markdown as it looks", get = function() return require("render-markdown").get() end, set = function(on) require("render-markdown").set(on) end }):map("<leader>um")
Snacks.toggle({ name = "function at the top", get = function() return require("treesitter-context").enabled() end, set = function() require("treesitter-context").toggle() end }):map("<leader>uc")
map("n", "<leader>ub", "<Cmd>Gitsigns toggle_current_line_blame<CR>", "Toggle who wrote each line")
map("n", "<leader>uu", function() vim.cmd.packadd("nvim.undotree"); require("undotree").open() end, "Undo tree")

-- The list of keys, and other computers
vim.api.nvim_create_user_command("Keys", function()
    Snacks.win({ file = vim.fn.stdpath("config") .. "/keys.md", width = math.min(90, vim.o.columns - 4), height = 0.86, border = "rounded", title = " Keys ", wo = { wrap = false, conceallevel = 2, concealcursor = "nvc", cursorline = false, number = false, relativenumber = false, signcolumn = "no" }, bo = { modifiable = false } })
end, { desc = "All keys" })
map("n", "<leader>?", "<Cmd>Keys<CR>", "Keys")
map("n", "<leader>r", "<Cmd>Remote<CR>", vim.env.NVIM_REMOTE and "Back to this computer" or "Work on another computer")
