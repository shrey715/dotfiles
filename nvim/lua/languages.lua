-- Completion, errors, colors and formatting. A language is on once its server is installed: Space c m, or :Tools
-- for the ones below. Where there is a good one in Rust or native code, that is the one.
local servers = {
    ty = "ty",                                   -- Python: types and completion, in Rust
    ruff = "ruff",                               -- Python: mistakes and formatting, in Rust
    tsgo = "tsgo",                               -- TypeScript and JavaScript, the native version
    clangd = "clangd", rust_analyzer = "rust-analyzer", gopls = "gopls", qmlls = "qmlls6",
    lua_ls = "lua-language-server", bashls = "bash-language-server",
    cssls = "vscode-css-language-server", html = "vscode-html-language-server", jsonls = "vscode-json-language-server",
    tailwindcss = "tailwindcss-language-server", taplo = "taplo", texlab = "texlab",
    copilot = "copilot-language-server",         -- suggestions in gray, from GitHub: npm install -g @github/copilot-language-server
}
local tools = { "ty", "ruff", "tsgo", "lua-language-server", "bash-language-server", "css-lsp", "oxfmt", "shfmt", "debugpy", "tree-sitter-cli" }
local grammars = { "bash", "cpp", "css", "diff", "git_rebase", "gitcommit", "html", "javascript", "json", "latex", "make", "python", "qmljs", "rust", "toml", "tsx", "typescript", "yaml", "c", "lua", "markdown", "markdown_inline", "query", "vim", "vimdoc" }

local mason = vim.fn.stdpath("data") .. "/mason/"
-- One package has the servers for CSS, HTML and JSON.
local web = mason .. "packages/css-lsp/node_modules/vscode-langservers-extracted/bin/"
vim.env.PATH = mason .. "bin:" .. vim.env.PATH .. ":" .. web

vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })
vim.lsp.config("qmlls", { cmd = { "qmlls6" } })
vim.lsp.config("clangd", { cmd = { "clangd", "--background-index", "--clang-tidy", "--header-insertion=never", "-j=4" } })
vim.lsp.config("rust_analyzer", { settings = { ["rust-analyzer"] = { check = { command = "clippy" } } } })
vim.lsp.config("lua_ls", { settings = { Lua = {
    runtime = { version = "LuaJIT" }, telemetry = { enable = false }, format = { enable = false },
    workspace = { checkThirdParty = false, library = vim.tbl_filter(vim.uv.fs_stat, { vim.env.VIMRUNTIME .. "/lua", "/usr/share/hypr/stubs" }) },
} } })
-- Copilot sends what is around the cursor to GitHub, so it never sees files that keep secrets.
local secret = { "^%.env", "%.env$", "^%.netrc$", "^%.npmrc$", "^%.pgpass$", "^id_", "%.pem$", "%.key$", "%.kdbx$", "%.gpg$", "%.age$", "^%.?secrets?%.", "^%.?secrets?$", "^%.?credentials" }
local function private(file)
    local name = vim.fs.basename(file):lower()
    if vim.iter(secret):any(function(p) return name:find(p) end) then return true end
    return vim.iter({ "/.ssh/", "/.gnupg/", "/.aws/", "/.kube/", "/dev/shm/" }):any(function(p) return file:find(p, 1, true) end)
end
vim.lsp.config("copilot", { root_dir = function(buf, use)
    local file = vim.api.nvim_buf_get_name(buf)
    if file ~= "" and not private(vim.uv.fs_realpath(file) or file) and not private(file) and not vim.b[buf].bigfile then use(vim.fs.root(buf, ".git")) end
end })
vim.lsp.inline_completion.enable()
local function start()
    for name, command in pairs(servers) do if vim.fn.executable(command) == 1 then vim.lsp.enable(name) end end
end
start()

vim.diagnostic.config({
    severity_sort = true, update_in_insert = false,
    virtual_text = { spacing = 3, prefix = "●", source = "if_many" },
    signs = { text = { "●", "●", "·", "·" } },
    float = { source = true, header = "" },
    jump = { on_jump = function(_, buf) vim.diagnostic.open_float({ bufnr = buf, scope = "cursor", focus = false }) end },
})

require("blink.cmp").setup({
    -- Tab takes the gray suggestion when there is one.
    keymap = { preset = "enter", ["<Tab>"] = { function() return vim.lsp.inline_completion.get() end, "snippet_forward", "select_next", "fallback" }, ["<S-Tab>"] = { "snippet_backward", "select_prev", "fallback" } },
    completion = {
        list = { selection = { preselect = true, auto_insert = false } },
        documentation = { auto_show = true, auto_show_delay_ms = 250 },
        ghost_text = { enabled = vim.fn.executable("copilot-language-server") == 0 },   -- only one of them can be gray
        menu = { draw = { columns = { { "kind_icon" }, { "label", "label_description", gap = 1 }, { "source_name" } }, treesitter = { "lsp" } } },
    },
    signature = { enabled = true },
    -- On another computer the matcher comes along with the setup. If it can't run there, the one in Lua does.
    fuzzy = { implementation = vim.env.NVIM_REMOTE and not pcall(require, "blink.cmp.fuzzy.rust") and "lua" or "prefer_rust_with_warning" },
    cmdline = { completion = { menu = { auto_show = true } } },
})

require("conform").setup({ formatters_by_ft = {
    python = { "ruff_organize_imports", "ruff_format" }, sh = { "shfmt" }, bash = { "shfmt" }, rust = { "rustfmt" }, c = { "clang-format" }, cpp = { "clang-format" },
    javascript = { "oxfmt" }, javascriptreact = { "oxfmt" }, typescript = { "oxfmt" }, typescriptreact = { "oxfmt" }, json = { "oxfmt" }, jsonc = { "oxfmt" }, css = { "oxfmt" }, html = { "oxfmt" },
} })

-- Colors by what the code means. Where there is no grammar, Vim's own colors stay.
vim.api.nvim_create_autocmd("FileType", { callback = function(e)
    if vim.b[e.buf].bigfile then return end
    if pcall(vim.treesitter.start, e.buf) and vim.treesitter.query.get(vim.treesitter.language.get_lang(e.match) or e.match, "indents") then vim.bo[e.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()" end
end })

-- Mason is only loaded to install something.
local ready = false
local function registry()
    if not ready then require("mason").setup({ PATH = "skip", ui = { border = "rounded", icons = { package_installed = "●", package_pending = "◌", package_uninstalled = "○" } } }); ready = true end
    return require("mason-registry")
end
vim.api.nvim_create_user_command("Mason", function() registry(); require("mason.ui").open() end, { desc = "Language tools" })

-- What is missing of the tools and grammars above
local function install(done)
    registry().refresh(function()
        local left = 1
        local function one()
            left = left - 1
            if left > 0 then return end
            start()
            require("nvim-treesitter").install(grammars):await(function() vim.schedule(function() vim.notify("Languages are ready"); vim.cmd("silent! bufdo if &filetype != '' | doautocmd FileType | endif"); if done then done() end end) end)
        end
        for _, name in ipairs(tools) do
            local package = registry().get_package(name)
            if not package:is_installed() then
                left = left + 1
                package:install({}, vim.schedule_wrap(function(ok, why) if not ok then vim.notify(name .. ": " .. tostring(why), vim.log.levels.WARN) end one() end))
            end
        end
        one()
    end)
end
vim.api.nvim_create_user_command("Tools", function() vim.notify("Installing language tools"); install() end, { desc = "Install the language tools that are missing" })
if not vim.uv.fs_stat(mason) and #vim.api.nvim_list_uis() > 0 and not vim.env.NVIM_REMOTE then
    vim.api.nvim_create_autocmd("UIEnter", { once = true, callback = function() vim.defer_fn(function() vim.cmd("Tools") end, 300) end })
end
return { install = install }
