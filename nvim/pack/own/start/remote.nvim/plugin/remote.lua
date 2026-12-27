if vim.g.loaded_remote then return end
vim.g.loaded_remote = true
vim.api.nvim_create_user_command("Remote", function(o)
    local remote = require("remote")
    if o.bang then remote.remove(o.args) elseif o.args ~= "" then remote.open(o.args) else remote.pick() end
end, { nargs = "?", bang = true, desc = "Work on another computer over SSH", complete = function(typed)
    return vim.tbl_filter(function(name) return vim.startswith(name, typed) end, vim.tbl_map(function(t) return t.name end, require("remote").targets()))
end })

-- The other end: this Neovim was started by the plugin, on the computer you work on.
if vim.env.NVIM_REMOTE then
    vim.g.clipboard = vim.g.clipboard or "osc52" -- copying reaches the terminal at your side
    -- When it ends, your window goes back to the Neovim it came from.
    vim.api.nvim_create_autocmd("VimLeavePre", { callback = function() require("remote").back() end })
end
