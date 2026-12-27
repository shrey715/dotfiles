-- Shake the pointer and it grows, so you can find it. It is a shake when the pointer went a lot further
-- in the last moment than the box it stayed in. quickshell/desk/Found.qml draws the large one.
if shake == false then return end -- turned off in the Settings window

local tick, moment = 30, 0.7
local trail, grown, last, clock = {}, false, 0, 0
local slow, fast

local function say(shaking)
    grown = shaking
    hl.dispatch(hl.dsp.event(shaking and "pointer shaken" or "pointer still"))
end

local function follow()
    local at = hl.get_cursor_pos()
    if not at then return end
    clock = clock + tick / 1000
    local before = trail[#trail]
    if not before or before.x ~= at.x or before.y ~= at.y then
        trail[#trail + 1] = { x = at.x, y = at.y, time = clock }
    elseif not grown and clock - before.time > 1 then
        fast:set_enabled(false) -- nobody is moving it, so look less often
        slow:set_enabled(true)
        return
    end
    while trail[2] and clock - trail[1].time > moment do table.remove(trail, 1) end

    local way, x1, x2, y1, y2 = 0, at.x, at.x, at.y, at.y
    for i, p in ipairs(trail) do
        if i > 1 then way = way + math.sqrt((p.x - trail[i - 1].x) ^ 2 + (p.y - trail[i - 1].y) ^ 2) end
        x1, x2, y1, y2 = math.min(x1, p.x), math.max(x2, p.x), math.min(y1, p.y), math.max(y2, p.y)
    end
    local box = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    if box > 80 and way > box * 3.5 then
        last = clock
        if not grown then say(true) end
    elseif grown and clock - last > 0.5 then
        say(false)
    end
end

local function wake()
    local at, before = hl.get_cursor_pos(), trail[#trail]
    if at and before and at.x == before.x and at.y == before.y then return end
    slow:set_enabled(false)
    fast:set_enabled(true)
end

fast = hl.timer(follow, { timeout = tick, type = "repeat" })
slow = hl.timer(wake, { timeout = 150, type = "repeat" })
slow:set_enabled(false)
