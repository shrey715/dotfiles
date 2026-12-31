pragma Singleton

import QtQuick
import Quickshell

// Times and spans as you type them, for events and for how long notifications stay quiet.
Singleton {
    // "25 min tea", "1h 20", "1:30", "90 s"
    function time(text: string): var {
        let rest = text.trim(), ms = 0, m;
        if ((m = /^(\d+):([0-5]\d)(?=\s|$)/.exec(rest))) { ms = (m[1] * 60 + Number(m[2])) * 60000; rest = rest.slice(m[0].length); }
        else {
            const part = /^(\d+(?:[.,]\d+)?)\s*(hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s)?(?=\s|\d|$)\s*/i;
            let last = "";
            while ((m = part.exec(rest))) {
                const unit = (m[2] ?? (last === "h" || !last ? "m" : "")).toLowerCase()[0];
                if (!unit) break;
                ms += Number(m[1].replace(",", ".")) * ({ h: 3600000, m: 60000, s: 1000 })[unit];
                last = unit;
                rest = rest.slice(m[0].length);
                if (!m[2]) break;
            }
        }
        return ms >= 1000 && ms <= 360000000 ? { ms, name: rest.trim() } : null;
    }
    // "7:30 gym", "7 am", "19.45"
    function clock(text: string): var {
        const m = /^(\d{1,2})(?:[:.]([0-5]\d))?\s*(am|pm)?(?=\s|$)\s*(.*)$/i.exec(text.trim());
        if (!m || !m[2] && !m[3]) return null;
        let h = Number(m[1]);
        if (m[3]) { if (h < 1 || h > 12) return null; h = h % 12 + (m[3].toLowerCase() === "pm" ? 12 : 0); }
        return h < 24 ? { time: String(h).padStart(2, "0") + ":" + (m[2] ?? "00"), name: m[4].trim() } : null;
    }
}
