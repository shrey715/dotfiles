pragma Singleton

import QtQuick
import Quickshell
import qs

// Whole sets of colors out of one or two, in OKLCH: there the same lightness looks equally light in every hue. And whether
// a text can be read on something, by APCA, the way of the next WCAG: 60 is enough for what is read here, 45 for large things.
Singleton {
    id: root

    // ---- between the two ways to write a color

    function straight(v: real): real { return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }
    function curved(v: real): real { return v <= 0.0031308 ? v * 12.92 : 1.055 * Math.pow(v, 1 / 2.4) - 0.055; }
    // Lightness from 0 to 1, how colorful from 0 to about 0.3, and the hue in degrees
    function parts(c: color): var {
        const [r, g, b] = [c.r, c.g, c.b].map(straight);
        const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b), m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b), s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
        const x = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s, y = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s;
        return { l: 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, c: Math.hypot(x, y), h: (Math.atan2(y, x) * 180 / Math.PI + 360) % 360 };
    }
    function mixed(l: real, c: real, h: real): var {
        const x = c * Math.cos(h * Math.PI / 180), y = c * Math.sin(h * Math.PI / 180);
        const [a, b, d] = [l + 0.3963377774 * x + 0.2158037573 * y, l - 0.1055613458 * x - 0.0638541728 * y, l - 0.0894841775 * x - 1.291485548 * y].map(v => v * v * v);
        return [4.0767416621 * a - 3.3077115913 * b + 0.2309699292 * d, -1.2684380046 * a + 2.6097574011 * b - 0.3413193965 * d, -0.0041960863 * a - 0.7034186147 * b + 1.707614701 * d];
    }
    // The closest a screen can show: as light and of the same hue, only less colorful
    function make(l: real, c: real, h: real): color {
        const fits = v => v.every(p => p > -0.0005 && p < 1.0005);
        let low = 0, high = c, best = mixed(l, c, h);
        if (!fits(best)) {
            for (let i = 0; i < 14; i++) { const mid = (low + high) / 2; if (fits(mixed(l, mid, h))) low = mid; else high = mid; }
            best = mixed(l, low, h);
        }
        const [r, g, b] = best.map(p => Math.max(0, Math.min(1, curved(Math.max(0, p)))));
        return Qt.rgba(r, g, b, 1);
    }

    // ---- what can be read

    function contrast(text: color, on: color): real {
        const light = c => { const y = 0.2126729 * Math.pow(c.r, 2.4) + 0.7151522 * Math.pow(c.g, 2.4) + 0.072175 * Math.pow(c.b, 2.4); return y > 0.022 ? y : y + Math.pow(0.022 - y, 1.414); };
        const t = light(text), o = light(on), by = o > t ? (Math.pow(o, 0.56) - Math.pow(t, 0.57)) * 1.14 : (Math.pow(t, 0.62) - Math.pow(o, 0.65)) * 1.14;
        return by < 0.1 ? 0 : (by - 0.027) * 100;
    }
    // The same color, only as much lighter or darker as it takes
    function readable(text: color, on: color, least: real): color {
        if (contrast(text, on) >= least) return text;
        const p = parts(text), end = contrast("white", on) >= contrast("black", on) ? 1 : 0;
        let near = p.l, far = end;
        for (let i = 0; i < 14; i++) { const mid = (near + far) / 2; if (contrast(make(mid, p.c, p.h), on) >= least) far = mid; else near = mid; }
        return make(far, p.c, p.h);
    }

    // ---- the sets

    readonly property var styles: [
        { id: "black", name: "Black" }, { id: "neutral", name: "Neutral" }, { id: "tonal", name: "Tonal" }, { id: "vivid", name: "Vivid" },
        { id: "duo", name: "Two hues" }, { id: "single", name: "One hue" }, { id: "light", name: "Light" }, { id: "pastel", name: "Pastel" }
    ]
    // From the colors found in a picture, the strongest first. A gray one gives gray sets.
    function set(id: string, found: var): var {
        const all = [...found].map(c => parts(c)), one = all[0] ?? { h: 0, c: 0 }, h = one.h, gray = all.length ? 1 : 0;
        const apart = (a, b) => Math.min(Math.abs(a - b), 360 - Math.abs(a - b)), h2 = (all.find(p => apart(p.h, h) > 40) ?? { h: (h + 150) % 360 }).h;
        const [ground, ink, tint] = ({
            black: ["#000000", "#f4f4f2", make(0.72, 0.17 * gray, h)],
            neutral: [make(0.17, 0.006 * gray, h), make(0.96, 0.004 * gray, h), make(0.74, 0.15 * gray, h)],
            tonal: [make(0.19, 0.03 * gray, h), make(0.93, 0.024 * gray, h), make(0.81, 0.1 * gray, h)],
            vivid: [make(0.17, 0.06 * gray, h), make(0.96, 0.02 * gray, h), make(0.72, 0.22 * gray, h)],
            duo: [make(0.18, 0.04 * gray, h), make(0.95, 0.018 * gray, h2), make(0.77, 0.17 * gray, h2)],
            single: [make(0.13, 0.025 * gray, h), make(0.86, 0.12 * gray, h), make(0.7, 0.18 * gray, h)],
            light: [make(0.965, 0.01 * gray, h), make(0.22, 0.03 * gray, h), make(0.56, 0.19 * gray, h)],
            pastel: [make(0.9, 0.045 * gray, h), make(0.27, 0.06 * gray, h), make(0.52, 0.17 * gray, h2)]
        })[id] ?? ["#000000", "#f4f4f2", "#f2383c"];
        const on = Qt.color(ground);
        return { ground: String(on), ink: String(readable(ink, on, 80)), tint: String(readable(tint, on, 45)) };
    }

    // ---- the outline of a preset or of your settings. "accent" is the accent, a little into the background.
    function between(ground: color, tint: color): color { const part = 0.66, one = (a, b) => a + (b - a) * part; return Qt.rgba(one(ground.r, tint.r), one(ground.g, tint.g), one(ground.b, tint.b), 1); }
    function outline(of: var): string { return of.lineTone === "accent" ? String(between(Qt.color(of.ground), Qt.color(of.tint))) : of.lineTone || of.ink; }
}
