pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Your settings. What you changed is in ~/.config/desktop/settings.json, and only that: everything else stays as
// these dotfiles have it. The part Hyprland needs is written to ~/.config/hypr/settings.lua.
Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property string ask: home + "/.local/bin/desk-ask"   // bin/desk-ask.rs: lists of apps, cursors, printers
    property bool shown: false       // the window
    property string part: "Personalization"     // and what it shows
    // Every part of the window, in groups. The words are what the search and the launcher find it by.
    readonly property var parts: [
        { name: "Displays", group: "Devices", words: "monitor display resolution scale mirror rotate refresh color profile icc hdr vrr", keys: ["monitors", "colors"] },
        { name: "Brightness", group: "Devices", words: "backlight keyboard light" },
        { name: "Night light", group: "Devices", words: "warm evening blue", keys: ["nightOn", "nightMode", "nightFrom", "nightTo", "nightWarmth", "nightDay", "nightFade"] },
        { name: "Sound", group: "Devices", words: "speaker microphone volume output input push to talk balance louder lyrics", keys: ["soundNotice", "soundVolume", "soundPlug", "soundStep", "soundMost", "talkKey", "lyrics"] },
        { name: "Mouse & touchpad", group: "Devices", words: "mouse touchpad scroll speed tap click left handed", keys: ["mouseSpeed", "mouseSteady", "mouseNatural", "mouseScroll", "mouseLeft", "middlePaste", "padNatural", "padTap", "padTyping", "padScroll", "padDrag", "padLock", "padFingers", "padMiddle", "devices"] },
        { name: "Keyboard", group: "Devices", words: "layout language repeat caps lock num", keys: ["layouts", "layoutKeys", "superAlone", "capsKey", "keyDelay", "keyRate", "numlock"] },
        { name: "Printers", group: "Devices", words: "print cups" },
        { name: "Network", group: "Connections", words: "wifi vpn wired hotspot airplane" },
        { name: "Bluetooth", group: "Connections", words: "headphones pair" },
        { name: "Phone", group: "Connections", words: "kde connect tablet" },
        { name: "Personalization", group: "Appearance", words: "wallpaper background cursor pointer look theme slideshow", keys: ["quoteEvery", "quoteKind", "deskTiles", "deskColumns", "deskRows", "deskSpot", "deskSize", "deskGlass", "deskPicture", "boardCards", "wallFade", "wallMode", "wallEvery", "wallMix", "wallNight", "wallScreens", "cursor", "cursorSize", "cursorHide", "cursorShake"] },
        { name: "Colors", group: "Appearance", words: "accent theme look black red background text save", keys: ["ground", "ink", "tint", "tintFollows", "round", "hair", "lineTone", "fillOn", "digits", "marks"] },
        { name: "Fonts", group: "Appearance", words: "font text size scale" },
        { name: "Animations", group: "Appearance", words: "animation movement speed slide fade", keys: ["pace", "animOpen", "animClose", "animSpaces", "animWindowPace", "animSpacePace"] },
        { name: "Top bar", group: "Desktop", words: "clock tray status height order hide auto floating tiled dots lights glow", keys: ["barHeight", "barGlass", "barTitle", "barMusic", "barDate", "barSeconds", "barAway", "barAwayFree", "barStay", "barSides", "glowCall", "glowCharge", "glowTimer", "glowNotice"] },
        { name: "Dock", group: "Desktop", words: "taskbar pin icons size hide auto floating tiled", keys: ["dockSize", "dockHide", "dockHideFree", "dockStay", "dockGrow", "dockOthers", "dockPreviews", "dockClick", "dockMiddle", "dockHere"] },
        { name: "Notifications", group: "Desktop", words: "quiet mute do not disturb", keys: ["noticeTime", "noticeFull", "noticeMuted", "noticeAlways", "quietTimes", "quietMorning", "quietPlan", "quietFrom", "quietTo"] },
        { name: "Weather", group: "Desktop", words: "city place temperature", keys: ["place"] },
        { name: "Calendars", group: "Desktop", words: "events google ical ics appointment reminder", keys: ["remind"] },
        { name: "Windows", group: "Windows", words: "gaps border corners blur shadow focus tiling opacity", keys: ["gapIn", "gapOut", "border", "corner", "blur", "shadow", "dim", "fade", "layout", "follow", "snap", "edges", "edgeSnap", "snapStrip", "snapAssist", "snapLink"] },
        { name: "Title bars", group: "Windows", words: "buttons close minimize maximize titlebar keep above below", keys: ["tbHeight", "tbTitle", "tbAlign", "tbSize", "tbSide", "tbDouble", "tbButtons"] },
        { name: "Window rules", group: "Windows", words: "window rule always workspace floating opacity", keys: ["rules"] },
        { name: "Workspaces", group: "Windows", words: "desktops number name wrap", keys: ["spaceCount", "spaceNames", "spaceAround", "spaceFixed", "spaceSay", "hiddenApps"] },
        { name: "Shortcuts", group: "Controls", words: "keys binds" },
        { name: "Gestures", group: "Controls", words: "swipe fingers mouse buttons back forward", keys: ["gestures", "buttons"] },
        { name: "Hot corners", group: "Controls", words: "edge overview", keys: ["corners"] },
        { name: "Power", group: "System", words: "lock and sleep dim screen timeout suspend lid button battery charge game mode", keys: ["idleDim", "idleLock", "idleOff", "idleSleep", "lid", "powerKey", "onBattery", "onPower", "powerSplit", "acDim", "acLock", "acOff", "acSleep", "lowWarn", "lowAt", "lowDo", "pauseMusic", "gameAuto"] },
        { name: "Screen time", group: "System", words: "usage apps hours day week", keys: ["screenTime"] },
        { name: "Startup & session", group: "System", words: "startup autostart session restore script", keys: ["leaveAsk", "restoreApps"] },
        { name: "Default apps", group: "System", words: "browser open with" },
        { name: "Files and privacy", group: "System", words: "folders downloads recent history flatpak permission clipboard screen record capture", keys: ["keepClips", "askRecord"] },
        { name: "Encrypted folders", group: "System", words: "vault password secret private gocryptfs lock", keys: ["vaultIdle"] },
        { name: "Firewall", group: "System", words: "network security ufw ports block allow ssh" },
        { name: "Region & language", group: "System", words: "date time zone clock language format week", keys: ["clock24", "weekStart"] },
        { name: "Accessibility", group: "System", words: "zoom magnifier color blind invert gray motion", keys: ["filter"] },
        { name: "Backup", group: "System", words: "reset default export import restore changed" },
        { name: "Account", group: "System", words: "user picture password account name greeting", keys: ["callMe"] },
        { name: "About", group: "System", words: "update version hardware computer" }
    ]
    function visit(name: string): void { if (name) part = name; shown = true; }
    readonly property var standard: ({
        ground: "#000000", ink: "#f4f4f2", tint: "#f2383c",
        round: 1, hair: 0, lineTone: "", fillOn: false, digits: "dots", marks: "none",
        cursor: "Bibata-Modern-Ice", cursorSize: 24, cursorHide: 5, cursorShake: true,
        mouseSpeed: 0, mouseSteady: false, mouseNatural: false, mouseScroll: 1, mouseLeft: false, middlePaste: true,
        padNatural: true, padTap: true, padTyping: true, padScroll: 1, padDrag: true, padLock: false, padFingers: true, padMiddle: false,
        layouts: [{ layout: "us", variant: "", name: "English (US)" }], layoutKeys: "grp:alt_shift_toggle", capsKey: "", superAlone: true, keyDelay: 600, keyRate: 25, numlock: false,
        gapIn: 4, gapOut: 10, border: 2, corner: 10, blur: true, shadow: true, dim: false, fade: 1, pace: 1, layout: "dwindle", follow: 1, snap: true, edges: true,
        deskTiles: [
            { kind: "clock", x: 0, y: 0 }, { kind: "weather", x: 2, y: 0 },
            { kind: "music", x: 0, y: 1 }, { kind: "date", x: 2, y: 1 }, { kind: "picture", x: 3, y: 1 },
            { kind: "system", x: 0, y: 2 }, { kind: "sound", x: 2, y: 2 }
        ], deskSpot: "leftdown", deskColumns: 4, deskRows: 3, deskSize: 1, deskGlass: 0.72, deskPicture: "", boardCards: ["today", "weather", "system", "network", "music"],
        callMe: "", quoteEvery: 0, quoteKind: "",
        noticeTime: 5.5, noticeFull: false, noticeMuted: [], noticeAlways: [],
        quietTimes: [30, 60, 180], quietMorning: "08:00", quietPlan: false, quietFrom: "22:00", quietTo: "07:00",
        corners: {},
        barHeight: 36, barGlass: 1, barTitle: true, barMusic: true, barDate: "ddd d", barSeconds: false, barAway: "never", barAwayFree: "never", barStay: 0.6,
        barOrder: ["tray", "awake", "drives", "phone", "bluetooth", "vpn", "network", "layout", "brightness", "sound", "timer", "battery", "power"], barHide: [], barSides: null,
        glowCall: true, glowCharge: true, glowTimer: true, glowNotice: false,
        tbHeight: 38, tbTitle: true, tbAlign: "center", tbSize: 11, tbSide: "right", tbDouble: "maximize", tbButtons: ["close", "maximize", "minimize", "above", "menu"],
        tintFollows: false, screenTime: true, lyrics: true, wallFade: true, wallMode: "one", wallEvery: 30, wallMix: true, wallNight: "", wallScreens: {},
        rules: [], edgeSnap: true, snapStrip: true, snapAssist: true, snapLink: true, gestures: {}, buttons: {}, devices: {},
        spaceCount: 4, spaceNames: {}, spaceAround: false, spaceFixed: false, spaceSay: false, hiddenApps: [{ id: "spotify", name: "Spotify" }],
        animOpen: "popin", animClose: "popin", animSpaces: "slide", animWindowPace: 1, animSpacePace: 1,
        dockSize: 44, dockHide: "room", dockHideFree: "room", dockStay: 0.5, dockGrow: true, dockOthers: true, dockPreviews: true, dockClick: "minimize", dockMiddle: "new", dockHere: false,
        drivesOpen: true, place: null, monitors: [], colors: {},
        idleDim: 4, idleLock: 8, idleOff: 9, idleSleep: 20, lid: "sleep", powerKey: "off", onBattery: "", onPower: "",
        nightOn: true, nightMode: "times", nightFrom: "19:00", nightTo: "06:30", nightWarmth: 5000, nightDay: 6500, nightFade: 0,
        soundNotice: false, soundVolume: false, soundPlug: false, soundStep: 5, soundMost: 100, talkKey: "",
        powerSplit: false, acDim: 10, acLock: 15, acOff: 20, acSleep: 0, lowWarn: 20, lowAt: 5, lowDo: "none", pauseMusic: true,
        leaveAsk: true, restoreApps: false, keepClips: true, askRecord: false, gameAuto: true, alarms: [], clocks: [], remind: 10, vaultIdle: 0,
        clock24: true, weekStart: -1, filter: ""
    })
    property var saved: ({})
    // Your order of the icons, with those that are new since you made it
    // Which pieces of the top bar are in which notch. Before you arrange them, it follows the older settings.
    readonly property var barKinds: ["workspaces", "title", "music", "date", "clock", "notices", "weather", "processor", "record", ...standard.barOrder]
    readonly property var sides: {
        const s = now.barSides, only = list => (Array.isArray(list) ? list : []).filter(k => barKinds.includes(k));
        if (s) return { left: only(s.left), middle: only(s.middle), right: only(s.right) };
        return { left: ["workspaces", ...(now.barTitle ? ["title"] : [])], middle: [...(now.barMusic ? ["music"] : []), ...(now.barDate ? ["date"] : []), "clock", "notices"], right: barOrder.filter(k => !now.barHide.includes(k)) };
    }
    readonly property var barOrder: [...now.barOrder, ...standard.barOrder.filter(n => !now.barOrder.includes(n))]
    readonly property var now: Object.assign({}, standard, saved)

    function set(name: string, value: var): void { change({ [name]: value }); }
    function reset(names: var): void { const what = {}; for (const n of names) what[n] = standard[n]; change(what); }
    function changed(names: var): bool { return (names ?? []).some(n => n in saved); }
    // A rule for one app: what isn't in `what` stays as it was.
    property string ruleOf: ""       // the app whose rule is open
    function rule(app: string, name: string, what: var): void {
        const old = now.rules.find(r => r.app === app) ?? { app, name };
        const next = Object.assign({}, old, what);
        for (const k of Object.keys(next)) if (!next[k]) delete next[k];
        set("rules", [...now.rules.filter(r => r.app !== app), ...(Object.keys(next).length > 2 || what.keep ? [next] : [])]);
    }
    // "padNatural" as words: "Touchpad natural"
    function title(name: string): string {
        const whole = ({ ground: "Background", ink: "Text color", tint: "Accent color", place: "Location", idleOff: "Idle screen off", acOff: "Plugged in, screen off", colors: "Display profiles", monitors: "Displays", dockHere: "Dock, current workspace only", barAway: "Top bar, auto-hide", barAwayFree: "Top bar, auto-hide when floating", barStay: "Top bar, auto-hide delay", dockStay: "Dock, auto-hide delay", dockHide: "Dock, auto-hide", dockHideFree: "Dock, auto-hide when floating", gapIn: "Inner gaps", gapOut: "Outer gaps", keepClips: "Clipboard history",
            fade: "Inactive opacity", follow: "Focus", layout: "Tiling layout", rules: "Window rules", remind: "Calendar reminder", clocks: "World clocks", pace: "Animation speed", askRecord: "Ask before screen recording", spaceSay: "Show workspace name", gameAuto: "Automatic game mode", vaultIdle: "Encrypted folders, auto-lock", powerSplit: "Separate settings when plugged in", devices: "Per-device settings", powerKey: "Power button", lid: "Lid close", onBattery: "Power mode on battery", onPower: "Power mode when plugged in", lowWarn: "Low battery warning", lowAt: "Critical level", lowDo: "At critical level", leaveAsk: "Confirm logout", restoreApps: "Restore previous session", filter: "Color filter", clock24: "24-hour clock", weekStart: "First day of week", talkKey: "Push to talk", alarms: "Alarms", snap: "Magnetic edges", edges: "Resize by border", edgeSnap: "Snap to screen edges" })[name];
        if (whole) return whole;
        const start = { pad: "Touchpad", tb: "Title bar", bar: "Top bar", ac: "Plugged in", idle: "Idle", wall: "Wallpaper", desk: "Desktop widgets,", anim: "Animation", dock: "Dock", night: "Night light", space: "Workspace", sound: "Sound", notice: "Notification", quiet: "Do not disturb," }, m = /^([a-z]+)([A-Z].*)$/.exec(name);
        return m && start[m[1]] ? start[m[1]] + m[2].replace(/([A-Z0-9]+)/g, " $1").toLowerCase() : name.replace(/([A-Z0-9]+)/g, " $1").toLowerCase().replace(/^./, c => c.toUpperCase());
    }
    // After loading a backup: everything is written and applied again.
    function reread(): void { Quickshell.execDetached(["systemctl", "--user", "restart", "quickshell"]); }
    function applyAll(): void {
        settings.setText(lua()); reload.restart();
        writeIdle();
        clips();
        night.setText(nightText()); nightAgain.restart();
        cursor();
        paint.restart();
    }
    // Several at once. What is the same as the standard isn't kept, so it follows the dotfiles again.
    function change(what: var): void {
        const names = Object.keys(what).filter(n => n in standard && JSON.stringify(now[n]) !== JSON.stringify(what[n]));
        if (!names.length) return;
        const next = Object.assign({}, saved);
        for (const n of names) if (JSON.stringify(what[n]) === JSON.stringify(standard[n])) delete next[n]; else next[n] = what[n];
        saved = next;
        file.setText(JSON.stringify(saved, null, 2) + "\n");
        const any = test => names.some(test);
        if (any(n => options[n] || special[n] || n === "capsKey" || n === "layoutKeys")) { settings.setText(lua()); reload.restart(); }
        if (any(n => n.startsWith("idle") || /^ac[A-Z]/.test(n) || n === "powerSplit" || n === "pauseMusic")) writeIdle();
        if (any(n => n.startsWith("night") || n === "place")) { night.setText(nightText()); nightAgain.restart(); }
        if (any(n => n === "keepClips")) clips();
        if (any(n => n === "cursor" || n === "cursorSize")) cursor();
        if (any(n => ["ground", "ink", "tint"].includes(n))) paint.restart();
    }
    // The colors of everything that isn't this shell: GTK and KDE apps, and the terminal.
    Timer { id: paint; interval: 400; onTriggered: Quickshell.execDetached(["sh", "-c", 'exec "$(readlink -f ~/.config/quickshell)/../theme/apply"']) }

    // ---- whole looks, saved under a name

    readonly property var lookKeys: {
        let all = [];
        for (const p of parts) if (["Personalization", "Colors", "Windows", "Dock", "Top bar", "Title bars"].includes(p.name)) all = all.concat(p.keys ?? []);
        return all;
    }
    property var looks: []           // { name, values, wallpaper }
    function pick(names: var, from: var): var { const out = {}; for (const n of names) out[n] = from[n]; return out; }
    function saveLook(name: string): void {
        looks = [...looks.filter(l => l.name !== name), { name, values: pick(lookKeys, now), wallpaper }];
        lookFile.setText(JSON.stringify(looks, null, 2) + "\n");
    }
    function dropLook(name: string): void { looks = looks.filter(l => l.name !== name); lookFile.setText(JSON.stringify(looks, null, 2) + "\n"); }
    function useLook(look: var): void { change(look.values); if (look.wallpaper && look.wallpaper !== wallpaper) hang(look.wallpaper); }
    FileView { id: lookFile; path: root.home + "/.config/desktop/looks.json"; printErrors: false; blockLoading: true; onLoaded: { try { root.looks = JSON.parse(text()); } catch (e) {} } }

    // The time, the way you read it.
    function clock(date: var): string { return now.clock24 ? Qt.formatDateTime(date, "HH:mm") : (date.getHours() + 11) % 12 + 1 + ":" + Qt.formatDateTime(date, "mm"); }

    // ---- the wallpaper: a link, so everything that shows it can use one name

    property string wallpaper: ""
    Process { running: true; command: ["readlink", "-f", root.home + "/.config/wallpaper.jpg"]; stdout: StdioCollector { onStreamFinished: root.wallpaper = text.trim() } }
    function hang(path: string): void {
        wallpaper = path;
        hung();
        Quickshell.execDetached(["sh", "-c", 'ln -sfn "$1" ~/.config/wallpaper.jpg', "hang", path]);
        paper(path);
    }
    // On every screen, except the ones with a picture of their own.
    // desk/Dissolve.qml shows the change, and has it hung then.
    function paper(path: string): void {
        for (const s of Quickshell.screens) { const file = now.wallScreens[s.name] || path; if (now.wallFade && now.pace > 0 && !Game.on) turned(s.name, file); else show(s.name, file); }
    }
    signal hung
    signal turned(monitor: string, file: string)
    function show(monitor: string, file: string): void { Quickshell.execDetached(["hyprctl", "hyprpaper", "wallpaper", `${monitor},${file},cover`]); }

    // ---- Hyprland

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
    function lit(name: string, v: var): string { const kind = typeof standard[name]; return kind === "number" ? n(v) : kind === "boolean" ? b(v) : q(v); }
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
        pace: v => moves(), animOpen: v => moves(), animClose: v => moves(), animSpaces: v => moves(), animWindowPace: v => moves(), animSpacePace: v => moves(),
        tbHeight: v => bars(), tbTitle: v => bars(), tbAlign: v => bars(), tbSize: v => bars(), tbSide: v => bars(), tbDouble: v => bars(), tbButtons: v => bars(),
        talkKey: v => /^(Control_R|Pause|F9|F10|Menu)$/.test(v) ? `talk_key = "${v}"` : "",
        askRecord: v => `hl.config({ ["ecosystem.enforce_permissions"] = ${b(v)} })`,
        edgeSnap: v => `edge_snap = ${b(v)}`, snapStrip: v => `snap_strip = ${b(v)}`, snapAssist: v => `snap_assist = ${b(v)}`, snapLink: v => `link_snapped = ${b(v)}`,
        gestures: v => `gesture_options = { ${Object.keys(map(v)).map(k => `[${q(k)}] = ${q(v[k])}`).join(", ")} }`,
        buttons: v => `button_options = { ${Object.keys(map(v)).filter(k => v[k]).map(k => `[${q(k)}] = ${q(v[k])}`).join(", ")} }`,
        devices: v => Object.keys(map(v)).map(name => device(name, map(v[name]))).filter(Boolean).join("\n"),
        rules: v => rows(v).map(r => rowRule(r)).filter(Boolean).join("\n"),
        spaceCount: v => rooms(), spaceAround: v => rooms(), spaceFixed: v => rooms(),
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
    function borders(): string { return `hl.config({ ["general.col.active_border"] = ${hex(now.lineTone || now.ink)}, ["misc.background_color"] = ${hex(now.ground)} })\n` + bars(); }
    function bars(): string {
        const g = Qt.color(now.ground), i = Qt.color(now.ink), mid = (a, b) => Math.round((a + (b - a) * 0.155) * 255).toString(16).padStart(2, "0");
        return `bar_options = { ground = ${hex(now.ground)}, ink = ${hex(now.ink)}, tint = ${hex(now.tint)}, raised = "rgb(${mid(g.r, i.r)}${mid(g.g, i.g)}${mid(g.b, i.b)})", height = ${n(now.tbHeight)}, title = ${b(now.tbTitle)}, align = ${q(now.tbAlign)}, size = ${n(now.tbSize)}, side = ${q(now.tbSide)}, double = ${q(now.tbDouble)}, buttons = { ${(Array.isArray(now.tbButtons) ? now.tbButtons : []).map(k => q(k)).join(", ")} } }`;
    }
    function moves(): string { return `animation_options = { pace = ${n(now.pace)}, open = ${q(now.animOpen)}, close = ${q(now.animClose)}, spaces = ${q(now.animSpaces)}, window_pace = ${n(now.animWindowPace)}, space_pace = ${n(now.animSpacePace)} }`; }
    function rooms(): string { return `space_options = { count = ${n(now.spaceCount)}, around = ${b(now.spaceAround)}, fixed = ${b(now.spaceFixed)} }`; }
    function lua(): string {
        const lines = Object.keys(saved).map(k => options[k] ? `hl.config({ ["${options[k]}"] = ${lit(k, saved[k])} })` : special[k] ? special[k](saved[k]) : "");
        if ("capsKey" in saved || "layoutKeys" in saved || now.layouts.length > 1) lines.push(`hl.config({ ["input.kb_options"] = ${q([now.layouts.length > 1 ? now.layoutKeys : "", now.capsKey].filter(Boolean).join(","))} })`);
        return "-- Written by the Settings window. Change them there, or this is overwritten.\n" + [...new Set(lines.filter(Boolean).join("\n").split("\n"))].join("\n") + "\n";
    }
    function cursor(): void {
        Quickshell.execDetached(["sh", "-c", `
            hyprctl setcursor "$1" "$2"
            gsettings set org.gnome.desktop.interface cursor-theme "$1"
            gsettings set org.gnome.desktop.interface cursor-size "$2"
            systemctl --user set-environment "XCURSOR_THEME=$1" "XCURSOR_SIZE=$2"
        `, "cursor", now.cursor, String(now.cursorSize)]);
    }

    // ---- when nobody is there, and in the evening. Both programs only read their file when they start.

    // A day of nothing is as good as never. With separate times, Power.qml says when the cable goes in or out.
    property bool plugged: false
    onPluggedChanged: if (now.powerSplit) writeIdle()
    function writeIdle(): void { const text = idleText(); if (text !== idle.text()) { idle.setText(text); idleAgain.restart(); } }
    function idleText(): string {
        const set = now.powerSplit && plugged ? "ac" : "idle", s = k => { const m = Number(now[set + k]); return m > 0 ? Math.round(m * 60) : 86400; };
        return "# Written by the Settings window, in seconds\n" + ["Dim", "Lock", "Off", "Sleep"].map(k => `$${k.toLowerCase()} = ${s(k)}`).join("\n")
            + (now.powerSplit ? "\n$nap = systemctl suspend" : "") + (now.pauseMusic === true ? "" : "\n$before = loginctl lock-session") + "\n";
    }
    // From when to when it is night: your times, or sunset to sunrise in your city. Worked out here, so nobody is asked.
    property string today: Qt.formatDate(new Date(), "yyyy-MM-dd")
    onTodayChanged: if (now.nightMode === "sun") { night.setText(nightText()); nightAgain.restart(); }
    Timer { interval: 600000; repeat: true; running: root.now.nightMode === "sun"; onTriggered: root.today = Qt.formatDate(new Date(), "yyyy-MM-dd") }
    readonly property var hours: {
        today;
        const sun = now.nightMode === "sun" && now.place ? sunlight(Number(now.place.x), Number(now.place.y), new Date()) : null;
        return sun ? { from: sun.set, to: sun.rise } : { from: now.nightFrom, to: now.nightTo };
    }
    // The usual almanac formula, right to a minute or two. Nothing near the poles, where the sun may not set.
    function sunlight(lat: real, lon: real, date: var): var {
        if (!Number.isFinite(lat) || !Number.isFinite(lon)) return null;
        const rad = Math.PI / 180, day = Math.floor((Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) - Date.UTC(2000, 0, 1, 12)) / 864e5 + 0.5);
        const noon = day - lon / 360, m = (357.5291 + 0.98560028 * noon) % 360;
        const c = 1.9148 * Math.sin(m * rad) + 0.02 * Math.sin(2 * m * rad) + 0.0003 * Math.sin(3 * m * rad), l = (m + c + 180 + 102.9372) % 360;
        const transit = 2451545 + noon + 0.0053 * Math.sin(m * rad) - 0.0069 * Math.sin(2 * l * rad);
        const tilt = Math.asin(Math.sin(l * rad) * Math.sin(23.4397 * rad));
        const w = (Math.sin(-0.833 * rad) - Math.sin(lat * rad) * Math.sin(tilt)) / (Math.cos(lat * rad) * Math.cos(tilt));
        if (Math.abs(w) > 1) return null;
        const half = Math.acos(w) / rad / 360, at = j => Qt.formatTime(new Date((j - 2440587.5) * 864e5), "HH:mm");
        return { rise: at(transit - half), set: at(transit + half) };
    }
    function nightText(): string {
        const min = t => { const x = /^(\d\d):(\d\d)$/.exec(t); return x ? x[1] * 60 + Number(x[2]) : 0; }, day = Number(now.nightDay) || 6500, warm = Number(now.nightWarmth) || 5000;
        const one = (at, k) => { const t = (at + 2880) % 1440; return { t, text: `profile {\n    time = ${Math.floor(t / 60)}:${String(t % 60).padStart(2, "0")}\n    ${k >= 6500 ? "identity = true" : `temperature = ${Math.round(k)}`}\n}\n` }; };
        if (now.nightOn !== true) return "# Written by the Settings window\n" + one(0, day).text;
        if (now.nightMode === "always") return "# Written by the Settings window\n" + one(0, warm).text;
        // hyprsunset changes at once. A slow change is a row of small ones, five minutes apart.
        const steps = Math.max(1, Math.round((Number(now.nightFade) || 0) / 5)), out = [];
        for (let i = 1; i <= steps; i++) {
            const part = i / steps, back = (steps - i) * 5;
            out.push(one(min(hours.to) - back, warm + (day - warm) * part), one(min(hours.from) - back, day + (warm - day) * part));
        }
        return "# Written by the Settings window\n" + out.sort((a, b) => a.t - b.t).map(o => o.text).join("\n");
    }
    // The clipboard services look for this file before they start (systemd/clipboard@.service).
    function clips(): void { Quickshell.execDetached(["sh", "-c", 'if [ "$1" = no ]; then touch "$2"; else rm -f "$2"; fi; systemctl --user "$3" clipboard@text.service clipboard@image.service', "clips", now.keepClips === true ? "yes" : "no", home + "/.config/desktop/no-clipboard", now.keepClips === true ? "start" : "stop"]); }
    Timer { id: idleAgain; interval: 500; onTriggered: Quickshell.execDetached(["systemctl", "--user", "restart", "hypridle"]) }
    // Later, so a new warmth can be seen for a moment by day too.
    Timer { id: nightAgain; interval: 2500; onTriggered: Quickshell.execDetached(["systemctl", "--user", "restart", "hyprsunset"]) }
    FileView { id: idle; path: root.home + "/.config/desktop/idle.conf"; printErrors: false }
    FileView { id: night; path: root.home + "/.config/hypr/hyprsunset.conf"; printErrors: false }

    Timer { id: reload; interval: 200; onTriggered: Quickshell.execDetached(["hyprctl", "reload"]) }

    FileView {
        id: file
        path: root.home + "/.config/desktop/settings.json"
        printErrors: false
        blockLoading: true
        onLoaded: root.load()
    }
    FileView { id: settings; path: root.home + "/.config/hypr/settings.lua"; printErrors: false; blockLoading: true }
    // After a backup was loaded, or these dotfiles changed how they write them, the files are behind.
    Component.onCompleted: { load(); if (readable && (Object.keys(saved).length || settings.text()) && settings.text() !== lua()) applyAll(); }
    // A file that can't be read is left alone, and so is what was made from it.
    property bool readable: true
    function load(): void {
        const text = file.text();
        if (!text.trim()) return;
        try {
            const all = JSON.parse(text), kept = {}, kind = v => Array.isArray(v) ? "list" : v === null ? "object" : typeof v;
            for (const k of Object.keys(map(all))) if (k in standard && kind(all[k]) === kind(standard[k])) kept[k] = all[k];
            saved = kept;
            readable = true;
        } catch (e) { readable = false; console.warn("Can't read settings.json:", e.message); }
    }
}
