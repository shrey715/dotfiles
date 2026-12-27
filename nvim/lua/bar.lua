-- The line at the bottom: mode, place and changes on the left, problems and position on the right.
local M = {}
local names = { n = "NORMAL", i = "INSERT", v = "VISUAL", V = "LINES", ["\22"] = "BLOCK", c = "COMMAND", R = "REPLACE", t = "TERMINAL", s = "SELECT", S = "SELECT", ["\19"] = "SELECT" }

function M.line()
    local mode, buf = vim.api.nvim_get_mode().mode, vim.api.nvim_get_current_buf()
    local left = { ("%%#%s# %s %%*"):format((mode:find("^[iRt]")) and "BarInsert" or "BarMode", names[mode] or names[mode:sub(1, 1)] or mode) }
    if vim.env.NVIM_REMOTE then left[#left + 1] = "%#BarRed#󰣀 " .. (vim.g.remote_host or vim.fn.hostname()) .. "%*" end
    if (vim.bo[buf].buftype == "" or vim.bo[buf].filetype == "image") and not vim.b[buf].page then left[#left + 1] = "%#BarStrong#%{%expand('%:~:.') == '' ? 'New file' : fnamemodify(expand('%'), ':~:.')%}%*%{&modified ? ' ●' : ''}%{&readonly ? ' 󰌾' : ''}" end
    if vim.b[buf].page then left[#left + 1] = "%#BarStrong#" .. vim.fs.basename(vim.api.nvim_buf_get_name(buf)):gsub("%%", "%%%%") .. "%*  %#BarSoft#" .. vim.b[buf].page .. "%*" end
    local git = vim.b[buf].gitsigns_status_dict
    if git and git.head and git.head ~= "" then
        left[#left + 1] = "%#BarSoft#󰘬 " .. git.head:gsub("%%", "%%%%")
        for sign, count in pairs({ ["+"] = git.added, ["~"] = git.changed, ["-"] = git.removed }) do if (count or 0) > 0 then left[#left] = left[#left] .. " " .. sign .. count end end
        left[#left] = left[#left] .. "%*"
    end
    local right, problems = {}, vim.diagnostic.count(buf)
    if vim.fn.reg_recording() ~= "" then right[#right + 1] = "%#BarRed#recording @" .. vim.fn.reg_recording() .. "%*" end
    if problems[1] then right[#right + 1] = "%#DiagnosticError#● " .. problems[1] .. "%*" end
    if problems[2] then right[#right + 1] = "%#DiagnosticWarn#● " .. problems[2] .. "%*" end
    local servers = {}
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do servers[#servers + 1] = client.name end
    if servers[1] then right[#right + 1] = "%#BarSoft#" .. table.concat(servers, " ") .. "%*" end
    right[#right + 1] = "%l:%c  %P "
    return table.concat(left, "  ") .. "%=" .. table.concat(right, "  ")
end
vim.o.statusline = "%!v:lua.require'bar'.line()"
vim.api.nvim_create_autocmd({ "ModeChanged", "DiagnosticChanged", "LspAttach", "RecordingEnter", "RecordingLeave" }, { callback = vim.schedule_wrap(function() vim.cmd.redrawstatus() end) })

return M
