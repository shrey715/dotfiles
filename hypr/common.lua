-- Small things that the files about windows share.
local C = {}

function C.xy(v) return v.x or v[1], v.y or v[2] end
function C.by(window) return "address:" .. window.address end
-- What the title bar takes above a window, and its tabs (hypr/look.lua: 28 high, with 5 around them).
function C.above(window) return (titlebars and titlebars(window) or 0) + (window.group and 38 or 0) end
function C.tagged(window, tag)
    for _, t in ipairs(type(window.tags) == "table" and window.tags or {}) do if t == tag then return true end end
    return false
end
function C.tag(window, name, on) hl.dispatch(hl.dsp.window.tag({ tag = (on and "+" or "-") .. name, window = C.by(window) })) end

-- The screen without the bar at the top, as Hyprland counts it.
function C.area(monitor)
    local m = monitor or hl.get_active_monitor()
    local w, h = m.width / m.scale, m.height / m.scale
    if m.transform % 2 == 1 then w, h = h, w end
    local r = type(m.reserved) == "table" and m.reserved or {}
    local left, top, right, bottom = r.left or r[1] or 0, r.top or r[2] or 0, r.right or r[3] or 0, r.bottom or r[4] or 0
    return { x = m.x + left, y = m.y + top, w = w - left - right, h = h - top - bottom }
end

-- With its title bar inside.
function C.place(window, x, y, w, h)
    local bar = C.above(window)
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(w), y = math.floor(h - bar), window = C.by(window) }))
    hl.dispatch(hl.dsp.window.move({ x = math.floor(x), y = math.floor(y + bar), window = C.by(window) }))
end

return C
