-- Loaded with the first breakpoint. Python uses debugpy, and C, C++ and Rust use gdb, which speaks the same language.
local dap = require("dap")
local function program() return coroutine.create(function(co) vim.ui.input({ prompt = "Program", default = vim.fn.getcwd() .. "/", completion = "file" }, function(path) coroutine.resume(co, path or dap.ABORT) end) end) end

dap.adapters.python = { type = "executable", command = vim.fn.stdpath("data") .. "/mason/packages/debugpy/venv/bin/python", args = { "-m", "debugpy.adapter" } }
dap.configurations.python = { { type = "python", request = "launch", name = "This file", program = "${file}", console = "integratedTerminal", justMyCode = true, python = function()
    -- The environment of the project, if there is one
    for _, folder in ipairs({ vim.env.VIRTUAL_ENV or "", vim.fn.getcwd() .. "/.venv", vim.fn.getcwd() .. "/venv" }) do if vim.fn.executable(folder .. "/bin/python") == 1 then return folder .. "/bin/python" end end
    return "python3"
end } }
dap.adapters.gdb = { type = "executable", command = "gdb", args = { "--interpreter=dap", "--eval-command", "set print pretty on" } }
dap.configurations.cpp = { { type = "gdb", request = "launch", name = "Program", program = program, cwd = "${workspaceFolder}" } }
dap.configurations.c, dap.configurations.rust = dap.configurations.cpp, dap.configurations.cpp

require("dap-view").setup({ winbar = { default_section = "scopes", sections = { "scopes", "breakpoints", "threads", "watches", "repl", "console" } }, auto_toggle = true })
vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticError" })
vim.fn.sign_define("DapStopped", { text = "›", texthl = "BarStrong", linehl = "DebugLine" })
