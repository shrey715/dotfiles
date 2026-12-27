-- PDFs, a page at a time. Pictures and films are shown by snacks.nvim itself.
local group = vim.api.nvim_create_augroup("papers", {})
-- snacks.nvim 2.32: a picture that is closed while it loads goes on saying "loading" over the next one. Without its
-- buffer it stops.
local mended = false
local function mend()
    if mended then return end
    mended = true
    local placement = Snacks.image.placement
    local close = placement.close
    function placement:close() close(self); self.buf = -1 end
end
-- Showing a picture writes to the buffer. That isn't a change to save.
vim.api.nvim_create_autocmd("FileType", { pattern = "image", group = group, callback = function(e) mend(); vim.bo[e.buf].buftype = "nofile" end })
-- A picture you come back to is drawn again. snacks.nvim leaves it hidden.
vim.api.nvim_create_autocmd("BufWinLeave", { group = group, callback = function(e) if vim.bo[e.buf].filetype == "image" then vim.b[e.buf].left = true end end })
vim.api.nvim_create_autocmd("BufWinEnter", { group = group, callback = function(e)
    if not vim.b[e.buf].left then return end
    vim.b[e.buf].left = nil
    if vim.b[e.buf].page then vim.api.nvim_exec_autocmds("User", { pattern = "PaperBack", data = e.buf }) else Snacks.image.buf.attach(e.buf) end
end })
vim.api.nvim_create_autocmd("BufModifiedSet", { group = group, callback = function(e) if vim.bo[e.buf].filetype == "image" and vim.bo[e.buf].modified then vim.bo[e.buf].modified = false end end })

local function pages(file)
    local found = vim.system({ "pdfinfo", file }, { text = true }):wait(2000)
    return tonumber((found.stdout or ""):match("Pages:%s+(%d+)")) or 1
end
-- snacks.nvim would show the first page as well, and then neither appears. It sets that up with the first picture.
local function alone() pcall(vim.api.nvim_clear_autocmds, { group = "snacks.image", event = "BufReadCmd", pattern = "*.pdf" }) end
vim.api.nvim_clear_autocmds({ event = "BufReadCmd", pattern = "*.pdf" })
vim.api.nvim_create_autocmd("BufReadCmd", { pattern = "*.pdf", group = group, callback = function(e)
    alone()
    local file, at = vim.fn.fnamemodify(e.file, ":p"), 1
    local last = pages(file)
    local function show(to)
        at = math.max(1, math.min(last, to))
        vim.b[e.buf].page = ("page %d of %d"):format(at, last)
        Snacks.image.placement.clean(e.buf)
        Snacks.image.placement.new(e.buf, file .. "#page=" .. at, { conceal = true, auto_resize = true })
        vim.cmd.redrawstatus()
    end
    Snacks.util.bo(e.buf, { filetype = "image", modifiable = false, modified = false, swapfile = false })
    require("snacks.image.terminal").detect(vim.schedule_wrap(function() show(1); alone() end))
    vim.api.nvim_create_autocmd("User", { pattern = "PaperBack", group = group, callback = function(back)
        if not vim.api.nvim_buf_is_valid(e.buf) then return true end
        if back.data == e.buf then show(at) end
    end })
    local function key(keys, run, about) for _, k in ipairs(keys) do vim.keymap.set("n", k, run, { buffer = e.buf, desc = about, nowait = true }) end end
    key({ "j", "l", "<Down>", "<Right>", "<PageDown>", "<C-d>" }, function() show(at + vim.v.count1) end, "Next page")
    key({ "k", "h", "<Up>", "<Left>", "<PageUp>", "<C-u>" }, function() show(at - vim.v.count1) end, "Previous page")
    key({ "gg" }, function() show(1) end, "First page")
    key({ "G" }, function() show(vim.v.count > 0 and vim.v.count or last) end, "Last page, or 12G")
    key({ "o", "<CR>" }, function() vim.ui.open(file) end, "Open in the PDF app")
end })
