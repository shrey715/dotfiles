hl.config({
    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = 0,
        float_switch_override_focus = 0, -- on a floating workspace a click chooses the window, not the pointer

        touchpad = {
            natural_scroll       = true,
            tap_to_click         = true,
            tap_and_drag         = true,
            disable_while_typing = true,
            clickfinger_behavior = true, -- press with two fingers for a right click
        },
    },
})

-- A click on a title bar that moves a little isn't a drag yet.
hl.config({ binds = { drag_threshold = 4 } })

-- Gestures are in after.lua.
