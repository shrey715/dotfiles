pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Writes your settings down in the way Hyprland reads them: hypr/settings.lua, which hypr/hyprland.lua loads.
Singleton {
    id: root
    function owns(name: string): bool { return name in options || name in special || name === "capsKey" || name === "layoutKeys"; }
    function write(): void { file.setText(lua()); reload.restart(); }
    // Settings were changed while this wasn't running, or are written in a new way.
    function behind(): bool { return (Object.keys(Prefs.saved).length > 0 || file.text() !== "") && file.text() !== lua(); }
    FileView { id: file; path: Prefs.home + "/.config/hypr/settings.lua"; printErrors: false; blockLoading: true }
    Timer { id: reload; interval: 200; onTriggered: Quickshell.execDetached(["hyprctl", "reload"]) }

    readonly property var options: ({
        cursorHide: "cursor.inactive_timeout",
        mouseSpeed: "input.sensitivity", mouseNatural: "input.natural_scroll", mouseScroll: "input.scroll_factor", mouseLeft: "input.left_handed", middlePaste: "misc.middle_click_paste",
        padNatural: "input.touchpad.natural_scroll", padTap: "input.touchpad.tap_to_click", padTyping: "input.touchpad.disable_while_typing", padScroll: "input.touchpad.scroll_factor",
        padDrag: "input.touchpad.tap_and_drag", padLock: "input.touchpad.drag_lock", padFingers: "input.touchpad.clickfinger_behavior", padMiddle: "input.touchpad.middle_button_emulation",
        keyDelay: "input.repeat_delay", keyRate: "input.repeat_rate", numlock: "input.numlock_by_default",
        gapIn: "general.gaps_in", gapOut: "general.gaps_out", border: "general.border_size", corner: "decoration.rounding", blur: "decoration.blur.enabled", shadow: "decoration.shadow.enabled",
        dim: "decoration.dim_inactive", fade: "decoration.inactive_opacity", layout: "general.layout", follow: "input.follow_mouse", snap: "general.snap.enabled", edges: "general.resize_on_border"
    })
    // Everything that goes into a file Hyprland runs passes one of these. A settings file from somebody else can
    // then hold strange values, but never code.
    function q(v: var): string { return '"' + String(v).replace(/[\\"\x00-\x1f\x7f]/g, c => "\\" + String(c.charCodeAt(0)).padStart(3, "0")) + '"'; }
    function n(v: var): string { const x = Number(v); return Number.isFinite(x) ? String(x) : "0"; }
    function b(v: var): string { return v === true ? "true" : "false"; }
    // Of the kind the standard has.
    function lit(name: string, v: var): string { const kind = typeof Prefs.standard[name]; return kind === "number" ? n(v) : kind === "boolean" ? b(v) : q(v); }
    function map(v: var): var { return v && typeof v === "object" && !Array.isArray(v) ? v : {}; }
    function rows(v: var): var { return Array.isArray(v) ? v.filter(r => r && typeof r === "object") : []; }

    // What needs more than one option.
    readonly property var special: ({
        cursor: v => `hl.env("XCURSOR_THEME", ${q(v)})`,
        cursorSize: v => `hl.env("XCURSOR_SIZE", "${n(v)}")`,
        cursorShake: v => `shake = ${b(v)}`,
        hiddenApps: v => `hidden_options = { ${rows(v).map(a => `{ id = ${q(a.id)}, name = ${q(a.name)} }`).join(", ")} }`,
        superAlone: v => `super_alone = ${b(v)}`,
        mouseSteady: v => `hl.config({ ["input.accel_profile"] = ${v === true ? '"flat"' : '"adaptive"'} })`,
        layouts: v => `hl.config({ ["input.kb_layout"] = ${q(rows(v).map(l => l.layout).join(","))}, ["input.kb_variant"] = ${q(rows(v).map(l => l.variant ?? "").join(","))} })`,
        pace: v => moves(), animOpen: v => moves(), animClose: v => moves(), animSpaces: v => moves(), animWindowPace: v => moves(), animSpacePace: v => moves(), animOff: v => moves(),
        tbHeight: v => bars(), tbTitle: v => bars(), tbAlign: v => bars(), tbSize: v => bars(), tbSide: v => bars(), tbDouble: v => bars(), tbButtons: v => bars(),
        talkKey: v => /^(Control_R|Pause|F9|F10|Menu)$/.test(v) ? `talk_key = "${v}"` : "",
        askRecord: v => `hl.config({ ["ecosystem.enforce_permissions"] = ${b(v)} })`,
        edgeSnap: v => `edge_snap = ${b(v)}`, snapStrip: v => `snap_strip = ${b(v)}`, snapAssist: v => `snap_assist = ${b(v)}`, snapLink: v => `link_snapped = ${b(v)}`,
        gestures: v => `gesture_options = { ${Object.keys(map(v)).map(k => `[${q(k)}] = ${q(v[k])}`).join(", ")} }`,
        buttons: v => `button_options = { ${Object.keys(map(v)).filter(k => v[k]).map(k => `[${q(k)}] = ${q(v[k])}`).join(", ")} }`,
        devices: v => Object.keys(map(v)).map(name => device(name, map(v[name]))).filter(Boolean).join("\n"),
        rules: v => rows(v).map(r => rowRule(r)).filter(Boolean).join("\n"),
        spaceCount: v => rooms(), spaceAround: v => rooms(), spaceFixed: v => rooms(), spaceLayouts: v => rooms(),
        barHeight: v => `bar_height = ${n(v)}`,
        filter: v => ["gray", "invert", "protan", "deutan", "tritan"].includes(v) ? `hl.config({ ["decoration.screen_shader"] = os.getenv("HOME") .. "/.config/hypr/shaders/${v}.frag" })` : "",
        lineTone: v => borders(),
        tint: v => borders(),
        ink: v => borders(),
        ground: v => borders(),
        monitors: v => screens(v)
    })
    function device(name: string, d: var): string {
        const o = [];
        if ("speed" in d) o.push(`sensitivity = ${n(d.speed)}`);
        if ("scroll" in d) o.push(`scroll_factor = ${n(d.scroll)}`);
        if ("natural" in d) o.push(`natural_scroll = ${b(d.natural)}`);
        if ("left" in d) o.push(`left_handed = ${b(d.left)}`);
        if ("steady" in d) o.push(`accel_profile = ${d.steady === true ? '"flat"' : '"adaptive"'}`);
        if ("off" in d) o.push(`enabled = ${b(d.off !== true)}`);
        return o.length ? `hl.device({ name = ${q(name)}, ${o.join(", ")} })` : "";
    }
    function rowRule(r: var): string {
        const o = [], part = n(Number(r.size) / 100);
        if (r.space) o.push(`workspace = "${n(r.space)} silent"`);
        if (r.float) o.push(`float = ${b(r.float === "yes")}`);
        if (r.float === "yes" && r.size) o.push(`size = "(monitor_w*${part}) (monitor_h*${part})", center = true`);
        if (r.clear && r.clear < 1) o.push(`opacity = "${n(r.clear)}"`);
        if (r.pin) o.push("pin = true" + (r.float ? "" : ", float = true"));
        if (r.big) o.push("maximize = true");
        if (r.awake) o.push('idle_inhibit = "focus"');
        if (r.hidden) o.push("no_screen_share = true");
        const app = String(r.app ?? "");
        return app && o.length ? `hl.window_rule({ name = ${q("yours-" + app)}, match = { class = ${q("^(" + app.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + ")$")} }, ${o.join(", ")} })` : "";
    }
    // One screen, and all of them. The laptop's own is only off while another one is there (hypr/rules.lua).
    function screen(s: var): string {
        const own = String(s.name).startsWith("eDP"), output = q(own || !s.description ? s.name : "desc:" + s.description);
        if (!s.on) return own ? "" : `hl.monitor({ output = ${output}, disabled = true })`;
        return `hl.monitor({ output = ${output}, disabled = false, mode = ${q(s.mode)}, position = ${s.mirror ? '"auto"' : `"${n(s.x)}x${n(s.y)}"`}, scale = ${n(s.scale)}, transform = ${n(s.turn)}, mirror = ${q(s.mirror ?? "")}, cm = ${q(s.cm ?? "auto")}, bitdepth = ${s.deep ? 10 : 8}, vrr = ${n(s.vrr)}${s.icc ? `, icc = ${q(s.icc)}` : ""} })`;
    }
    function screens(v: var): string {
        const own = rows(v).find(s => String(s.name).startsWith("eDP") && !s.on);
        return [...rows(v).map(s => screen(s)).filter(Boolean), ...(own ? [`laptop_screen_off = ${q(own.name)}`] : [])].join("\n");
    }
    // The same line whichever of them changed. `lua` writes it once.
    function hex(v: string): string { return /^#[0-9a-f]{6}$/i.test(v) ? `"rgb(${v.slice(1)})"` : '"rgb(000000)"'; }
    function borders(): string { return `hl.config({ ["general.col.active_border"] = ${hex(Prefs.now.lineTone || Prefs.now.ink)}, ["misc.background_color"] = ${hex(Prefs.now.ground)} })\n` + bars(); }
    function bars(): string {
        const g = Qt.color(Prefs.now.ground), i = Qt.color(Prefs.now.ink), mid = (a, b) => Math.round((a + (b - a) * 0.155) * 255).toString(16).padStart(2, "0");
        return `bar_options = { ground = ${hex(Prefs.now.ground)}, ink = ${hex(Prefs.now.ink)}, tint = ${hex(Prefs.now.tint)}, raised = "rgb(${mid(g.r, i.r)}${mid(g.g, i.g)}${mid(g.b, i.b)})", height = ${n(Prefs.now.tbHeight)}, title = ${b(Prefs.now.tbTitle)}, align = ${q(Prefs.now.tbAlign)}, size = ${n(Prefs.now.tbSize)}, side = ${q(Prefs.now.tbSide)}, double = ${q(Prefs.now.tbDouble)}, buttons = { ${(Array.isArray(Prefs.now.tbButtons) ? Prefs.now.tbButtons : []).map(k => q(k)).join(", ")} } }`;
    }
    function moves(): string { return `animation_options = { pace = ${n(Prefs.now.pace)}, open = ${q(Prefs.now.animOpen)}, close = ${q(Prefs.now.animClose)}, spaces = ${q(Prefs.now.animSpaces)}, window_pace = ${n(Prefs.now.animWindowPace)}, space_pace = ${n(Prefs.now.animSpacePace)}, off = { ${(Array.isArray(Prefs.now.animOff) ? Prefs.now.animOff : []).map(k => `[${q(k)}] = true`).join(", ")} } }`; }
    function rooms(): string { return `space_options = { count = ${n(Prefs.now.spaceCount)}, around = ${b(Prefs.now.spaceAround)}, fixed = ${b(Prefs.now.spaceFixed)}, layouts = { ${Object.keys(map(Prefs.now.spaceLayouts)).filter(k => /^\d+$/.test(k)).map(k => `[${q(k)}] = ${q(Prefs.now.spaceLayouts[k])}`).join(", ")} } }`; }
    function lua(): string {
        const lines = Object.keys(Prefs.saved).map(k => options[k] ? `hl.config({ ["${options[k]}"] = ${lit(k, Prefs.saved[k])} })` : special[k] ? special[k](Prefs.saved[k]) : "");
        if ("capsKey" in Prefs.saved || "layoutKeys" in Prefs.saved || Prefs.now.layouts.length > 1) lines.push(`hl.config({ ["input.kb_options"] = ${q([Prefs.now.layouts.length > 1 ? Prefs.now.layoutKeys : "", Prefs.now.capsKey].filter(Boolean).join(","))} })`);
        return "-- Written by the Settings window. Change them there, or this is overwritten.\n" + [...new Set(lines.filter(Boolean).join("\n").split("\n"))].join("\n") + "\n";
    }
    function cursor(): void {
        Quickshell.execDetached(["sh", "-c", `
            hyprctl setcursor "$1" "$2"
            gsettings set org.gnome.desktop.interface cursor-theme "$1"
            gsettings set org.gnome.desktop.interface cursor-size "$2"
            systemctl --user set-environment "XCURSOR_THEME=$1" "XCURSOR_SIZE=$2"
        `, "cursor", Prefs.now.cursor, String(Prefs.now.cursorSize)]);
    }
}
