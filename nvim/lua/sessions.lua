-- Which files were open in a folder. Written when you leave, and opened again with Space q s.
local M = {}
local folder = vim.fn.stdpath("state") .. "/folders/"
local function file() return folder .. vim.fn.sha256(vim.uv.cwd() or ""):sub(1, 16) .. ".vim" end
function M.back()
    if vim.uv.fs_stat(file()) then vim.cmd("silent! source " .. vim.fn.fnameescape(file())) else vim.notify("No session for this folder yet") end
end
vim.api.nvim_create_autocmd("VimLeavePre", { callback = function()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.bo[buf].buflisted and vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) ~= "" and vim.bo[buf].filetype ~= "gitcommit" then
            vim.fn.mkdir(folder, "p", "0700")
            return vim.cmd("mksession! " .. vim.fn.fnameescape(file()))
        end
    end
end })
return M
