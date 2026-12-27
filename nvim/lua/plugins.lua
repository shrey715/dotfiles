-- Neovim installs these itself (:h vim.pack). nvim-pack-lock.json has the exact version of each.
--   :Update    looks for new versions, and asks before it installs them
local function github(name, version) return { src = "https://github.com/" .. name, version = version and vim.version.range(version) or nil } end
vim.pack.add({
    github("folke/snacks.nvim", "2"),              -- files, search, side bar, terminal, start page
    github("nvim-mini/mini.nvim", "0"),            -- icons, tabs, pairs, surround
    github("folke/which-key.nvim", "3"),           -- shows which keys come next
    github("lewis6991/gitsigns.nvim", "2"),        -- changed lines
    github("saghen/blink.cmp", "1"),               -- completion, with a matcher in Rust
    github("rafamadriz/friendly-snippets"),
    github("neovim/nvim-lspconfig", "2"),          -- how to start each language server
    github("mason-org/mason.nvim", "2"),           -- installs them
    { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" }, -- understands code, for colors and folding
    github("stevearc/conform.nvim", "9"),          -- formatting
    github("jake-stewart/multicursor.nvim"),       -- several cursors
    github("coder/claudecode.nvim", "0"),          -- Claude Code
    github("folke/flash.nvim", "2"),               -- jumps to anything you can see
    github("MagicDuck/grug-far.nvim", "1"),        -- search and replace in all files
    github("MeanderingProgrammer/render-markdown.nvim", "8"),   -- Markdown as it is meant to look
    github("nvim-treesitter/nvim-treesitter-context"),          -- the function you are in stays at the top
}, { confirm = false })
vim.api.nvim_create_user_command("Update", function() vim.pack.update() end, { desc = "Look for new versions of the plugins" })

-- The debugger is there, and loads with the first breakpoint.
vim.pack.add({ github("mfussenegger/nvim-dap"), github("igorlfs/nvim-dap-view", "1") }, { confirm = false, load = function() end })
local debugger = false
function _G.debugging()
    if not debugger then debugger = true; vim.cmd.packadd("nvim-dap"); vim.cmd.packadd("nvim-dap-view"); require("debugging") end
    return require("dap")
end

require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons()
require("mini.tabline").setup()
require("mini.pairs").setup()
require("mini.surround").setup({ mappings = { add = "gsa", delete = "gsd", replace = "gsr", find = "gsf", find_left = "gsF", highlight = "gsh" } })
require("mini.move").setup({ mappings = { left = "<A-Left>", right = "<A-Right>", up = "<A-Up>", down = "<A-Down>", line_left = "<A-Left>", line_right = "<A-Right>", line_up = "<A-Up>", line_down = "<A-Down>" } })

local dots = { n = { "   ", "●● ", "● ●", "● ●", "● ●" }, v = { "   ", "● ●", "● ●", "● ●", " ● " }, i = { "●", " ", "●", "●", "●" }, m = { "     ", "●●●● ", "● ● ●", "● ● ●", "● ● ●" } }
local header = {}
for row = 1, 5 do
    local cells = {}
    for letter in ("nvim"):gmatch(".") do cells[#cells + 1] = (dots[letter][row]:gsub("[^ ●]", ""):gsub("●", "● "):gsub(" ( ?)", " %1")) end
    header[row] = table.concat(cells, "  ")
end
require("snacks").setup({
    bigfile = { enabled = true },
    quickfile = { enabled = true },
    input = { enabled = true },
    words = { enabled = true },
    indent = { enabled = true, animate = { enabled = false }, indent = { char = "│" }, scope = { char = "│" } },
    notifier = { enabled = true, style = "compact", timeout = 2500 },
    image = { enabled = not vim.env.NVIM_REMOTE, convert = { magick = { pdf = { "-density", 144, "{src}[{page}]", "-background", "white", "-alpha", "remove" } } } },
    lazygit = { configure = false },
    terminal = { win = { height = 0.3 } },
    explorer = { replace_netrw = true },
    picker = {
        prompt = "› ",
        layout = { preset = function() return vim.o.columns >= 120 and "default" or "vertical" end },
        sources = { explorer = { hidden = true, layout = { layout = { width = 32 } } }, files = { hidden = true }, grep = { hidden = true } },
    },
    dashboard = {
        width = 52,
        preset = {
            header = table.concat(header, "\n"),
            keys = {
                { icon = "󰈞 ", key = "f", desc = "Find a file", action = function() Snacks.picker.files() end },
                { icon = "󰱼 ", key = "g", desc = "Search in all files", action = function() Snacks.picker.grep() end },
                { icon = "󰉋 ", key = "p", desc = "Projects", action = function() Snacks.picker.projects() end },
                { icon = "󰦛 ", key = "s", desc = "Last session here", action = function() require("sessions").back() end },
                { icon = "󰚩 ", key = "a", desc = "Claude Code", action = ":ClaudeCode" },
                { icon = "󰣀 ", key = "r", desc = vim.env.NVIM_REMOTE and "Back to this computer" or "Work on another computer", action = ":Remote" },
                { icon = "󰋖 ", key = "?", desc = "Keys", action = ":help index" },
                { icon = "󰩈 ", key = "q", desc = "Quit", action = ":qa" },
            },
        },
        sections = { { section = "header", padding = 2 }, function() return vim.env.NVIM_REMOTE and { text = { { "󰣀 " .. (vim.g.remote_host or ""), hl = "BarRed" }, { "  " .. vim.fn.fnamemodify(vim.fn.getcwd(), ":~"), hl = "SnacksDashboardDir" } }, align = "center", padding = 2 } or {} end, { section = "keys", padding = 2 }, { section = "recent_files", title = "Recent here", cwd = true, limit = 5, padding = 1 } },
    },
})

require("which-key").setup({
    preset = "helix", delay = 350, show_help = false, show_keys = false, icons = { mappings = false, separator = "" }, win = { border = "rounded" },
    spec = { { "<leader>a", group = "Claude" }, { "<leader>c", group = "Code" }, { "<leader>d", group = "Debug" }, { "<leader>f", group = "Find" }, { "<leader>g", group = "Git" }, { "<leader>q", group = "Session" }, { "<leader>u", group = "Turn on or off" }, { "gr", group = "Code" }, { "gs", group = "Brackets and quotes" } },
})
require("gitsigns").setup({ signs = { add = { text = "▎" }, change = { text = "▎" }, delete = { text = "▁" }, topdelete = { text = "▔" }, changedelete = { text = "▎" } }, current_line_blame_opts = { delay = 300 } })
require("multicursor-nvim").setup()
require("flash").setup({ modes = { search = { enabled = false }, char = { enabled = false } }, prompt = { prefix = { { "› ", "FlashPromptIcon" } } } })
require("grug-far").setup({ keymaps = {
    replace = { n = "R" }, syncLocations = { n = "S" }, close = { n = "q" }, gotoLocation = { n = "<CR>" }, help = { n = "g?" },
    qflist = { n = "" }, syncLine = { n = "" }, syncNext = { n = "" }, syncPrev = { n = "" }, syncFile = { n = "" }, historyOpen = { n = "" }, historyAdd = { n = "" }, refresh = { n = "" }, openLocation = { n = "" }, openNextLocation = { n = "" }, openPrevLocation = { n = "" }, applyNext = { n = "" }, applyPrev = { n = "" }, abort = { n = "" }, toggleShowCommand = { n = "" }, swapEngine = { n = "" }, previewLocation = { n = "" }, swapReplacementInterpreter = { n = "" },
} })
require("treesitter-context").setup({ max_lines = 3, multiline_threshold = 1, trim_scope = "inner" })
require("render-markdown").setup({
    heading = { sign = false, icons = { "● ", "● ", "• ", "• ", "· ", "· " }, position = "inline", width = "block", backgrounds = { "" } },
    code = { sign = false, width = "block", min_width = 60, left_pad = 1, right_pad = 1, border = "thin", language_icon = false },
    bullet = { icons = { "●", "○", "·" } }, checkbox = { unchecked = { icon = "○ " }, checked = { icon = "● " } },
    dash = { width = 60 }, pipe_table = { preset = "round" }, sign = { enabled = false }, latex = { enabled = false }, completions = { blink = { enabled = true } },
})
require("claudecode").setup({
    log_level = "warn",
    terminal = { split_side = "right", split_width_percentage = 0.36, provider = "snacks", snacks_win_opts = { wo = { winbar = "" } } },
    diff_opts = { layout = "vertical", open_in_new_tab = true, keep_terminal_focus = false },
})
-- Started from another computer, there is no window yet, and the start page waits for one.
if vim.env.NVIM_REMOTE then
    vim.api.nvim_create_autocmd("UIEnter", { once = true, callback = vim.schedule_wrap(function()
        if vim.api.nvim_buf_get_name(0) == "" and vim.api.nvim_buf_line_count(0) == 1 and vim.api.nvim_get_current_line() == "" then Snacks.dashboard.open({ buf = 0, win = 0 }) end
    end) })
end
