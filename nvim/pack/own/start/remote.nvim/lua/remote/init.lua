-- Work on another computer over SSH, the way VS Code does. Neovim runs there, next to your files and tools, and your
-- window here is connected to it (:h :connect). It goes on running when you leave or the connection breaks.
local M = {}

M.config = {
    -- What is put on the other computer. The sums are the ones GitHub lists for nvim-linux-<name>.tar.gz.
    version = "0.12.4",
    sums = {
        x86_64 = "012bf3fcac5ade43914df3f174668bf64d05e049a4f032a388c027b1ebd78628",
        ["x86_64-old"] = "3ff9985e73888f32a309d21ac2b1b8146641b4cb917cea57b34ff4793fc1cbbc", -- for a glibc before 2.35
        arm64 = "ceb7e88c6b681f0515d135dcdfad54f5eb4373b25ce6172197cd9a69c758063f",
    },
    ssh_config = vim.fn.expand("~/.ssh/config"),
}

local name = "nvim-remote" -- of every folder it makes on the other computer
local memory = vim.fn.stdpath("state") .. "/remote.json"
local here = debug.getinfo(1, "S").source:sub(2):match("^(.*)/")
local runtime = (vim.env.XDG_RUNTIME_DIR or "/tmp") .. "/nvim-remote-" .. vim.fn.getpid()
local connected = {} -- host -> true

-- What is going on stays on the screen until the next thing, and a problem for ten seconds.
local function say(text, level) vim.notify(text, level or vim.log.levels.INFO, { title = "Remote", id = "remote", timeout = level and 10000 or false }) end
local function hush() if _G.Snacks and Snacks.notifier then Snacks.notifier.hide("remote") end end

-- ---- which computers

local function recent()
    local file = io.open(memory)
    if not file then return {} end
    local ok, list = pcall(vim.json.decode, file:read("*a"))
    file:close()
    return ok and type(list) == "table" and list or {}
end
local function remember(target)
    local list = vim.tbl_filter(function(t) return t ~= target end, recent())
    table.insert(list, 1, target)
    vim.fn.mkdir(vim.fs.dirname(memory), "p")
    vim.fn.writefile({ vim.json.encode(vim.list_slice(list, 1, 20)) }, memory)
end
-- The names in ~/.ssh/config, without patterns such as *
local function hosts(path, found, depth)
    local file = depth < 5 and io.open(path)
    if not file then return found end
    for line in file:lines() do
        local key, value = line:match("^%s*(%a+)[%s=]+(.-)%s*$")
        key = key and key:lower()
        if key == "host" then
            for word in value:gmatch("%S+") do if not word:find("[*?!]") then found[#found + 1] = word end end
        elseif key == "include" then
            for word in value:gmatch("%S+") do
                if not word:find("^[~/]") then word = "~/.ssh/" .. word end
                for _, more in ipairs(vim.fn.glob(word, true, true)) do hosts(more, found, depth + 1) end
            end
        end
    end
    file:close()
    return found
end
function M.targets()
    local list, seen = {}, {}
    local function add(target, note) if not seen[target] then seen[target] = true; list[#list + 1] = { name = target, note = note } end end
    for _, target in ipairs(recent()) do add(target, "recent") end
    for _, host in ipairs(hosts(M.config.ssh_config, {}, 0)) do add(host, "") end
    return list
end

function M.pick()
    if vim.env.NVIM_REMOTE then return M.back() end
    local list = M.targets()
    list[#list + 1] = { name = "Another one", note = "user@computer:folder", other = true }
    vim.ui.select(list, { prompt = "Work on", format_item = function(t) return t.name .. (t.note ~= "" and "  " .. t.note or "") end }, function(choice)
        if not choice then return end
        if not choice.other then return M.open(choice.name) end
        vim.ui.input({ prompt = "Computer" }, function(typed) if typed and typed ~= "" then M.open(typed) end end)
    end)
end

-- ---- talking to it

-- One connection carries everything, so a password is asked once.
local function ssh(...) return vim.list_extend({ "ssh", "-o", "ControlPath=" .. runtime .. "/%C", "-o", "RemoteCommand=none", "-o", "RequestTTY=no" }, { ... }) end
local function command(host, words) return ssh("--", host, words) end
local function quote(text) return "'" .. text:gsub("'", "'\\''") .. "'" end

-- What follows is written as if every step waited. In truth Neovim goes on while one runs.
local function step(co, words, options)
    vim.system(words, options or {}, vim.schedule_wrap(function(result) coroutine.resume(co, result) end))
    return coroutine.yield()
end
local function fail(why) error({ remote = why }, 0) end

-- ssh itself asks for a password, a code or a new key, in a small window that only shows when there is something to answer.
local function login(co, host)
    local buf = vim.api.nvim_create_buf(false, true)
    local win, over
    local words = ssh("-o", "ControlMaster=yes", "-o", "ControlPersist=yes", "-o", "ServerAliveInterval=15", "-o", "ServerAliveCountMax=3", "-o", "ConnectTimeout=20", "--", host, "true")
    vim.api.nvim_buf_call(buf, function()
        vim.fn.jobstart(words, { term = true, width = 76, height = 10, on_exit = function(_, code)
            over = true
            local lines = vim.tbl_filter(function(l) return l:find("%S") end, vim.api.nvim_buf_get_lines(buf, 0, -1, false))
            if win and vim.api.nvim_win_is_valid(win) then vim.api.nvim_win_close(win, true) end
            pcall(vim.api.nvim_buf_delete, buf, { force = true })
            coroutine.resume(co, code == 0, lines[#lines])
        end })
    end)
    local function ask()
        if over then return end
        local text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
        if not text:find("%S") then return vim.defer_fn(ask, 200) end
        win = vim.api.nvim_open_win(buf, true, { relative = "editor", width = 76, height = 10, row = math.floor((vim.o.lines - 12) / 2), col = math.floor((vim.o.columns - 78) / 2), style = "minimal", border = "rounded", title = " " .. host .. " " })
        vim.cmd.startinsert()
    end
    vim.defer_fn(ask, 600)
    local ok, last = coroutine.yield()
    vim.cmd.stopinsert()
    if not ok then fail("Can't connect to " .. host .. (last and ": " .. last or "")) end
    connected[host] = true
end

-- Neovim for that computer, from GitHub, and only when its sum is right
local function download(co, kind)
    local config, folder = M.config, vim.fn.stdpath("cache") .. "/remote"
    local file, sum = ("%s/nvim-%s-%s.tar.gz"):format(folder, config.version, kind), config.sums[kind]
    local function right() local r = step(co, { "sha256sum", file }); return r.code == 0 and r.stdout:match("^%x+") == sum end
    if right() then return file end
    vim.fn.mkdir(folder, "p")
    say("Downloading Neovim " .. config.version)
    local project = kind:find("old") and "neovim-releases" or "neovim"
    local r = step(co, { "curl", "-fsSL", "-o", file, ("https://github.com/neovim/%s/releases/download/v%s/nvim-linux-%s.tar.gz"):format(project, config.version, (kind:gsub("%-old", ""))) })
    if r.code ~= 0 then fail("The download failed: " .. vim.trim(r.stderr)) end
    if not right() then os.remove(file); fail("The download isn't what it should be") end
    return file
end

local function prepare(co, host)
    local r = step(co, command(host, 'echo "$(uname -s) $(uname -m) $(getconf GNU_LIBC_VERSION 2>/dev/null | cut -d" " -f2 | grep . || echo none) $(~/.local/share/' .. name .. '/app/bin/nvim --version 2>/dev/null | head -1 | grep -o "[0-9.]*$" | grep . || echo none) $(cat ~/.local/share/' .. name .. '/setup 2>/dev/null || echo none) $(cat ~/.local/share/' .. name .. '/plugins 2>/dev/null || echo none)"'), { text = true })
    local lines = vim.split(vim.trim(r.stdout or ""), "\n")
    local system, machine, libc, has, setup, plugins = (lines[#lines] or ""):match("^(%S+) (%S+) (%S+) (%S+) (%S+) (%S+)$")
    if system ~= "Linux" then fail(host .. " runs " .. (system or "something unknown") .. ", and this only knows Linux") end
    local kind = ({ x86_64 = "x86_64", aarch64 = "arm64", arm64 = "arm64" })[machine]
    if not kind or libc == "none" then fail("There is no Neovim for " .. host .. " (" .. machine .. ")") end
    if kind == "x86_64" and vim.version.lt(libc, "2.35") then kind = "x86_64-old" end

    if has ~= M.config.version then
        local file = download(co, kind)
        say("Copying Neovim to " .. host)
        local to = "~/.local/share/" .. name .. "/app"
        local sent = step(co, { "sh", "-c", 'file=$1; shift; "$@" < "$file"', "send", file, unpack(command(host, ("rm -rf %s && mkdir -p %s && tar xzf - --strip-components=1 -C %s"):format(to, to, to))) })
        if sent.code ~= 0 then fail("Copying failed: " .. vim.trim(sent.stderr)) end
    end

    -- Your setup, and its plugins, each when it has changed. Language tools are installed over there.
    local config, data = vim.uv.fs_realpath(vim.fn.stdpath("config")), vim.fn.stdpath("data")
    local share = "~/.local/share/" .. name
    local sums = step(co, { "sh", "-c", [[
        cd "$1" && find . -type f -not -path './.git/*' -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -c1-16
        { cat "$1/nvim-pack-lock.json"; cd "$2/site" && find -L . -maxdepth 5 -not -path '*/.git*' | sort; } 2> /dev/null | sha256sum | cut -c1-16
    ]], "sums", config, data }).stdout
    local setup_now, plugins_now = sums:match("^(%x+)%s+(%x+)")
    if plugins ~= plugins_now and vim.uv.fs_stat(data .. "/site") then
        say("Copying the plugins to " .. host)
        -- Compiled grammars only fit the same kind of computer. With its version file, the completion would look for a git folder.
        local without = kind == "arm64" and { "--exclude=site/parser", "--exclude=*.so" } or {}
        local r = step(co, vim.list_extend({ "sh", "-c", 'from=$1 n=$2; shift 2; out=; while [ "$n" -gt 0 ]; do out="$out $1"; shift; n=$((n - 1)); done; tar czhf - -C "$from" --exclude=.git --exclude=blink.cmp/target/release/version $out site | "$@"', "send", data, tostring(#without) },
            vim.list_extend(without, command(host, ("mkdir -p %s && rm -rf %s/site && tar xzf - -C %s && echo %s > %s/plugins"):format(share, share, share, plugins_now, share)))))
        if r.code ~= 0 then fail("Copying failed: " .. vim.trim(r.stderr)) end
    end
    if setup ~= setup_now then
        say("Copying your setup to " .. host)
        local r = step(co, { "sh", "-c", 'from=$1; shift; tar czf - -C "$from" --exclude=.git . | "$@"', "send", config, unpack(command(host, ("rm -rf ~/.config/%s && mkdir -p ~/.config/%s && tar xzf - -C ~/.config/%s && echo %s > %s/setup"):format(name, name, name, setup_now, share))) })
        if r.code ~= 0 then fail("Copying failed: " .. vim.trim(r.stderr)) end
    end
end

-- Which folder to work in: what is still open there, what you used before, and then the rest of your home folder
local function choose(co, host)
    say("Looking at the folders on " .. host)
    local r = step(co, command(host, "sh -s"), { stdin = table.concat(vim.fn.readfile(here .. "/folders.sh"), "\n") .. "\n", text = true })
    local list, seen = {}, {}
    local function add(folder, note) if not seen[folder] then seen[folder] = true; list[#list + 1] = { folder = folder, note = note } end end
    local found = vim.split(vim.trim(r.stdout or ""), "\n", { trimempty = true })
    for _, line in ipairs(found) do if line:sub(1, 5) == "open " then add(line:sub(6), "still open") end end
    for _, old in ipairs(recent()) do
        local computer, folder = old:match("^([^:]+):(.+)$")
        if computer == host then add(folder, "recent") end
    end
    add("~", "home folder")
    list[#list + 1] = { note = "Type a folder" }
    for _, line in ipairs(found) do if line:sub(1, 4) == "dir " then add(line:sub(5), "") end end
    vim.schedule(function()
        vim.ui.select(list, { prompt = "Folder on " .. host, format_item = function(f) return f.folder and f.folder .. (f.note ~= "" and "  " .. f.note or "") or f.note end }, function(choice)
            if choice and not choice.folder then return vim.ui.input({ prompt = "Folder on " .. host, default = "~/" }, function(typed) coroutine.resume(co, typed) end) end
            coroutine.resume(co, choice and choice.folder)
        end)
    end)
    local folder = coroutine.yield()
    return folder ~= "" and folder or nil
end

local function connect(co, target)
    local host, folder = target:match("^([^:]+):?(.*)$")
    if not host or host:sub(1, 1) == "-" then fail("Not a computer: " .. target) end
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.bo[buf].modified and vim.bo[buf].buflisted and vim.bo[buf].buftype == "" then fail("Save your files here first") end
    end
    vim.fn.mkdir(runtime, "p", "0700")
    if connected[host] and step(co, ssh("-O", "check", host)).code ~= 0 then connected[host] = nil end
    if not connected[host] then
        say("Connecting to " .. host)
        login(co, host)
    end
    if folder == "" then
        folder = choose(co, host)
        if not folder then return hush() end
        say("Opening " .. folder .. " on " .. host)
    end
    prepare(co, host)

    local script = table.concat(vim.fn.readfile(here .. "/server.sh"), "\n") .. "\n"
    local r = step(co, command(host, "sh -s " .. quote(folder)), { stdin = script, text = true })
    local there = vim.trim(r.stdout or ""):match("(/tmp/" .. vim.pesc(name) .. "%-%d+/%d+%.sock)$")
    if not there then fail(vim.trim(r.stderr) ~= "" and vim.trim(r.stderr) or "Neovim didn't start on " .. host) end

    local socket = ("%s/%s"):format(runtime, vim.fn.sha256(host .. there):sub(1, 12))
    if not vim.uv.fs_stat(socket) then
        local f = step(co, ssh("-O", "forward", "-L", socket .. ":" .. there, host))
        if f.code ~= 0 then fail(host .. " doesn't pass connections on (AllowStreamLocalForwarding): " .. vim.trim(f.stderr)) end
    end
    local ok, channel = pcall(vim.fn.sockconnect, "pipe", socket, { rpc = true })
    if not ok or channel == 0 then os.remove(socket); fail("Neovim on " .. host .. " doesn't answer") end
    -- So that it knows the way back
    vim.rpcrequest(channel, "nvim_exec_lua", "vim.g.remote_host, vim.g.remote_home = ...", { host, vim.v.servername })
    vim.fn.chanclose(channel)
    remember(host .. ":" .. folder)

    -- This Neovim waits in the background. When the window doesn't come back, because the line broke, it isn't needed.
    local line = vim.uv.new_pipe(false)
    line:connect(socket, function(err)
        if err then return end
        line:read_start(function(_, data)
            if data then return end
            line:close()
            vim.defer_fn(function() os.remove(socket); if #vim.api.nvim_list_uis() == 0 then vim.cmd("silent! qall") end end, 1500)
        end)
    end)
    hush()
    vim.cmd("connect " .. vim.fn.fnameescape(socket))
end

local function go(work, ...)
    local words = { ... }
    local co
    co = coroutine.create(function()
        local ok, why = pcall(work, co, unpack(words))
        if not ok then say(type(why) == "table" and why.remote or tostring(why), vim.log.levels.ERROR) end
    end)
    coroutine.resume(co)
end

-- `target` is a name from ~/.ssh/config or user@computer. Without a folder after a colon it asks for one.
function M.open(target) go(connect, target) end

-- From the other computer: the window goes back to your own Neovim. What is open there stays.
function M.back()
    local home = vim.g.remote_home
    if home then vim.cmd("silent! connect " .. vim.fn.fnameescape(home)) end
end

-- Everything this has put on a computer
function M.remove(host)
    if host == "" then return say("Which one? :Remote! computer") end
    if vim.fn.confirm("Remove Neovim and its setup from " .. host .. "?", "&Remove\n&Cancel", 2) ~= 1 then return end
    go(function(co)
        vim.fn.mkdir(runtime, "p", "0700")
        if not connected[host] then login(co, host) end
        local r = step(co, command(host, ('pkill -u "$(id -u)" -f "[n]vim-remote/app/bin/nvim"; rm -rf ~/.config/%s ~/.local/share/%s ~/.local/state/%s ~/.cache/%s "/tmp/%s-$(id -u)"'):format(name, name, name, name, name)))
        hush()
        vim.notify(r.code == 0 and "Removed from " .. host or "Something couldn't be removed: " .. vim.trim(r.stderr))
    end)
end

vim.api.nvim_create_autocmd("VimLeave", { callback = function()
    for host in pairs(connected) do vim.system(ssh("-O", "exit", host)):wait(1000) end
    vim.fn.delete(runtime, "rf")
end })

return M
